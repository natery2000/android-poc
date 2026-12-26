# Gravenwake development guide

- Build an original, deep isometric loot-driven ARPG for Android, using Godot 4.8 stable and GDScript. Keep the Compatibility renderer and prior tested Android pipeline. Do not use proprietary game art, text, maps, characters, or recreate a particular existing game.
- Prioritize a playable loop, extensible data-driven mechanics, and offline gameplay; avoid external dependencies or spend unless approved.
- Models in scripts/models own item generation, character state, talent graph, and combat formulas. The game orchestrator connects models and visuals. Keep simulation rules out of HUD drawing.
- Define content with stable IDs, explicit RNG, versioned serialization, and tests. Expand existing models instead of starting over. Preserve player saves via migrations when changing schema.
- Run headless import and gameplay tests before pushing. Use GitHub Actions for signed debug APK export, actual Android 10 emulator install/launch/input, and rendering verification. Inspect relevant log excerpts, not entire logs. Keep commits coherent and avoid excessive CI reruns.
- Never commit credentials, signing keys, personal information, or binaries. GitHub artifacts are the distribution path. Do not claim device performance or hardware validation without evidence.
- Keep README current with controls, architecture, known limitations and next milestone.
