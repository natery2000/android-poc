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

adb wait-for-device
adb shell wm size 720x1280
adb shell wm density 160
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard || true
adb logcat -c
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
    adb logcat -d -v brief > build/emulator-smoke/live-log.txt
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
adb shell input tap "$sx" "$sy"
wait_for_marker GRAVENWAKE_CAST 15
wait_for_marker GRAVENWAKE_HIT 15
adb shell input tap "$fx" "$fy"
wait_for_marker "GRAVENWAKE_SKILL rime" 15
# Start inside the joystick but off-center and sustain the input. SwiftShader
# can render very slowly; a short center-to-edge swipe may begin and end
# between physics ticks. Still require movement beyond the original threshold.
adb shell input swipe "$x0" "$y0" "$x1" "$y1" 3000
if ! wait_for_marker GRAVENWAKE_MOVED 5; then
  adb shell input swipe "$x0" "$y0" "$x1" "$y1" 5000
  if ! wait_for_marker GRAVENWAKE_MOVED 15; then
    adb exec-out screencap -p > build/emulator-smoke/movement-failure.png
    exit 1
  fi
fi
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
echo "SMOKE_OK: installed, rendered, combat, movement, gear, stats, skill support linking and talent allocation observed"
rm -f build/emulator-smoke/live-log.txt
