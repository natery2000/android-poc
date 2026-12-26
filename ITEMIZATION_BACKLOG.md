# Itemization audit — v0.7 / future skill releases

This is a design backlog, not a promise that these mechanics exist yet. It is based on the current catalogs in `scripts/models/items.gd`, `stats.gd`, `combat.gd`, `skillbook.gd` and `talents.gd`. Keep new content tied to a skill or build archetype; avoid flooding the global affix pool with irrelevant rolls.

## 1.0 implementation update
- Implemented Stormglass and the Weave three-lane passive discipline: velocity, lifetime, projectile count, projectile damage, spell crit, cast speed, chain, pierce and penetration. New caster bases: Galvanic Wand, Saltbound Grimoire, Copper Sceptre. New explicit affixes: projectile speed, duration, projectile damage, spell critical chance; Momentum and Enduring supports. Six source-gated fixed-stat uniques. The historical audit below identifies original gaps; these completed pieces supersede the conflicting statements.
- **Next recommendation:** dedicated void/decay DoT spell plus separate DoT/ailment stats, typed spell-only added damage, specialist caster robe/hood/gloves, ward recharge, and a crafting eligibility preview. Avoid expanding the affix pool before the mechanics are implemented. Unique rule-changing effects and weapon compatibility are still future work.

## Pre-1.0 coverage (historical)

- 29 bases across 8 slots: 6 weapons, 3 offhands, 4 heads, 4 body armors, 2 gloves, 3 boots, 3 charms, 4 rings. The weapon entries are Iron Edge, Ash Sabre, Rift Staff, Void Blade, Rime Rod and Ashwood Longbow. Weapons and offhands currently do not impose skill or two-handed restrictions.
- 47 explicit affix families, weighted by slot and item level, with 3 prefix/3 suffix limits for Rare/Mythic. T5–T1 unlock at iLvl 1/4/7/10/13. New high-level gates are Rending (physical increased damage, 16), Forked (+1 projectile, 17), and Illuminated (fixed +2 skill ranks, 18). Crafting never changes the base's original item level.
- Attack/spell, all five flat damage types, elemental/void increased damage, crit, duration-independent ailment stats, penetration, life/focus/ward/armor/evasion/block, elemental and void resistance, speed, chain/pierce, area and skill ranks are covered to varying degrees.
- Ten learnable active combat skills plus Veil Step and Restorative; only Briar Volley is a true ranged attack. No weapon requirements or class locks. All skills share the power/spell and global damage model.

## Prioritize spell progression

The player prefers spell builds; caster content is a first-class progression path, not an afterthought to weapon attacks. The next skill milestone should lead with a new spell and its supporting itemization. Several present spell skills (Lance, Brand, Rime Wake, Gloam Orb, Pyre Circle, Censer) exist but use an overly generic gear pool and offer few competing endgame directions.

| Priority | Caster-specific gap | New skill + gear direction |
|---|---|---|
| P1 | Only Rift Staff and Rime Rod are clearly spell-focused weapons; offhands largely boil down to generic ward and a rank/area lantern. No strong caster choices by element or spell tag. | Add wands/scepters and staves with distinctive cast speed, flat spell damage, elemental/void affinity, and focus/ward tradeoffs; add grimoires, ritual vessels and orbs as alternatives to the Lantern and shield. Include early, middle and chase bases. |
| P1 | Increased spell damage, global crit and cast speed exist, but spell crit, typed added damage to spells, spell-only penetration and tag-specific ranks are absent. | Add scoped spell affix descriptors (e.g. cold projectile, void DoT, storm chaining). Separate additive spell scaling from global stats; expose effective cast plans and comparison DPS. Maintain mutually exclusive rank groups and enforce the effective rank cap. |
| P1 | One chain spell (Brand), two projectile spells (Lance/Gloam), no independent hop/range tuning or projectile speed gear; multiple spells feel mechanically similar. | A new frost/storm projectile spell built for clear and single-target variants, paired with projectile speed, chain/pierce choices, distinct caster bases and compatible supports. Cap fan/chain count and use shared hit ledgers to avoid accidental shotgunning. |
| P1 | Censer's field pulses are direct hits; no dedicated scalable DoT spell, duration or DoT multiplier affixes. | An original void decay spell or spreading rot curse, paired with duration, spell/void DoT modifiers and ritual relics. Damage-over-time should not crit or leech; compare sustained damage separately from first-hit DPS. |
| P1 | Focus-based sustain, ward and defensive recovery lack spell-specific gear tradeoffs. | Offer caster robe/hood/gloves/boots and talismans with casting, focus-cost, ward recovery, ailment mitigation and defense options. Make spending a prefix/suffix on sustain a genuine alternative to raw damage. |
| P2 | No persistent aura/trigger/channelling spells yet; no useful cooldown, duration or cast-while-moving progression. | Introduce one original caster mechanic at a time with mobile-friendly targeting, bounded entity counts and a clean resource model, then add matching gear and supports. |

Recommended next skill: **a frost shard or storm projectile spell** with separate clear and boss supports, caster weapon/offhand bases, scoped affix availability, and explicit comparison metrics. Follow with a true void DoT spell. Melee and ranged attack additions can follow rather than delaying caster itemization.

## Gaps, recommended paired content

| Priority | Gap in today's catalogs | Pair with a future skill or archetype |
|---|---|---|
| P2 | No dedicated bow damage/attack bases beyond one bow, no quiver, crossbow, heavy axe or maul; staff and bow can be worn with shield/lantern. Global broad rolls often make a spell-focused weapon useful for attacks. | Ranged attack release: original bow/crossbow families, quiver offhand, weapon compatibility and actual local weapon damage. Two-handed tradeoff rather than a free extra offhand. Add bow-specific attack speed/physical/accuracy affixes; migrate existing combinations safely. |
| P2 | Physical increased damage only appears from the new iLvl16 roll (and talents); barebones melee weapon differentiation, no on-hit or bleed-specialist base. | Heavy melee/bleed release: great weapon vs fast blade, modest bleed multiplier, bleed duration, conditional damage vs bleeding targets; explicit capped, predictable rule and useful comparisons. |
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
