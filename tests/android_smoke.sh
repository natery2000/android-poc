#!/usr/bin/env bash
set -euo pipefail

package=com.natery2000.gravenwake
apk=build/gravenwake-emulator.apk
mkdir -p build/emulator-smoke

# Capture emulator diagnostics on either success or failure.
record_diagnostics() {
  adb logcat -d -v brief > build/emulator-smoke/logcat.txt || true
  adb shell dumpsys activity activities > build/emulator-smoke/activities.txt || true
}
trap record_diagnostics EXIT

clear_logs() {
  for attempt in {1..5}; do
    if adb wait-for-device && adb logcat -c; then return 0; fi
    sleep 2
  done
  echo "Unable to clear emulator logcat" >&2
  return 1
}

adb wait-for-device
adb shell wm size 720x1280
adb shell wm density 160
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard || true
clear_logs
adb install -r "$apk"
echo "INSTALL_OK: $package"

component=$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p "$package" | tr -d '\r' | tail -n 1)
if [[ "$component" != "$package/"* ]]; then
  echo "Unable to resolve Android launcher activity: $component" >&2
  exit 1
fi
adb shell am start -W -n "$component"

wait_for_marker() {
  local marker=$1
  local seconds=$2
  for ((i=0; i<seconds; i++)); do
    if ! adb logcat -d -v brief > build/emulator-smoke/live-log.txt; then sleep 1; continue; fi
    if grep -Fq "$marker" build/emulator-smoke/live-log.txt; then
      echo "MARKER_OK: $marker"
      return 0
    fi
    sleep 1
  done
  echo "Missing runtime marker: $marker" >&2
  tail -n 40 build/emulator-smoke/live-log.txt >&2
  return 1
}
wait_for_marker GRAVENWAKE_READY 60
sleep 1
adb shell pidof "$package"
adb shell dumpsys activity activities > build/emulator-smoke/activities.txt
grep -E "mResumedActivity.*$package" build/emulator-smoke/activities.txt
# Initialization can precede the first actual frame by several seconds on
# software-rendered emulators due to shader compilation. Don't accept a splash
# screen or change the pixel threshold; wait for genuine gameplay rendering.
rendered=false
for ((i=0; i<45; i++)); do
  adb exec-out screencap -p > build/emulator-smoke/launch.png
  if python3 tests/check_scene_image.py build/emulator-smoke/launch.png > build/emulator-smoke/pixel-check.txt 2>&1; then
    cat build/emulator-smoke/pixel-check.txt
    rendered=true
    break
  fi
  sleep 1
done
if [[ "$rendered" != true ]]; then
  cat build/emulator-smoke/pixel-check.txt >&2
  exit 1
fi

# The application uses a 1280x720 landscape canvas. Convert joystick coordinates
# into the real emulator screenshot dimensions instead of hardcoding a device size.
read -r x0 y0 x1 y1 sx sy gx gy fx fy tx ty cx cy kx ky lx ly ax ay nx ny < <(python3 - <<'PY'
import struct
with open("build/emulator-smoke/launch.png", "rb") as f:
    header = f.read(24)
assert header[:8] == b"\x89PNG\r\n\x1a\n", "Expected a real PNG screenshot"
width, height = struct.unpack(">II", header[16:24])
assert width > height, f"Expected landscape, got {width}x{height}"
scale = min(width / 1280, height / 720)
left = (width - 1280 * scale) / 2
top = (height - 720 * scale) / 2
print(round(left + 147 * scale), round(top + 568 * scale), round(left + 159 * scale), round(top + 561 * scale), round(left + 1052 * scale), round(top + 620 * scale), round(left + 1102 * scale), round(top + 39 * scale), round(left + 1187 * scale), round(top + 374 * scale), round(left + 810 * scale), round(top + 136 * scale), round(left + 1140 * scale), round(top + 87 * scale), round(left + 995 * scale), round(top + 39 * scale), round(left + 710 * scale), round(top + 339 * scale), round(left + 1210 * scale), round(top + 39 * scale), round(left + 1100 * scale), round(top + 634 * scale))
PY
)
tap_ui() {
  local p
  p=$(python3 - "$1" "$2" <<'PY2'
import struct,sys
with open("build/emulator-smoke/launch.png","rb") as f: w,h=struct.unpack(">II",f.read(24)[16:24])
s=min(w/1280,h/720)
print(round((w-1280*s)/2+float(sys.argv[1])*s),round((h-720*s)/2+float(sys.argv[2])*s))
PY2
)
  adb shell input tap $p
}
wait_for_marker GRAVENWAKE_HIDEOUT 10
tap_ui 640 631
wait_for_marker GRAVENWAKE_MAP_PANEL 20
sleep 2
adb exec-out screencap -p > build/emulator-smoke/maps.png
tap_ui 990 626
wait_for_marker "GRAVENWAKE_MAP 1 0" 60
sleep 4
adb exec-out screencap -p > build/emulator-smoke/map-entry.png
# The entry room is deliberately empty. Follow the guaranteed north corridor.
# Start inside the joystick and drag upward relative to the landscape canvas.
read -r jx jy jx2 jy2 < <(python3 - <<'PY2'
import struct
with open("build/emulator-smoke/launch.png","rb") as f: w,h=struct.unpack(">II",f.read(24)[16:24])
s=min(w/1280,h/720)
print(*(round(v) for x,y in [(118,565),(118,538)] for v in ((w-1280*s)/2+x*s,(h-720*s)/2+y*s)))
PY2
)
adb shell input swipe "$jx" "$jy" "$jx2" "$jy2" 2800
wait_for_marker GRAVENWAKE_MOVED 15
adb shell input tap "$sx" "$sy"
wait_for_marker GRAVENWAKE_CAST 20
if ! wait_for_marker GRAVENWAKE_HIT 5; then
  adb shell input swipe "$jx" "$jy" "$jx2" "$jy2" 1500
  adb shell input tap "$sx" "$sy"
  wait_for_marker GRAVENWAKE_HIT 20
fi
adb shell input tap "$fx" "$fy"
wait_for_marker "GRAVENWAKE_SKILL rime" 15
sleep 2
adb shell pidof "$package"
adb exec-out screencap -p > build/emulator-smoke/after-touch.png
python3 tests/check_scene_image.py build/emulator-smoke/after-touch.png
adb logcat -d -v brief > build/emulator-smoke/live-log.txt
if grep -E 'SceneShaderGLES3: Program linking failed|shader failed to compile|FATAL EXCEPTION.*|SCRIPT ERROR:' build/emulator-smoke/live-log.txt; then
  echo "Android reported a rendering or runtime failure" >&2
  exit 1
fi
adb shell input tap "$gx" "$gy"
wait_for_marker GRAVENWAKE_BAG 10
sleep 1
adb exec-out screencap -p > build/emulator-smoke/inventory.png
adb shell input tap "$tx" "$ty"
wait_for_marker GRAVENWAKE_STATS 10
sleep 1
adb exec-out screencap -p > build/emulator-smoke/stats.png
adb shell input tap "$cx" "$cy"
sleep 2
adb shell input tap "$kx" "$ky"
wait_for_marker GRAVENWAKE_SKILLBOOK 15
sleep 1
adb shell input tap "$lx" "$ly"
wait_for_marker "GRAVENWAKE_LINK arc weight" 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/skills.png
adb shell input tap "$cx" "$cy"
sleep 2
adb shell input tap "$ax" "$ay"
wait_for_marker GRAVENWAKE_TREE 15
sleep 1
adb shell input tap "$nx" "$ny"
wait_for_marker "GRAVENWAKE_TALENT origin" 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/talents.png
adb logcat -d -v brief > build/emulator-smoke/live-log.txt
if grep -E 'SCRIPT ERROR:|FATAL EXCEPTION' build/emulator-smoke/live-log.txt; then
  echo "Android UI error" >&2
  exit 1
fi
# Second launch: seed only this disposable emulator with an explicit
# test fixture. No test cheats or seed override are built into the game APK.
adb shell am force-stop "$package"
save_path=$(adb shell run-as "$package" find files -name gravenwake-v1.json | tr -d '\r' | head -n 1)
if [[ ! "$save_path" =~ ^files/[a-zA-Z0-9_./-]+$ ]]; then
  echo "Unable to locate the test app's private save" >&2
  exit 1
fi
adb shell "run-as $package sh -c 'cat > $save_path'" < build/smoke-save.json
clear_logs
adb shell am start -W -n "$component"
wait_for_marker GRAVENWAKE_HIDEOUT 60
wait_for_marker GRAVENWAKE_READY 30
dungeon_rendered=false
for ((i=0; i<45; i++)); do
  adb exec-out screencap -p > build/emulator-smoke/dungeon.png
  if python3 tests/check_scene_image.py build/emulator-smoke/dungeon.png > build/emulator-smoke/dungeon-check.txt 2>&1; then
    cat build/emulator-smoke/dungeon-check.txt
    dungeon_rendered=true
    break
  fi
  sleep 1
done
[[ "$dungeon_rendered" == true ]]
# Coordinates from the same landscape scaling, preserving the first launch's
# device dimensions. Inspect a Mythic, refine, lock one Common, salvage the
# other unlocked Common, then verify the actual persisted inventory.
read -r ix iy rx ry px py qx qy bx by ux uy dx dy mx my zx zy ox oy ex ey sx2 sy2 sx1 sy1 vcx vcy ccx ccy < <(python3 - <<'PY2'
import struct
with open("build/emulator-smoke/dungeon.png","rb") as f:
    w,h=struct.unpack(">II",f.read(24)[16:24])
s=min(w/1280,h/720)
left=(w-1280*s)/2; top=(h-720*s)/2
points=[(250,325),(885,538),(250,221),(1010,136),(168,636),(775,536),(1086,136),(373,39),(432,581),(1050,227),(1045,630),(1045,347),(1045,223),(535,325),(500,536)]
print(*(int(round(v)) for x,y in points for v in (left+x*s,top+y*s)))
PY2
)
adb shell input tap "$gx" "$gy"
wait_for_marker GRAVENWAKE_BAG 15
sleep 2
adb shell input tap "$ix" "$iy"
sleep 2
adb exec-out screencap -p > build/emulator-smoke/roll-ranges.png
adb shell input tap "$dx" "$dy"
wait_for_marker GRAVENWAKE_COMPARE 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/compare.png
adb shell input tap "$rx" "$ry"
wait_for_marker GRAVENWAKE_REFINE 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/compare-after-refine.png
adb shell input tap "$dx" "$dy"
sleep 1
adb shell input tap "$vcx" "$vcy"
wait_for_marker GRAVENWAKE_SALVAGE_CONFIRM 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/single-salvage-confirm.png
adb shell input tap "$ccx" "$ccy"
sleep 1
adb shell input tap "$px" "$py"
sleep 2
adb shell input tap "$qx" "$qy"
wait_for_marker "GRAVENWAKE_LOCK 1" 15
adb shell input tap "$bx" "$by"
sleep 2
adb exec-out screencap -p > build/emulator-smoke/bulk-confirm.png
adb shell input tap "$ux" "$uy"
wait_for_marker "GRAVENWAKE_BULK 0 1" 15
sleep 1
adb shell input tap "$zx" "$zy"
sleep 1
adb shell input tap "$ox" "$oy"
wait_for_marker "GRAVENWAKE_AUTO 0 true" 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/auto-salvage.png
adb shell input tap "$ex" "$ey"
sleep 1
adb exec-out run-as "$package" cat "$save_path" > build/emulator-smoke/fixture-result.json
python3 - <<'PY2'
import json
before=json.load(open("build/smoke-save.json"))
after=json.load(open("build/emulator-smoke/fixture-result.json"))
ids=[item["id"] for item in after["inventory"]]
assert ids == [item["id"] for i,item in enumerate(before["inventory"]) if i!=2], "Bulk salvage changed unrelated items"
assert set(after["locked_items"])=={before["inventory"][0]["id"],before["inventory"][1]["id"]}
assert after["dust"]==before["dust"]+1 and after["shards"]==before["shards"]-1
assert after["equipment"]==before["equipment"]
# Keep the device migration assertion synchronized with the actual save writer.
import re
from pathlib import Path
schema=re.search(r'return\s+\{"version":(\d+),',Path("scripts/models/character.gd").read_text())
assert schema, "Cannot identify the current character save schema"
assert after["version"]==int(schema.group(1)) and after["auto_salvage"]==[0], "Schema migration or auto-salvage persist failed"
assert after["map_tier"]==2 and after["map_unlocked"]==2 and after["map_stock"][1]==2 and after["completed_tiers"]==[1]
assert after["allocated"]==[] and after["points"]==8, "Legacy allocation was not fully refunded"
old=before["inventory"][3]["affixes"]; new=after["inventory"][2]["affixes"]
assert [(a["id"],a["tier"]) for a in old]==[(a["id"],a["tier"]) for a in new]
print("FIXTURE_OK: schema 4 migration, auto-salvage setting, exact-rarity salvage, locks, currency, and tier-preserving Refine persisted")
PY2
adb logcat -d -v brief > build/emulator-smoke/live-log.txt
if grep -E 'SCRIPT ERROR:|SHADER ERROR:|FATAL EXCEPTION|SceneShaderGLES3: Program linking failed' build/emulator-smoke/live-log.txt; then
  echo "Android dungeon runtime error" >&2
  exit 1
fi
# Character menu: create a separate character, confirm independent progress,
# reload the original slot, and check original gear and progress stayed intact.
adb shell input tap "$cx" "$cy"
sleep 1
adb shell input tap "$mx" "$my"
wait_for_marker GRAVENWAKE_MENU 15
sleep 1
adb exec-out screencap -p > build/emulator-smoke/characters.png
adb shell input tap "$sx2" "$sy2"
wait_for_marker GRAVENWAKE_LOADING 15
wait_for_marker "GRAVENWAKE_PROFILE 2" 60
sleep 1
slot_two=$(adb shell run-as "$package" find files -name gravenwake-slot-2.json | tr -d '\r' | head -n 1)
[[ "$slot_two" =~ ^files/[a-zA-Z0-9_./-]+$ ]]
adb exec-out run-as "$package" cat "$slot_two" > build/emulator-smoke/slot-two.json
python3 - <<'PY2'
import json
fresh=json.load(open("build/emulator-smoke/slot-two.json"))
assert fresh["level"]==1 and fresh["map_tier"]==1 and fresh["map_unlocked"]==1 and fresh["inventory"]==[] and fresh["auto_salvage"]==[]
print("PROFILE_NEW_OK: independent level 1 character")
PY2
adb shell input tap "$mx" "$my"
sleep 2
adb shell input tap "$sx1" "$sy1"
wait_for_marker "GRAVENWAKE_PROFILE 1" 60
adb exec-out run-as "$package" cat "$save_path" > build/emulator-smoke/profile-return.json
# Switching through Godot JSON parsing can normalize decimal spellings by
# a floating-point ULP (e.g. 3.7720000000000002 -> 3.772). Compare the save
# recursively, preserving every non-number exactly (JSON int/float spellings may differ)
# and using a tolerance far
# below the game's 0.001 item roll precision for floats.
python3 - <<'PY2'
import json,math
before=json.load(open("build/emulator-smoke/fixture-result.json"))
after=json.load(open("build/emulator-smoke/profile-return.json"))
def same(a,b,path="$"):
    if isinstance(a,dict):
        assert isinstance(b,dict) and a.keys()==b.keys(), path
        for k in a: same(a[k],b[k],path+"."+k)
    elif isinstance(a,list):
        assert isinstance(b,list) and len(a)==len(b), path
        for i,(x,y) in enumerate(zip(a,b)): same(x,y,path+f"[{i}]")
    elif type(a) is float or type(b) is float:
        assert type(a) in (int,float) and type(b) in (int,float) and math.isclose(a,b,rel_tol=0,abs_tol=1e-12), (path,a,b)
    else:
        assert type(a)==type(b) and a==b, (path,a,b)
same(before,after)
print("PROFILE_OK: original character and auto-salvage settings unchanged to full gameplay precision")
PY2

# Exercise Android's real package-upgrade path, without uninstalling, and
# prove the actual fixture save stays byte-for-byte unchanged.
version_before=$(adb shell dumpsys package "$package" | tr -d '\r' | awk '/versionCode=/ && !found {for (i=1;i<=NF;i++) if ($i ~ /^versionCode=/) {split($i,a,"="); print a[2]; found=1}}')
[[ "$version_before" =~ ^[0-9]+$ ]]
adb shell am force-stop "$package"
adb install -r build/gravenwake-upgrade-test.apk
version_after=$(adb shell dumpsys package "$package" | tr -d '\r' | awk '/versionCode=/ && !found {for (i=1;i<=NF;i++) if ($i ~ /^versionCode=/) {split($i,a,"="); print a[2]; found=1}}')
[[ "$version_after" =~ ^[0-9]+$ && "$version_after" -eq "$((version_before+1))" ]]
adb exec-out run-as "$package" cat "$save_path" > build/emulator-smoke/upgrade-save.json
cmp build/emulator-smoke/profile-return.json build/emulator-smoke/upgrade-save.json
clear_logs
adb shell am start -W -n "$component"
wait_for_marker GRAVENWAKE_HIDEOUT 60
wait_for_marker GRAVENWAKE_READY 30
echo "UPGRADE_OK: versionCode $version_before -> $version_after, existing save byte-for-byte identical, relaunched in the refuge"
# Seed the disposable test installation with a legal league-entry state.
# The shipped APK does not contain any debug economy override.
adb shell am force-stop "$package"
python3 - <<'PY2'
import json
s=json.load(open("build/emulator-smoke/profile-return.json"))
s["oath_seals"]=18
s["loom_threads"]=6
s["hunt_marks"]=4
json.dump(s,open("build/emulator-smoke/league-fixture.json","w"))
PY2
adb shell "run-as $package sh -c 'cat > $save_path'" < build/emulator-smoke/league-fixture.json
clear_logs
adb shell am start -W -n "$component"
wait_for_marker GRAVENWAKE_HIDEOUT 60
wait_for_marker GRAVENWAKE_READY 30
# Convert coordinates using the same verified screenshot dimensions.
sleep 4
tap_ui 995 39
wait_for_marker GRAVENWAKE_SKILLBOOK 20
sleep 2
tap_ui 300 492
wait_for_marker "GRAVENWAKE_BIND fault" 20
tap_ui 500 147
sleep 2
tap_ui 300 525
wait_for_marker "GRAVENWAKE_BIND censer" 20
tap_ui 755 147
sleep 2
tap_ui 300 591
wait_for_marker "GRAVENWAKE_BIND stormglass" 20
tap_ui 1010 147
sleep 2
tap_ui 300 558
wait_for_marker "GRAVENWAKE_BIND kilnspite" 20
tap_ui 1140 87
sleep 2
tap_ui 640 631
wait_for_marker GRAVENWAKE_MAP_PANEL 20
sleep 2
tap_ui 500 185
tap_ui 990 626
wait_for_marker "GRAVENWAKE_MAP 2 0" 60
sleep 4
tap_ui 1052 376
wait_for_marker "GRAVENWAKE_SKILL kilnspite" 20
sleep 2
tap_ui 1183 613
wait_for_marker "GRAVENWAKE_SKILL fault" 20
tap_ui 1052 620
wait_for_marker "GRAVENWAKE_SKILL censer" 20
adb shell input swipe "$fx" "$fy" "$fx" "$fy" 8000
wait_for_marker "GRAVENWAKE_SKILL stormglass" 20
wait_for_marker "GRAVENWAKE_HOLD_REPEAT stormglass" 20
tap_ui 850 39
sleep 2
clear_logs
tap_ui 780 460
wait_for_marker GRAVENWAKE_HIDEOUT 60
sleep 3
tap_ui 460 39
wait_for_marker GRAVENWAKE_OATH_PANEL 20
sleep 2
adb exec-out screencap -p > build/emulator-smoke/oath.png
tap_ui 360 420
wait_for_marker "GRAVENWAKE_PINNACLE 1" 60
sleep 5
adb exec-out screencap -p > build/emulator-smoke/belfry.png
tap_ui 850 39
sleep 2
clear_logs
tap_ui 780 460
wait_for_marker GRAVENWAKE_HIDEOUT 60
sleep 3
tap_ui 460 39
wait_for_marker GRAVENWAKE_OATH_PANEL 20
sleep 2
tap_ui 360 529
wait_for_marker "GRAVENWAKE_HART 1" 60
sleep 5
adb exec-out screencap -p > build/emulator-smoke/hart.png
tap_ui 850 39
sleep 2
clear_logs
tap_ui 780 460
wait_for_marker GRAVENWAKE_HIDEOUT 60
sleep 3
tap_ui 460 39
wait_for_marker GRAVENWAKE_OATH_PANEL 20
sleep 2
tap_ui 360 311
wait_for_marker "GRAVENWAKE_THREADLESS 1" 60
sleep 5
adb exec-out screencap -p > build/emulator-smoke/threadless.png
adb exec-out run-as "$package" cat "$save_path" > build/emulator-smoke/league-result.json
python3 - <<'PY2'
import json
s=json.load(open("build/emulator-smoke/league-result.json"))
assert s["oath_seals"]==0 and s["pinnacle_attempts"]==1 and s["map_tier"]==2 and s["expedition"]==2
assert s["map_stock"][1]==1 and s["hunt_marks"]==0 and s["hart_attempts"]==1
assert s["loadout"]==["fault","censer","stormglass","kilnspite"]
assert s["loom_threads"]==0 and s["threadless_attempts"]==1
print("LEAGUE_OK: map portal, four skills cast, sustained touch repeats, returned to refuge, seals and marks spent, three separate pinnacle arenas entered")
PY2
adb logcat -d -v brief > build/emulator-smoke/live-log.txt
if grep -E 'SCRIPT ERROR:|SHADER ERROR:|FATAL EXCEPTION|SceneShaderGLES3: Program linking failed' build/emulator-smoke/live-log.txt; then
  echo "Android league runtime error" >&2
  exit 1
fi
echo "SMOKE_OK: installed, rendered, combat, movement, gear, stats, skill links, talents, dungeon, range inspection, comparison, Refine, lock, bulk/auto salvage, independent profiles and in-place version upgrade observed"
rm -f build/emulator-smoke/live-log.txt
