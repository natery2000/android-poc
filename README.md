# Signal Foundry

An original 3D Android game proof of concept. Recover energy shards in a compact alien basin and restore a stranded communications relay through three construction stages.

## Play

- Landscape Android: drag the bottom-left virtual joystick.
- Desktop: WASD, arrow keys, gamepad left stick, or drag the joystick with the mouse.
- Drive near a glowing shard to collect it. The rover holds up to four shards.
- Return to the amber pad to deposit cargo. Deliver four, eight and twelve shards to assemble the relay in stages.
- Expedition progress is saved locally after each pickup and delivery. A restart returns the rover to base with its cargo/progress intact. NEW RUN asks before clearing progress.

## Development

Godot **4.8 stable**, GDScript, Compatibility renderer, procedural 3D meshes and UI. No paid assets, servers, external APIs, telemetry or third-party plugins.

```sh
godot --headless --editor --import --quit
godot --headless --script tests/run_tests.gd -- --test
godot --path .
```

The headless regression suite covers resource collection, duplicate/capacity protection, progression, saving/loading, joystick events, and the complete gameplay loop.

## Android

The Android POC workflow runs tests and captures a rendered preview on hosted Ubuntu. Main pushes additionally produce a signed ARM64 debug APK. Download the `signal-foundry-android` ZIP from the completed [Actions run](https://github.com/natery2000/android-poc/actions), extract, and install the APK on an Android 7+ ARM64 device. Allow installing from the chosen source only as needed.

The CI key is intentionally disposable. Subsequent debug builds may require uninstalling the prior version, which clears progress. A stable privately stored signing key will be needed for in-place updates.

Local export requires matching Godot 4.8 templates, OpenJDK 17 and Android SDK configured in Editor Settings. The export preset uses a prebuilt Android APK template; no Gradle source build or NDK is necessary for the POC.

## Scope

First playable vertical slice: collision and rover motion, touch input, procedural scenery, HUD/radar, collection/delivery, three construction stages, local state, automated testing, and APK packaging. The CI Android 10 emulator job installs a separate x86_64 build, opens the activity, checks that Godot initialized the playable scene, exercises the touch joystick, and captures screenshots. ARM64 hardware performance and compatibility still require physical-phone testing.

Next: verify first artifact on the phone, tune orientation/controls/frame pacing, improve world detail and add a meaningful second gameplay mechanic.
