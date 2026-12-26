# Original weathered material maps

The two 128x128 PNG maps were created specifically for Gravenwake by the deterministic layered-noise and mineral-grain generator in this directory. They are seamless, small, and used by the mobile Compatibility renderer. No external or proprietary assets. The generator is development-only and requires Python, NumPy and Pillow; the game loads the checked-in PNGs without Python.

## 1.1 original mesh and effect kit

The source-authored geometry modules are in `scripts/sculpt.gd` (folded fabric, shields, sword blades, voussoirs, biome-specific props and Kiln stations) and `scripts/effects.gd` (procedural vertex-gradient spell effects). The unlit, additive Compatibility-compatible shader is in `art/shaders/spell_light.gdshader`. All assets have been built for this project; there are no externally licensed game assets or generated binary models.
