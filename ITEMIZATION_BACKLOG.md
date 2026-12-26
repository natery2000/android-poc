# Itemization audit — v0.7 / future skill releases

This is a design backlog, not a promise that these mechanics exist yet. It is based on the current catalogs in `scripts/models/items.gd`, `stats.gd`, `combat.gd`, `skillbook.gd` and `talents.gd`. Keep new content tied to a skill or build archetype; avoid flooding the global affix pool with irrelevant rolls.

## Current coverage

- 29 bases across 8 slots: 6 weapons, 3 offhands, 4 heads, 4 body armors, 2 gloves, 3 boots, 3 charms, 4 rings. The weapon entries are Iron Edge, Ash Sabre, Rift Staff, Void Blade, Rime Rod and Ashwood Longbow. Weapons and offhands currently do not impose skill or two-handed restrictions.
- 47 explicit affix families, weighted by slot and item level, with 3 prefix/3 suffix limits for Rare/Mythic. T5–T1 unlock at iLvl 1/4/7/10/13. New high-level gates are Rending (physical increased damage, 16), Forked (+1 projectile, 17), and Illuminated (fixed +2 skill ranks, 18). Crafting never changes the base's original item level.
- Attack/spell, all five flat damage types, elemental/void increased damage, crit, duration-independent ailment stats, penetration, life/focus/ward/armor/evasion/block, elemental and void resistance, speed, chain/pierce, area and skill ranks are covered to varying degrees.
- Ten learnable active combat skills plus Veil Step and Restorative; only Briar Volley is a true ranged attack. No weapon requirements or class locks. All skills share the power/spell and global damage model.

## Gaps, recommended paired content

| Priority | Gap in today's catalogs | Pair with a future skill or archetype |
|---|---|---|
| P1 | No dedicated bow damage/attack bases beyond one bow, no quiver, crossbow, heavy axe or maul; staff and bow can be worn with shield/lantern. Global broad rolls often make a spell-focused weapon useful for attacks. | Ranged attack release: original bow/crossbow families, quiver offhand, weapon compatibility and actual local weapon damage. Two-handed tradeoff rather than a free extra offhand. Add bow-specific attack speed/physical/accuracy affixes; migrate existing combinations safely. |
| P1 | Physical increased damage only appears from the new iLvl16 roll (and talents); barebones melee weapon differentiation, no on-hit or bleed-specialist base. | Heavy melee/bleed release: great weapon vs fast blade, modest bleed multiplier, bleed duration, conditional damage vs bleeding targets; explicit capped, predictable rule and useful comparisons. |
| P1 | Fire, frost, storm, and void share mutually exclusive increased elemental-family prefixes; no focused ailment duration, DoT multiplier, or dedicated ailment base beyond Rimeblood Band. Censer uses repeated direct hits, not a true scalable DoT field. | Hemorrhage or blight skill: separate hit and DoT scaling, duration and tick cap, ailment-specific modifiers, no unintended hit/leech/crit multiplication. Add catalyst/charm and robe base with relevant implicits. |
| P1 | Only global +skill ranks, no specialty ranks; high-level Lantern + implicit is unusually powerful for almost every spell. No local skill-type ranks and no unique rank-heavy attack counterpart. | Skill-specialization release: tagged rank mods for fire/projectile/melee etc., exclusivity and effective-rank cap, avoid additive stack inflation and maintain legacy Studied/Illuminated. |
| P2 | Projectile count (new iLvl17), chain and pierce are supported, but no speed, lifetime, fork behavior or return; chain stats do not benefit most projectile skills. | Shard/ranged release: projectile speed/range as distinct stats with hard travel/lifetime bounds; visual spell and attack viability; only introduce fork/return if shared-hit tracking handles them safely. |
| P2 | Ward appears on a few base types; armor/evasion/ward are not parallel base families for every armor slot. No pure evasion body/head family or meaningful mixed-defense tiers; no ward recovery delay/rate mods, attack vs spell block split, physical damage reduction or damage taken scaling. | Defensive/guard skill release: dedicated armor/ward/evasion base families across armor/head/hands/feet; ward recharge rate/delay, guard efficacy and recovery affixes. Add affix tags to avoid low-value defense affixes on offensive jewelry. |
| P2 | Focus max, regen, cost reduction and recovery are shared; no triggered cost benefits, resource scaling damage, cooldown modifiers, or reservation system. | Sustain/channelling skill: channel cost and tick cadence, recovery tradeoffs, focus-dependent damage and focused wand/relic bases. Keep actual touch usability and no uncontrolled cast loops. |
| P2 | Almost no conversion (Coals implicit physical -> fire only), no skill-specific penetration, added damage as other types, or type-specific defenses beyond fixed resistances. | Conversion skill: add one typed conversion or extra-damage stat at a time, enforce conversion ordering and caps, test final elemental damage and avoid circular conversion. |
| P3 | No aura, summons, traps, mines, reactive skills or buff duration stats. | Add only when a real supporting skill exists; design mobile auto-targeting and bounded persistent entities first. Then introduce matching skill tags, cooldown/duration, and minion-specific base and affix families. |
| P3 | All item levels use the same normal base pool; rarity is affix count, not true named build-defining unique behavior. Several implicits are widely applicable rather than transformative. No conventional base acquisition thresholds, socket-specific item effects, or deterministic targeting craft. | Expand tiered item bases and original league-exclusive rule-changing gear with explicit source/level restrictions; introduce a crafting catalog showing eligible affixes rather than opaque gambling. |

## Implementation discipline

1. Pick one new skill family and define its mechanics and tags before adding its gear.
2. Add at least one viable low-level base, an intermediate option, and a high-ilvl chase base/mod; differentiate local vs global damage when implemented.
3. Simulate eligible pools by slot/ilvl/rarity; verify affix weights, mutually exclusive groups, numerical power budgets and best/worst outcomes.
4. Test drops and every crafting action against the same rules; refine values within tier, preserve iLvl, show possible ranges and level gates.
5. Maintain old save IDs and values; add schema migration only for actual compatibility changes. Test an existing character and a fresh one.
6. Validate actual Android touch gameplay, frame pacing, and clarity for the new build. Do not make every new affix globally available.
