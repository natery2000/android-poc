# Gravenwake — original mobile action RPG

An offline isometric loot-driven ARPG in Godot 4.8, with original world, terminology, assets and mechanics. The Signal Foundry prototype is preserved in `archive/signal-foundry-poc`.

## Release 1.1 — The Black Kiln

- **Every map:** three distinct Black Kiln retinues occupy ordinary rooms. Each has one elite Foreman and marked guards, counted as regular map monsters (no additional waves, button, waiting or cache requirement). Edge foremen leave fire patches, Bulwark foremen strike with armored slams, and Wit foremen use quick storm spells. Each cleared retinue auto-banks its own marks; minimap triangles and the HUD show outstanding packs. Retinues give one mark in T1–5, two in T6–16, plus one on Accursed routes.
- **Focused crafting:** in the refuge, Gear → select an unequipped Fine/Rare/Mythic item → Black Kiln. Choose a specific existing prefix/suffix or a vacant slot, then choose Edge (damage/crit/ailments), Bulwark (defense/recovery) or Wit (skill/speed/resource scaling). A weighted random affix in that family is rolled within the original item's side, level and slot restrictions. Other explicit modifiers, rarity, base, implicit and identity remain exactly intact. The same affix may be rerolled; no guaranteed T1, uniques excluded. Costs 2–6 marks. Ash from T1–5 supports iLvl1–7; Iron from T6–10 supports iLvl1–12; Obsidian from T11–16 supports all levels. Higher grades may pay lower costs; lowest eligible grade used first. No new pinnacle boss. Sepulchral Loom is now a 40% legacy encounter. Oath 35%, Hunt 45%, Gravefault 35%.
- **Kilnspite (level 4):** three burning iron splinters with one intrinsic pierce, 72% fire/28% physical, 11 focus and 1.12s cooldown. Shared per-cast hit ledger prevents projectile shotgunning. Scales with cast speed, fire/physical/spell/projectile damage, crit, added damage, projectile count/speed/pierce/chain and ailments; compatible with Fan, Needle, Momentum, Affliction, Weight and similar supports. Initial balance needs real playtesting.
- **Spell art:** new additive gradient meshes for crescent cleave, impact fracture, ice spikes, pyre flames, forked chain lightning, individual projectile silhouettes, ground fissure and vigil sigils. No dynamic spell lights; 42 transient meshes, 96 projectiles, shared projectile mesh/material cache. Visuals never consume simulation RNG. Enemy warning/attack mechanics remain authoritative.
- **Art kit:** original folded cloaks, beveled shields, ridged blades and asymmetric armor; pointed stone arches, tombs, dead trees, weapon racks, barrels, furnaces, crystal outcrops and Kiln stations. More muted masonry, ground below the map boundary, and slightly closer perspective camera. Props stay cosmetic/non-colliding and static material batching remains. Compatibility renderer preserved; actual frame rate on phones and art readability require player feedback.
- **Pinnacles:** Bellkeeper, Hart, Threadless gain 50% more maximum life than 1.0.2; phase percentages, damage and reward tables unchanged.
- Android versionCode 11 (1.1.0), save schema 9. Migrates schema 1–8, preserves equipment, profiles, maps, past currencies and earned progress; new wallet starts empty. Same app ID and permanent APK certificate.

### Google Play readiness (future milestone)

Keep the existing APK pipeline until a closed beta is authorized. Create a Play Console account, separately verify current target SDK and 16 KB native-library alignment, produce a signed release AAB, plan Play App Signing with the existing certificate if retaining sideload upgrade compatibility, and conduct device testing for performance, save migration and lifecycle/resume. Prepare an original store listing, icon/screenshots, content rating, privacy policy and matching Data safety declaration. No public publishing or monetization is initiated by this release.

## Hotfix 1.0.2

- All three pinnacle bosses have ten times their previous maximum life. Their damage, attack cadence, defenses, arena level and reward tables are unchanged. Bellkeeper and Threadless still have their two proportional phase gates.
- Teleport to End appears after the map guardian and every normal enemy are defeated, with no living league enemies or pending encounter waves. It lands safely inside the final chamber but outside the automatic portal trigger. This is optional, retains loot and does not reset or complete an active mechanic.
- Expeditions now roll theme, topology, size, event locations and terrain from the character seed and expedition number independently of chart tier and route. Tier still sets enemy strength, pack density, item level and progression; risk still modifies combat and rewards. The first expedition is a predictable entry crypt.
- Orthogonal geometry is intentional in fortified interiors. Ironhold Keep has crenellated masonry, rectangular halls, banners and its own Castellan; natural fen and frost maps favor winding corridors. The Waygate previews the same upcoming theme for every tier instead of giving tiers misleading permanent map names.
- Loom: first charge (2.7s normal / 4.05s overcharge) and first wave must finish to summon the second. Its final 55% tracks guardian kills; the final kill banks the reward without idle waiting or returning to the loom. HUD indicates charge range and remaining guardians.
- Android version code 10; existing save schema and signing identity preserved.

## Hotfix 1.0.1

- Stormglass: base velocity 4.8 (was 9), 2.1s life (was 2.4), 1.05s cooldown (was 0.78), 0.54 damage multiplier (was 0.74). Each cast hits an individual enemy at most once across every mote, bounce and chain. Existing speed, lifetime, count and damage scaling remains.
- Gravefault: a three-site chain of actual adjacent rooms connected with lit, snaking floor fissures that appear as each nest is cleared. Burrowlings, Shellbacks, Rot Spitters and the multi-segment Rootburrow Wyrm replace humanoid packs; the guardian alternates bite and aimed void pools.
- Maps: staggered ruins, curving passages and splayed chambers use continuous polygon floor and collision edges, rather than a visible orthogonal tile grid. The navigation raster is internal; projectile reflection uses the actual contour. The initial T1 introductory layout retains its predictable entry lane. Invalid geometry falls back to a safe connected layout.
- League cache: Claim All transfers rewards across all pages up to available bag space, preserving unclaimed items and bypassing auto-salvage.
- Skillbook identifies Binding Pages as the drops from The Threadless, not pagination. Minimap shows the true floor contour and revealed Gravefault veins.
- Android version code 9; save schema and permanent signing identity unchanged.

## Release 1.0 — Sepulchral Loom

- **World and presentation:** six environmental families (ossuary, cloister, forge, fen, sanctuary, frost), five actual room footprints, irregular slate/stone paving, earth, rubble, masonry, altered room silhouettes, sculpted procedural character and enemy geometry, visible caster weapons, and a perspective camera with a lower viewing angle. Compact original blackened-metal HUD and serif headings; no imported game artwork. Keep the mobile Compatibility renderer and shared navigation grid.
- **Stormglass (level 2):** casts three wandering storm motes that reflect off walls, expire by lifetime, and use a per-cast 0.65-second target re-hit lockout. Scales with count, velocity, duration, projectile/spell/storm damage, spell crit, penetration, cast speed, pierce and chain. Momentum and Enduring join the support pool. New Weave discipline has Velocity, Persistence and Voltage paths. Three caster bases and four explicit affix families. Hold any skill button to recast on cooldown when focus permits.
- **Maps and encounters:** walk through an unlocked exit to automatically return to the refuge. Emergency HOME remains a confirmed abandon action. Current league Sepulchral Loom in every map: clear its room and choose weave (6 seconds, two waves, one thread) or overcharge (9 seconds, tougher waves, two threads). Six threads enter the Unwoven Vault; defeat the Threadless and its tether phases for a Binding Page and two gear rewards. Gravefault (35% of maps) is an original three-site wandering fissure event: approach each after clearing nearby foes, clear the host, defeat its last guardian, and automatically bank guardian-level loot.
- **League economy:** Oath 35% and Hunt 45% per map, independently; Bell warning is one second. Maximum Vow awards six seals, three full Vows buy a Belfry entry (18 seals), expected 8.57 maps per entry. Four Hunt marks buy a Winter Court entry, expected 8.89 maps. Vault entry takes three overcharged or six normal successes. These averages assume completed encounters; random appearances and deaths vary. Shared 40-slot cache.
- **Fourth support:** clear T16, reach natural mastery 8 on the chosen skill, defeat Threadless twice and spend two Binding Pages at refuge. Exactly one skill per character may receive a permanent fourth support; existing links and mastery remain intact.
- **Unique rarity:** fixed base/implicit values, no random affixes; protected from auto/bulk salvage. Manual salvage still requires confirmation. Ordinary unique chances are per eligible gear roll, not per monster; pinnacle odds apply to the second reward, replacing a Mythic. Rates are initial balance targets, not guaranteed outcomes.

| Unique | Minimum iLvl | Source | Chance |
|---|---:|---|---:|
| Wayfarer's Oath | 3 | Global | 0.30% |
| Glassweather | 6 | Global | 0.15% |
| Lantern of Drowned Stars | 13 | Global | 0.05% |
| The Silent Toll | 8 | Bellkeeper | 12% |
| Winter's Testament | 12 | Hart | 13% |
| The Unspun Codex | 14 | Threadless | 10% |

- **Upgrade:** schema 8, Android versionCode 8, versionName 1.0.0. Same package and pinned persistent signing cert. Existing seals triple during migration so previously earned boss access retains purchasing power. Character slots, items, tree, maps and league progress preserved. The map rule remains 1–16 and drops up to iLvl18 (guardian/pinnacle). Report balance, camera, and device frame-rate issues after real play.

## Milestone 0.7 (historical) — Hearthstone Refuge & The Pale Hunt

- **Hideout:** every character logs into the safe Hearthstone Refuge, with a Waygate for maps and the Leagues panel for both pinnacle bosses and their shared persistent 24-slot reward cache. Return HOME at any time with confirmation; leaving an unfinished encounter forfeits the entry cost, uncollected ground loot and unbanked encounter rewards. Death returns to the refuge. Relog does not resume a map.
- **Fixed endgame:** 16 named map tiers, procedurally generated 10–16 room layouts across three environmental styles. Safe entry room, terminal guardian before the exit, guardian + 75% ordinary foes to clear. T1 unlimited. Higher charts are consumed on entry; completion returns a same-tier chart plus one next-tier chart, unlocks the next tier (cap 16), and opens the exit. Elites can drop replacement charts. Risk influences density/difficulty and reward quantity, not item level. Three selectable risk profiles rather than craftable chart affixes in this milestone.
- **Item level and crafting:** area level = map tier (1–16); ordinary items = area level, elite items = area +1, guardian items = area +2 (maximum new drop iLvl18). Both pinnacle arenas scale to unlocked tier, with minimum levels 6/10, and award guardian-level gear. Every craft uses the original item level, including the weighted grade and affix-slot eligibility. T5/T4/T3/T2/T1 unlock at 1/4/7/10/13; the inspector shows its best possible tier. New high-level T1-only affixes Rending (iLvl16 increased physical damage), Forked (iLvl17 +1 projectile), Illuminated (iLvl18 fixed +2 skill ranks). All legacy item levels, rolls and base stats remain valid.
- **Oath mobile flow:** clear nearby ordinary foes and tap the in-world bell button, not a modal. Three-second telegraph with spawn warning circles on the far side gives time to reposition. Bank or escalate after the first two cleared waves; the third automatically banks all six seals, gear, and materials without a tap. The Belfry entry is now in the refuge rather than a map entrance.
- **The Pale Hunt:** three blue trail signs in ordinary rooms. Clear nearby foes, approach to mark each sign automatically, then hunt the quarry revealed in the farthest traced room. Slay the quarry for one persistent mark and exclusive rare reward; claim from league cache. Spend four marks from the refuge for the Winter Court, a separate frost arena. The Hart alternates charged strikes and lingering frost patches; avoid standing in the hazard. Victory awards two Mythics including Hartbound Mantle. Quarry Treads and Rimeblood Band are exclusive Hunt bases.
- **Migration:** schema 7 converts old depth to a capped unlocked map tier and supplies two charts at each newly unlocked tier above 1, preserving gear, currency, levels, mastery, tree, existing league rewards and character slots. APK version code 7; same pinned signing certificate. Enemy simulation bounded by proximity; distant active condition ticks still run. Performance and combat balance require real-device feedback.
- **Next releases:** see [Itemization audit and backlog](ITEMIZATION_BACKLOG.md) for missing bases, affixes, skill synergies and concrete implementation priorities.

## Milestone 0.6 (historical) — The Bellkeeper’s Oath

- **Boss and descent:** every generated dungeon ends in a dedicated exit chamber with exactly one entrance, through the guardian chamber. The iron barrier physically blocks the final room until the guardian and 75% ordinary-enemy quota are complete. The introductory open court remains a separate tutorial.
- **Disciplines:** 70 nodes organized into 12 logical paths within Iron (Guard, Vitality, Strike), Veil (Focus, Spellcraft, Ward), Trail (Agility, Precision, Projectiles), and Elements (Fire, Frost, Storm). All previous IDs remain, but their prerequisites have been rearranged. Schema 6 refunds existing allocations once, at no cost, preserving total earned points, levels, gear, other progress and character slots. Overview cards show investment by path.
- **Faultline (level 3):** long directional ground attack, damages up to eight aligned targets, stops at walls; Fracture widens the fissure by 55% with a 10% damage penalty.
- **Censer’s Vigil (level 4):** automatically targets nearby enemies with a stationary fire/void field (3 pulses at 0.65s intervals, up to two concurrent fields). Afterglow adds a fourth pulse at 8% less damage per hit and 15% higher cost. First-hit damage estimates are per pulse, not total sustained DPS.
- **Bellkeeper’s Oath:** one optional bell in an ordinary chamber per generated expedition from depth 2, marked gold on the explored minimap. Clear foes near the bell then open OATH and Ring Bell. Three progressively tougher waves of 3/4/5 foes. Bank after any cleared wave (1/3/6 Oath Seals, 1/2/3 cached gear, crafting materials) or risk the unbanked rewards on the next wave. The deepest vow guarantees an exclusive rare base. Death, relaunch or leaving forfeits unbanked rewards; the spent bell does not reset until a new expedition. Trial foes do not count toward dungeon quota or regular XP/loot.
- **The Hollow Belfry:** spend six seals from an untouched dungeon entrance. Dedicated arena; the Uncrowned Bellkeeper has three alternating telegraphs, escalating attacks and two invulnerability phases (70% and 35%) that require killing two attendants each. Victory caches two Mythic items, including an exclusive Uncrowned Diadem. Return to the same depth/route/seed. Death or relaunch forfeits entry, and returns to the dungeon. No arena XP/normal drops. Challenge scales with dungeon depth (minimum 6).
- **Reward cache:** 16 persistent slots, explicit claim to bag, bypasses auto-salvage. New trials/arena require enough free cache slots. Three league-only bases are never ordinary ground drops and can be crafted normally after claiming.
- Signed APK version code 6; schema 6 (migrates versions 1–5). Debug build retains the original package and pinned owner certificate. Combat balance still needs real-device tuning.

## Milestone 0.5 (historical) — Character Workshop

- **Safe entrances:** no generated enemies in the dungeon entry room; the introductory court's entrance pack moved out. Monsters may still pursue the player once combat begins.
- **Slower progression:** XP per level is now `84 + 52*(level-1) + 3*(level-1)^2` instead of `28 + 22*(level-1)`. Existing levels, points and earned mastery ranks stay intact. Mastery requirements doubled and kill awards reduced from 3/9 to 2/5. First-time and early-game pacing are intended to be slower; exact tuning awaits device playtests.
- **Static Brand:** starts with one jump (two hits), 6.8 acquisition range, 3.8 jump range, 65% subsequent-hop damage, reduced base/flat scaling and ailment chance. Conduction increases hop retention to 78% for a 10% hit penalty and +10% focus cost; Grounding improves the first hit by 40%, removes one chain and increases focus cost by 10%. Relay, Weight, Conduction are a clear setup; Grounding is an alternative single-target setup. Additional chains still work through gear and talent investments.
- **Craft comparison:** Gear → item → Compare shows current versus projected final stats and per-loaded-skill neutral-target DPS before equipping. It refreshes after crafting; stat changes are paginated. Roll inspector is one tap away. DPS excludes secondary targets, ailments, travel, sustain, and defensive effectiveness; no universal gear score.
- **Individual salvage:** placed in the selected pack row, separate from all crafting buttons, with an item-specific confirmation. Locked items stay protected.
- **Automatic salvage:** Gear → Auto lets a character opt into exact-rarity salvage of new ground pickups only. Defaults off for every character. Existing bag/equipped/locked items are unaffected. Warning: all future pickups of enabled rarities will be salvaged, including a potential upgrade; toggles persist.
- **Transitions:** route selection acknowledges the tap immediately with a loading screen and rejects additional input while generating the next encounter. This does not yet make the synchronous generation faster.
- **64 talent nodes:** 18 new late branch nodes across iron, veil, trail. Overview and three focused branch views show prerequisites, current allocation, selection, and refund eligibility. Existing IDs preserved.
- **Character menu:** tap Menu (or M on desktop), resume, create/load three independent local character slots. Slot 1 retains the original save path; slot 2/3 use separate files. Reset a slot only via explicit confirmation. Active slot remembered between launches; save on switching. Schema 5 stores per-character salvage options and migrates schemas 1–4 without requiring uninstall. First boot continues the active character directly. External save backup/export is a future improvement.
- Android builds retain the pinned permanent certificate and version code 5. CI performs actual install, touch interactions, schema-4 migration, compare/craft, auto-salvage opt-in, create/switch slot and byte-preserving version upgrade.

## Milestone 0.4 (historical) — The Descent

- The Broken Court is the introductory encounter. Subsequent runs generate 7–9 connected rooms with branching corridors, collision walls, navigation and wall-aware combat. Three distinct area styles: Sunken Ossuary, Hollow Cloister and Ashen Bastion.
- Three enemy archetypes (warden, marksman, brute), stronger Vowed elites, three guardian variants with alternating telegraphs and an enraged half-health phase. Clear 75% of dungeon enemies and defeat the guardian to unlock the gate; the intro still requires a full clear.
- At the open gate, choose Charted, Forsaken or Accursed difficulty for the next depth, or replay the current depth with a fresh seed. Risk scales enemy life/damage/speed, pack density, elite count, expected loot, XP and item level. The map reveals explored rooms. Death resets the encounter at the same seed, route and depth.
- Bulk salvage buttons for exact rarities (Common, Fine, Rare, Mythic), across all pages. Confirm the count and payout; equipped or locked gear cannot be salvaged. Lock/unlock a pack item in its inspector.
- Refine shows each explicit roll's exact allowed range and quality bar; fixed values are marked FIXED. Refine never changes a modifier grade, and is disabled if all explicit rolls are fixed. **Displayed T1 is strongest, T5 weakest.** Old saves retain their actual grade and values; only the display numbering is reversed.
- Skill UI differentiates mastery (1–10) from effective rank and character level. Sources of +rank: Archivist (+1), Sage's Lantern implicit (+1), Studied prefix on weapon/offhand/head (item level 7+, +1; displayed T1 at item level 13+ rolls +1–2). Effective rank cap remains 15.
- Save schema 4 adds route, expedition seed counter and protected item IDs. Schemas 1–3 migrate without changing items, mastery or passive choices.
- Batched stationary geometry and character visual material groups reduce individual draw calls; idle enemies avoid unnecessary separation work. Real-device frame rate remains user/device dependent.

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

- 29 item bases, 8 slots (weapon, offhand, head, armor, hands, feet, charm, ring), 47 explicit affix definitions, built-in implicits, 36 inventory slots.
- Affixes have weighted eligibility by slot, minimum item level, modifier group, prefix/suffix, and five progressively stronger weighted tiers (displayed T5/T4/T3/T2/T1) unlocked at item levels 1/4/7/10/13. Mod groups are mutually exclusive. Common has no affixes, Fine has 1 prefix and 1 suffix maximum, Rare/Mythic have 3 of each maximum; higher rarities normally generate more mods. New item level derives solely from map area level and enemy rank, never character level or risk.
- Three currencies: dust from kills/salvage, shards from fine+ salvage and kills, sigils from rare+ salvage and guardians.
- **Temper** (5 dust) rerolls all explicit modifiers at the same rarity.
- **Inscribe** (3 dust) adds one eligible modifier if there's room.
- **Refine** (1 shard) rerolls numeric values on existing tiers without changing mod identities.
- **Ascend** (1 sigil) raises rarity and adds eligible mods, retaining existing mods.
- All crafts preserve item identity/base/level/implicit and are transactional: invalid actions cannot spend currency. Inspect base values, implicits, explicit mod sides/tiers, equipment and stats; equip or remove non-weapon gear.
- Save schema 7 migrates schemas 1–6 item identities, existing roll values, character level, XP, talent points and inventory. The same local save path is used, mastery and skill links are saved, full precision is serialized and derived item values validated. Death or relaunch returns to the refuge, retaining character progress but not the encounter.

### Controls

| Android | Desktop |
| --- | --- |
| Left joystick | WASD or arrow keys |
| Combat slots (assignable) | 1 / 2 / 3 / 4 |
| Step / Tonic | Space / Q |
| Gear / Talents / Grimoire / Menu | I / T / K / M |
| Waygate / Leagues / Home | Mouse buttons |
| Touch buttons | Mouse buttons |
| Close panel | Escape |

Attacks aim toward eligible enemies; loot auto-collects within pickup radius.

## Architecture

| File | Responsibility |
| --- | --- |
| `scripts/models/stats.gd` | Shared stat registry, addition, caps and formatting |
| `scripts/models/items.gd` | Bases, implicit/explicit modifiers, weighted rolls, validation and craft operations |
| `scripts/models/character.gd` | XP, gear, inventory, currencies, aggregation and versioned saves |
| `scripts/models/profiles.gd` | Three separate save paths, slot selection and metadata |
| `scripts/models/talents.gd` | Persistent discipline graph, connection/refund validation |
| `scripts/models/skillbook.gd` | Active skills, unlock levels, mastery, support eligibility |
| `scripts/models/combat.gd` | Tagged skill packets, accuracy, crit, block, mitigation and estimates |
| `scripts/models/conditions.gd` | Pure condition application/ticking/expiry |
| `scripts/models/maps.gd` | Fixed chart catalog, area levels, item levels and pinnacle scaling |
| `scripts/models/dungeons.gd` | Deterministic room graphs, routes, occupancy, path grid and risk modifiers |
| `scripts/world.gd` | Procedural geometry, collision, path steering and encounter layout |
| `scripts/hero.gd`, `scripts/enemy.gd` | Movement, AI, defense profiles and visual telegraphs |
| `scripts/game.gd` | Runtime orchestration, hit events, kills, loot, ward and progression |
| `scripts/hud.gd` | HUD, touch input, item inspector and character sheet |

### Build and test

```bash
godot --headless --editor --import --quit
godot --headless --script tests/run_tests.gd -- --test
godot --path .
```

GitHub Actions produce a signed ARM64 debug APK, x86_64 emulator APK, and desktop previews (including seeded illustrative item, skill links and graph examples). The Android smoke job installs and launches on API 29, validates rendered pixels, exercises touch combat/movement/new skill and opens gear/stats, links a support and allocates a talent. A second fixture launch tests schema migration in the refuge, Refine, locking and exact-rarity salvage, verifying the saved inventory. Additional real touch checks exercise map entry, return home, skills and both pinnacle portal entries. Download artifacts from a successful run. ### Persistent prototype signing

The APK identity is unchanged. Android requires the same signing certificate for upgrades. Previous builds used unrelated disposable keys. To make future updates work in-place, generate a key **once** outside the repo:

```bash
python3 tools/create_signing_bundle.py ~/gravenwake-signing-bundle.json
gh secret set GRAVENWAKE_SIGNING_BUNDLE --repo natery2000/android-poc < ~/gravenwake-signing-bundle.json
```

Or paste the JSON privately into the repository's Actions secret with that name. Keep an offline backup of the bundle; never commit it. CI requires this secret and checks the resulting certificate against the pinned public fingerprint. It refuses to build a disposable or differently signed APK. The emulator also installs a higher-version test APK without uninstalling, checks that the actual save remains byte-for-byte unchanged, and relaunches on the saved depth. If you intentionally generate a different key, also update the public certificate fingerprint in the workflow; changing keys requires another one-time installation migration. This is prototype signing, not Google Play production signing. The initial change of certificate cannot update an already installed old build; back up its save first. For debuggable builds with ADB, use `adb shell run-as com.natery2000.gravenwake find files -name gravenwake-v1.json` to locate the save and `adb exec-out run-as com.natery2000.gravenwake cat <path> > gravenwake-save.json` before uninstalling. Restore the JSON to the same private path using run-as after the new installation. If no backup, uninstalling erases local progress.

## Next milestones

1. **Endgame depth** — richer zone modifier pools, more encounter types, boss rewards and persistent expedition economy.
2. **Build content and balancing** — more skills, supports and gear with independent mechanics, build testing and item economy.
3. **Presentation** — original animated meshes, higher-fidelity environments, VFX, audio, accessibility and real-device performance.
4. **Distribution** — in-app save export/import and release QA; owner-controlled signing is now required.

No multiplayer, trading, campaign, audio or real mobile hardware benchmark yet. Balance and graphics remain provisional. Linked modifiers and rank choices are deliberately free to reconfigure within learned/cap constraints for testing; final acquisition economics and progression tuning remain open.

## 1.2.0 — Sable Procession

- **The Sable Procession** occurs every expedition: approach a cleared reliquary chamber to automatically awaken three sequential champions (fire, frost, void). Each full sequence banks one seal. Four seals unlock the Black Reliquary at map unlock tier 8; the Regent fight is level 14+ with two ward phases. No activation button, no surrounding swarm at start. Boss drops three exclusive uniques at independent weighted probabilities.
- Black Kiln is now legacy (50% after first map). Targeted line remains intact; 75% preferred-family / 25% off-family where eligible. No cost/yield nerf, no collateral line corruption. All tiers and original item level gates preserved.
- Blackhail (level 5) is repeated frost/void area hail with duration, area and pulse scaling. Sunshard (level 6) is hybrid fire/storm chaining spell. Stormglass velocity 2.85 instead of 4.8 (40.6% slower); speed scaling capped at 2.8x for that skill only. Ember Lance and Gloam Orb reduced ~10% and ~7% in hit scaling; map XP ×0.72, ground drop expectation 0.60, tonic replenishment every fifth kill.
- Five-by-five map sites, approximately 14–25 chambers; dense legacy events optional. Terrain exists only inside the footprint; outside is black void. Realistic original texture art (slate, masonry, packed earth and steel); a more detailed custom articulated hero (separate arms, shin pivots, cape, visored helm). Layered animated soft cloud VFX and original synthesized SFX/ambient wind, switchable in Menu. Art remains optimized stylized 3D, not photorealistic skeletal animation. No external audio or game assets.
- Six discipline clusters, 38 added talents including Void, Affliction, Area and additional capstones. Existing IDs unchanged. Ten new uniques (seven global, three Regent exclusive), with several tradeoffs. Save schema 10 supports prior versions.
- Android code 12, package and persistent certificate unchanged. GitHub Actions also prepares a separate non-debug signed Google Play AAB, validates bundle manifest and native ELF alignment, and assembles a listing kit. No Play upload or publication. Account details, privacy URL and disclosures need owner review. Test actual low-end phone performance before release.

Source textures/key art created specifically for this game. Audio samples generated from tools/render_audio.py (no external recordings); source media in art/ are game assets, not compiled application binaries.

## 1.2.1 — Interaction and presentation hotfix

- Loom: a wider consistent charge/interaction radius, nearby action priority, real cache capacity reservation and explicit blockers.
- Banked Oath Bell: remove model, map marker and interaction (manual bank or third vow).
- Hideout: one bottom Waygate control instead of duplicate header button.
- Passives: real miniature graph, direct talent focus; stat values visible on large selectable cards, stable IDs and allocations.
- Presentation: smoothed curved profile meshes, beveled stacked masonry, cohesive slate floor dressing and shared micro-normal materials. Original source-authored geometry remains stylized; actual low-end phone performance needs field testing.
- Android version code 13 (same package, signing identity and save schema). Google Play bundle build only, no publication.

## 1.2.2 — Crafting, linear maps and mobile performance

- Black Kiln annealing promotes one selected affix by one tier, respecting the item's level cap. Existing drop weights, affix identity and other rolls stay unchanged. Costs rise from 2/3 sigils/shards to 20/24 for the final step; variable numeric rolls preserve their percentile.
- Exchange two surplus marks for one selected-family mark at the same heat. No heat upgrading.
- Saltbound Causeway and Mourning Ravine add continuous, original single-route layouts with sequential packs, league sites, a terminal guardian and exit.
- Projectiles now use pooled skill-specific MultiMeshes and a per-tick enemy spatial index. All existing count, collision, shared hit, bounce, pierce, chain and lifespan rules remain.

### Native Windows desktop

Gravenwake now exports a portable Windows x64 release using the same game code,
content and save schema as Android. The desktop export enables a compact,
keyboard-labeled hotbar, mouse-operated panels and F11 fullscreen. The Android
export retains its existing touch layout. The Windows Actions job launches the
actual exported executable in headless smoke mode before packaging.

Extract the Windows artifact ZIP and run Gravenwake.exe alongside Gravenwake.pck.
No Android emulator or Godot installation is needed. Saves live in
`%APPDATA%\Godot\app_userdata\Gravenwake`; they are local, not cloud-synced.
