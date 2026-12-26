# Gravenwake — original mobile action RPG

An offline isometric loot-driven ARPG in Godot 4.8, with original world, terminology, assets and mechanics. The Signal Foundry prototype is preserved in `archive/signal-foundry-poc`.

## Milestone 0.3 — The Grimoire and the Broken Court

The next build-diversity milestone preserves 0.1/0.2 progression and replaces the fixed combat loadout with four assignable combat actions plus two fixed utility actions.

- **8 combat skills**, including four new learned abilities: Briar Volley (mixed physical/frost attack projectile, level 2), Gloam Orb (void spell projectile, level 3), Grave Hammer (crushing area attack, level 4), and Pyre Circle (fire area spell, level 5). Starter skill names, keys and behavior remain.
- **12 distinct support links**, learned at character levels 1–4. Select a slot in the Grimoire, assign/swap an unlocked skill, and toggle compatible supports. A skill has one socket initially, a second at mastery rank 3 or level 6, and a third at mastery rank 6 or level 12. Each support can be linked once per skill and reused on different skills; links belong to skills, not slots.
- Skills gain mastery XP from kills while equipped, with a bonus for the killing skill. Rank increases base damage by 10% per rank above 1, rank cap 10 (effective rank cap 15 with gear). Cost, cooldown, crit, ailment chance, damage scaling, conversion, area, projectile count, pierce and chain are resolved into a bounded cast plan.
- Projectiles can fan out, penetrate enemies and redirect to nearby new targets. A shared hit ledger per cast prevents the fan from shotgunning one target. Chain count, pierce and extra projectiles are bounded to protect mobile performance. Area scaling modifies radius by the square root of the area multiplier. Conversion changes raw damage before destination-type scaling.
- **46 graph nodes** including original node IDs/prerequisites, alternate routes and trade-off capstones. Select a node to read its effect; allocate if connected, or refund for 1 dust if removing it leaves every owned node connected.
- Four build-defining item bases with distinctive implicits (extra projectiles/piercing, physical-to-fire conversion, extra chains/recovery, rank/area effects), six additional explicit affixes and derived skill modifiers.
- Original weathered stone/earth textures, irregular chamfered flagstones, medieval masonry, dark fabric and iron armor, iron braziers, hanging standards and casks. Lower camera angle, warmer firelight and earth-toned menus; simple procedural geometry remains.

### Combat

- Six actions: melee Reaver Arc, projectile Ember Lance, Veil Step dash, Rime Wake frost area, Static Brand chaining storm spell, Restorative tonic.
- Five typed damage components: physical, fire, frost, storm, void. Attack/spell/type-specific additive increases, independent tagged multiplicative modifiers, flat additions, and hit packets.
- Independent attack and cast speed, accuracy vs evasion, crit chance/multiplier, size-sensitive armor, resistance and penetration, partial block, and rechargeable ward. Regeneration and immediate capped hit leech.
- Bleed/burn tick independently using post-mitigation damage snapshots; chill slows movement and enemy attack timers; shock increases damage taken. Same-kind effects use the stronger instance, different kinds coexist. Damage-over-time cannot crit, leech or proc other hit effects.
- Spells bypass accuracy checks; block mitigates a hit by 60%. Resistance is capped at 75% before penetration, floored at -50%; block at 65%, crit chance at 95%, and leech at 25%. Ward recharges after three seconds without damage. These are prototype values, not final balance.
- Cast packets snapshot the attacker's stats at projectile creation. The reusable modifier descriptor accepts tag requirements, additive increased and independent more multipliers. The Grimoire exposes compatible support descriptors as socketed links.
- Character stats sheet shows an estimated single-target DPS baseline against a neutral target, excluding conditions, travel, chain targets and focus limits.

### Equipment and crafting

- 23 item bases, 8 slots (weapon, offhand, head, armor, hands, feet, charm, ring), 44 explicit affix definitions, built-in implicits, 36 inventory slots.
- Affixes have weighted eligibility by slot, minimum item level, modifier group, prefix/suffix, and five progressively stronger weighted tiers unlocked at item levels 1/4/7/10/13. Mod groups are mutually exclusive. Common has no affixes, Fine has 1 prefix and 1 suffix maximum, Rare/Mythic have 3 of each maximum; higher rarities normally generate more mods. Item level scales with depth and character level.
- Three currencies: dust from kills/salvage, shards from fine+ salvage and kills, sigils from rare+ salvage and guardians.
- **Temper** (5 dust) rerolls all explicit modifiers at the same rarity.
- **Inscribe** (3 dust) adds one eligible modifier if there's room.
- **Refine** (1 shard) rerolls numeric values on existing tiers without changing mod identities.
- **Ascend** (1 sigil) raises rarity and adds eligible mods, retaining existing mods.
- All crafts preserve item identity/base/level/implicit and are transactional: invalid actions cannot spend currency. Inspect base values, implicits, explicit mod sides/tiers, equipment and stats; equip or remove non-weapon gear.
- Save schema 3 migrates schemas 1 and 2 item identities, existing roll values, character level, XP, talents and inventory. The same local save path is used, mastery and skill links are saved, full precision is serialized and derived item values validated. Death or relaunch resets the current encounter, not character progress.

### Controls

| Android | Desktop |
| --- | --- |
| Left joystick | WASD or arrow keys |
| Combat slots (assignable) | 1 / 2 / 3 / 4 |
| Step / Tonic | Space / Q |
| Gear / Talents / Grimoire | I / T / K |
| Touch buttons | Mouse buttons |
| Close panel | Escape |

Attacks aim toward eligible enemies; loot auto-collects within pickup radius.

## Architecture

| File | Responsibility |
| --- | --- |
| `scripts/models/stats.gd` | Shared stat registry, addition, caps and formatting |
| `scripts/models/items.gd` | Bases, implicit/explicit modifiers, weighted rolls, validation and craft operations |
| `scripts/models/character.gd` | XP, gear, inventory, currencies, aggregation and versioned saves |
| `scripts/models/talents.gd` | Persistent discipline graph, connection/refund validation |
| `scripts/models/skillbook.gd` | Active skills, unlock levels, mastery, support eligibility |
| `scripts/models/combat.gd` | Tagged skill packets, accuracy, crit, block, mitigation and estimates |
| `scripts/models/conditions.gd` | Pure condition application/ticking/expiry |
| `scripts/world.gd` | Seeded encounter layout and procedural geometry |
| `scripts/hero.gd`, `scripts/enemy.gd` | Movement, AI, defense profiles and visual telegraphs |
| `scripts/game.gd` | Runtime orchestration, hit events, kills, loot, ward and progression |
| `scripts/hud.gd` | HUD, touch input, item inspector and character sheet |

### Build and test

```bash
godot --headless --editor --import --quit
godot --headless --script tests/run_tests.gd -- --test
godot --path .
```

GitHub Actions produce a signed ARM64 debug APK, x86_64 emulator APK, and desktop previews (including seeded illustrative item, skill links and graph examples). The Android smoke job installs and launches on API 29, validates rendered pixels, exercises touch combat/movement/new skill and opens gear/stats, links a support and allocates a talent. Download artifacts from a successful run. Debug signing is disposable; if Android reports incompatible signing, **do not uninstall without accepting loss of local saves**. Stable owner-controlled signing is still needed before ongoing distribution.

## Next milestones

1. **World and endgame** — distinct dungeon and biome generators, zone traversal, enemy families with stronger behavior, additional bosses, area modifiers and reward tables.
2. **Build content and balancing** — more skills, supports and gear with independent mechanics, build testing and item economy.
3. **Presentation** — original animated meshes, higher-fidelity environments, VFX, audio, accessibility and real-device performance.
4. **Distribution** — stable owner-controlled signing and save backup/import.

No multiplayer, trading, campaign, audio or real mobile hardware benchmark yet. Balance and graphics remain provisional. Linked modifiers and rank choices are deliberately free to reconfigure within learned/cap constraints for testing; final acquisition economics and progression tuning remain open.
