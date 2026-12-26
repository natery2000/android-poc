# Development guide

- User's objective: a practical, ambitious Android 3D game POC with minimal additional spend and minimal repetitive AI work.
- Godot 4.8 stable and GDScript; Compatibility renderer for broad mobile support. Do not switch engine without the user's direction.
- Maintain a fully playable vertical slice. Keep core game rules in scripts/progress.gd and procedural world/visuals in scripts/game.gd and scripts/geometry.gd.
- Keep third-party assets/dependencies, remote services, expensive builds, and spending out unless requested. Preserve offline gameplay.
- Run the headless import and tests before pushing. Use GitHub Actions to do rendering verification and Android exports. Inspect summaries and failing log sections rather than repeatedly ingesting entire logs.
- Public repository: never commit credentials, signing keys, personal information, or downloaded binaries; keep CI token read-only. Use GitHub artifacts for APKs.
- Document design changes in README and update tests with gameplay changes. Avoid unnecessary restructuring.
- Do not claim Android performance, signing, installation or visual quality is verified without the corresponding test result.
