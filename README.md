# Gravenwake — original mobile action RPG

An offline 3D isometric loot-driven ARPG foundation built in Godot 4.8. The previous Signal Foundry prototype is preserved in `archive/signal-foundry-poc`. Gravenwake is an original game, with its own world, terminology, art and systems.

## Milestone 0.1 — the Broken Court

Enter a ruined court, fight packs and a guardian, pick up dropped equipment, improve your character and descend through increasingly dangerous seeded encounters. The original visual assets are procedural meshes; this is a systems-first prototype.

- Combat: Reaver Arc (melee cone), Ember Lance (projectile), Veil Step (movement with damage/invulnerability while dashing), Restorative (limited healing).
- Enemies: melee stalkers, ranged seers and a guardian with visible telegraphed attacks.
- Loot: 7 base items across weapon, armor and charm; four rarities, eight possible affixes, unique modifiers per roll, depth-scaled tiers. 24 inventory slots, equipping, salvage and currency-funded tempering.
- Progression: XP, level-ups, 10 connected talents in three branches, character stats, and repeatable depths.
- Save: local versioned JSON, atomic replacement, character/gear and current depth retained. Death or relaunch resets the current encounter, not progress. No cloud/network dependency.
- UI: movement stick, skills, health/focus/XP, inventory inspector, talent graph and minimap.

### Controls

| Android | Desktop |
| --- | --- |
| Left joystick | WASD or arrow keys |
| Arc / Lance | 1 / 2 |
| Step / Tonic | Space / Q |
| Gear / Talents | I / T |
| Touch buttons | Mouse buttons |
| Close panel | Escape |

Attacks aim toward the nearest eligible enemy, and drops are collected automatically in proximity.

## Architecture

| File | Responsibility |
| --- | --- |
| `scripts/models/items.gd` | Item bases, affix definitions, weighted rarity and seeded rolls |
| `scripts/models/character.gd` | XP, inventory, equipment, stats, crafting, save/load |
| `scripts/models/talents.gd` | Talent definitions and prerequisite validation |
| `scripts/models/combat.gd` | Skill definitions, cooldowns, damage and mitigation |
| `scripts/world.gd` | Seeded encounter layout and procedural ruin geometry |
| `scripts/hero.gd`, `scripts/enemy.gd` | Movement, AI, telegraphs and meshes |
| `scripts/game.gd` | Runtime encounter, progression and combat orchestration |
| `scripts/hud.gd` | Responsive HUD, touch input and menus |

### Build and test

Open the project in Godot 4.8 stable or run:

```bash
godot --headless --editor --import --quit
godot --headless --script tests/run_tests.gd -- --test
godot --path .
```

GitHub Actions produce a signed ARM64 debug APK, an x86_64 emulator APK and a desktop preview. The Android smoke job installs and launches on an API 29 emulator, checks real rendered pixels, uses touch combat and movement, and records screenshots and logs. Download artifacts from a successful Actions run. Debug signing is disposable; uninstall previous debug builds if Android reports signature incompatibility (this can erase local saves).

## Next milestones

1. **Combat engine** — damage components, offensive/defensive mechanics, hit events, statuses, targeting and support modifiers.
2. **Item systems** — larger slot catalog, implicit and explicit affixes, prefix/suffix constraints, item levels, crafting operations and currencies.
3. **Character build system** — skill acquisition, linked modifiers, extensible graph, ability scaling and character archetypes.
4. **World systems** — dungeon layouts, biome templates, enemy families, bosses, zones and repeatable endgame modifiers.
5. **Presentation** — original models, animation, VFX, sound, accessibility, real-device optimization and stable release signing.

These features are planned, not yet implemented. Current combat, affix balance, layouts, art, and performance remain provisional. No multiplayer, trading, campaign, audio, or benchmark on actual mobile hardware.
