extends RefCounted
# Stable IDs; coherent lanes, forward-only prerequisite paths.
const GROUPS := {"iron": ["Guard", "Vitality", "Strike"], "veil": ["Focus", "Spellcraft", "Ward"], "trail": ["Agility", "Precision", "Projectiles"], "elements": ["Fire", "Frost", "Storm"], "weave": ["Velocity", "Persistence", "Voltage"], "occult": ["Void", "Affliction", "Area"]}
const NODES := [
	{"id":"origin","name":"Resolve","desc":"+10 health","requires":[],"stats":{"max_health":10},"col":5,"row":0,"group":"core","any":[],"major":false,"lane":"Resolve"},
	{"id":"plate","name":"Forged Plate","desc":"+9 armor","requires":["origin"],"stats":{"armor":9},"col":0,"row":1,"group":"iron","any":[],"major":false,"lane":"Guard"},
	{"id":"shield","name":"Shieldcraft","desc":"+7% block","requires":["plate"],"stats":{"block":0.07},"col":0,"row":2,"group":"iron","any":[],"major":false,"lane":"Guard"},
	{"id":"redoubt","name":"Redoubt","desc":"+15 armor","requires":["shield"],"stats":{"armor":15},"col":0,"row":3,"group":"iron","any":[],"major":false,"lane":"Guard"},
	{"id":"vigil","name":"Vigil","desc":"+12 armor, +1 life/sec","requires":["redoubt"],"stats":{"armor":12,"life_regen":1},"col":0,"row":4,"group":"iron","any":[],"major":false,"lane":"Guard"},
	{"id":"bulwark","name":"Iron Heart","desc":"+18 armor, +15 health","requires":[],"stats":{"armor":18,"max_health":15},"col":0,"row":5,"group":"iron","any":["vigil","fortress"],"major":false,"lane":"Guard"},
	{"id":"bastion","name":"Bastion","desc":"+12% block, +10 armor","requires":["bulwark"],"stats":{"block":0.12,"armor":10},"col":0,"row":6,"group":"iron","any":[],"major":false,"lane":"Guard"},
	{"id":"ironvow","name":"Iron Vow","desc":"+20 armor, +8% block; -12% cast speed","requires":["bastion"],"stats":{"armor":20,"block":0.08,"cast_speed":-0.12},"col":0,"row":7,"group":"iron","any":[],"major":true,"lane":"Guard"},
	{"id":"endurance","name":"Endurance","desc":"+10% increased health","requires":["origin"],"stats":{"health_inc":0.1},"col":1,"row":1,"group":"iron","any":[],"major":false,"lane":"Vitality"},
	{"id":"steadfast","name":"Steadfast","desc":"+2 life/sec","requires":["endurance"],"stats":{"life_regen":2},"col":1,"row":2,"group":"iron","any":[],"major":false,"lane":"Vitality"},
	{"id":"fury","name":"Bloodlust","desc":"+4% leech","requires":["steadfast"],"stats":{"leech":0.04},"col":1,"row":3,"group":"iron","any":[],"major":false,"lane":"Vitality"},
	{"id":"fortress","name":"Fortress","desc":"+20 health, +12% health","requires":["fury"],"stats":{"max_health":20,"health_inc":0.12},"col":1,"row":4,"group":"iron","any":[],"major":false,"lane":"Vitality"},
	{"id":"laststand","name":"Last Stand","desc":"+30 health","requires":["fortress"],"stats":{"max_health":30},"col":1,"row":5,"group":"iron","any":[],"major":false,"lane":"Vitality"},
	{"id":"crossblood","name":"Vampiric Pact","desc":"+6% leech; -8% health","requires":["laststand"],"stats":{"leech":0.06,"health_inc":-0.08},"col":1,"row":6,"group":"iron","any":[],"major":true,"lane":"Vitality"},
	{"id":"steel","name":"Tempered","desc":"+4 power","requires":["origin"],"stats":{"power":4},"col":2,"row":1,"group":"iron","any":[],"major":false,"lane":"Strike"},
	{"id":"rage","name":"Wrath","desc":"+12% attack damage","requires":["steel"],"stats":{"attack_inc":0.12},"col":2,"row":2,"group":"iron","any":[],"major":false,"lane":"Strike"},
	{"id":"edge","name":"Severance","desc":"+12% attack speed","requires":["rage"],"stats":{"attack_speed":0.12},"col":2,"row":3,"group":"iron","any":[],"major":false,"lane":"Strike"},
	{"id":"bloodforge","name":"Blood Forge","desc":"+16% attack damage","requires":["edge"],"stats":{"attack_inc":0.16},"col":2,"row":4,"group":"iron","any":[],"major":false,"lane":"Strike"},
	{"id":"execution","name":"Execution","desc":"+20% physical damage","requires":["bloodforge"],"stats":{"physical_inc":0.2},"col":2,"row":5,"group":"iron","any":[],"major":false,"lane":"Strike"},
	{"id":"razorwind","name":"Razor Wind","desc":"+18% physical damage","requires":["execution"],"stats":{"physical_inc":0.18},"col":2,"row":6,"group":"iron","any":[],"major":true,"lane":"Strike"},
	{"id":"veil","name":"Deep Well","desc":"+12 focus","requires":["origin"],"stats":{"max_focus":12},"col":3,"row":1,"group":"veil","any":[],"major":false,"lane":"Focus"},
	{"id":"clarity","name":"Clarity","desc":"+1.5 focus/sec","requires":["veil"],"stats":{"focus_regen":1.5},"col":3,"row":2,"group":"veil","any":[],"major":false,"lane":"Focus"},
	{"id":"well","name":"Conduit","desc":"+15 focus, +6 spell power","requires":["clarity"],"stats":{"max_focus":15,"spell_power":6},"col":3,"row":3,"group":"veil","any":[],"major":false,"lane":"Focus"},
	{"id":"meditation","name":"Meditation","desc":"+2 focus/sec","requires":["well"],"stats":{"focus_regen":2},"col":3,"row":4,"group":"veil","any":[],"major":false,"lane":"Focus"},
	{"id":"wellspring","name":"Wellspring","desc":"-12% focus costs","requires":["meditation"],"stats":{"cost_reduction":0.12},"col":3,"row":5,"group":"veil","any":[],"major":false,"lane":"Focus"},
	{"id":"swift","name":"Swiftcraft","desc":"+12% recovery speed","requires":[],"stats":{"recovery_inc":0.12},"col":3,"row":6,"group":"veil","any":["wellspring","ether"],"major":false,"lane":"Focus"},
	{"id":"wellmaster","name":"Well Master","desc":"+15% reduced focus costs","requires":["swift"],"stats":{"cost_reduction":0.15},"col":3,"row":7,"group":"veil","any":[],"major":true,"lane":"Focus"},
	{"id":"channel","name":"Kindle","desc":"+7 spell power","requires":["origin"],"stats":{"spell_power":7},"col":4,"row":1,"group":"veil","any":[],"major":false,"lane":"Spellcraft"},
	{"id":"hastecast","name":"Quick Chant","desc":"+12% cast speed","requires":["channel"],"stats":{"cast_speed":0.12},"col":4,"row":2,"group":"veil","any":[],"major":false,"lane":"Spellcraft"},
	{"id":"ether","name":"Ethercraft","desc":"+12% cast speed","requires":["hastecast"],"stats":{"cast_speed":0.12},"col":4,"row":3,"group":"veil","any":[],"major":false,"lane":"Spellcraft"},
	{"id":"confluence","name":"Confluence","desc":"+18% spell damage","requires":[],"stats":{"spell_inc":0.18},"col":4,"row":4,"group":"veil","any":["ether","well"],"major":false,"lane":"Spellcraft"},
	{"id":"archivist","name":"Archivist","desc":"+1 skill rank","requires":["confluence"],"stats":{"skill_rank_bonus":1},"col":4,"row":5,"group":"veil","any":[],"major":false,"lane":"Spellcraft"},
	{"id":"spellweaver","name":"Spellweaver","desc":"+20% spell damage","requires":["archivist"],"stats":{"spell_inc":0.2},"col":4,"row":6,"group":"veil","any":[],"major":false,"lane":"Spellcraft"},
	{"id":"sacrifice","name":"Glass Covenant","desc":"+35% spell damage; -15% health","requires":["spellweaver"],"stats":{"spell_inc":0.35,"health_inc":-0.15},"col":4,"row":7,"group":"veil","any":[],"major":true,"lane":"Spellcraft"},
	{"id":"veilward","name":"Pale Ward","desc":"+12 ward","requires":["origin"],"stats":{"ward":12},"col":5,"row":1,"group":"veil","any":[],"major":false,"lane":"Ward"},
	{"id":"shelter","name":"Shelter","desc":"+10% fire/frost resistance","requires":["veilward"],"stats":{"fire_res":0.1,"frost_res":0.1},"col":5,"row":2,"group":"veil","any":[],"major":false,"lane":"Ward"},
	{"id":"warddeep","name":"Deep Aegis","desc":"+25 ward, +10% ward","requires":["shelter"],"stats":{"ward":25,"ward_inc":0.1},"col":5,"row":3,"group":"veil","any":[],"major":false,"lane":"Ward"},
	{"id":"aegis","name":"Aegis","desc":"+15% storm/void resistance","requires":["warddeep"],"stats":{"storm_res":0.15,"void_res":0.15},"col":5,"row":4,"group":"veil","any":[],"major":false,"lane":"Ward"},
	{"id":"crossward","name":"Void Mantle","desc":"+35 ward, +15% void damage","requires":["aegis"],"stats":{"ward":35,"void_inc":0.15},"col":5,"row":5,"group":"veil","any":[],"major":true,"lane":"Ward"},
	{"id":"stride","name":"Fleet","desc":"+0.7 speed","requires":["origin"],"stats":{"move_speed":0.7},"col":6,"row":1,"group":"trail","any":[],"major":false,"lane":"Agility"},
	{"id":"footing","name":"Sure Foot","desc":"+12 evasion","requires":["stride"],"stats":{"evasion":12},"col":6,"row":2,"group":"trail","any":[],"major":false,"lane":"Agility"},
	{"id":"wraith","name":"Wraith Step","desc":"+15 evasion, +0.3 speed","requires":["footing"],"stats":{"evasion":15,"move_speed":0.3},"col":6,"row":3,"group":"trail","any":[],"major":false,"lane":"Agility"},
	{"id":"pathfinder","name":"Pathfinder","desc":"+0.5 move speed","requires":["wraith"],"stats":{"move_speed":0.5},"col":6,"row":4,"group":"trail","any":[],"major":false,"lane":"Agility"},
	{"id":"fleetshadow","name":"Fleet Shadow","desc":"+24 evasion","requires":["pathfinder"],"stats":{"evasion":24},"col":6,"row":5,"group":"trail","any":[],"major":true,"lane":"Agility"},
	{"id":"precision","name":"True Sight","desc":"+7% crit chance","requires":["origin"],"stats":{"crit_chance":0.07},"col":7,"row":1,"group":"trail","any":[],"major":false,"lane":"Precision"},
	{"id":"hunter","name":"Relentless","desc":"+6 power, +8% crit","requires":["precision"],"stats":{"power":6,"crit_chance":0.08},"col":7,"row":2,"group":"trail","any":[],"major":false,"lane":"Precision"},
	{"id":"lethal","name":"Lethal Aim","desc":"+25% crit multiplier","requires":["hunter"],"stats":{"crit_multiplier":0.25},"col":7,"row":3,"group":"trail","any":[],"major":false,"lane":"Precision"},
	{"id":"masterbow","name":"Hawkeye","desc":"+10% crit, +12 accuracy","requires":["lethal"],"stats":{"crit_chance":0.1,"accuracy":12},"col":7,"row":4,"group":"trail","any":[],"major":false,"lane":"Precision"},
	{"id":"sunder","name":"Sunder","desc":"+25% crit multiplier","requires":["masterbow"],"stats":{"crit_multiplier":0.25},"col":7,"row":5,"group":"trail","any":[],"major":true,"lane":"Precision"},
	{"id":"mark","name":"Marksman","desc":"+18 accuracy","requires":["origin"],"stats":{"accuracy":18},"col":8,"row":1,"group":"trail","any":[],"major":false,"lane":"Projectiles"},
	{"id":"quiver","name":"Quivercraft","desc":"+11% attack speed","requires":["mark"],"stats":{"attack_speed":0.11},"col":8,"row":2,"group":"trail","any":[],"major":false,"lane":"Projectiles"},
	{"id":"needlepoint","name":"Needlepoint","desc":"+1 pierce","requires":["quiver"],"stats":{"pierce_count":1},"col":8,"row":3,"group":"trail","any":[],"major":false,"lane":"Projectiles"},
	{"id":"volley","name":"Volley","desc":"+1 projectile","requires":["needlepoint"],"stats":{"projectile_count":1},"col":8,"row":4,"group":"trail","any":[],"major":false,"lane":"Projectiles"},
	{"id":"arcnet","name":"Arc Net","desc":"+1 chain","requires":["volley"],"stats":{"chain_count":1},"col":8,"row":5,"group":"trail","any":[],"major":false,"lane":"Projectiles"},
	{"id":"splinter","name":"Splinter Rain","desc":"+2 projectiles; -20% damage","requires":["arcnet"],"stats":{"projectile_count":2,"damage_inc":-0.2},"col":8,"row":6,"group":"trail","any":[],"major":true,"lane":"Projectiles"},
	{"id":"firestudy","name":"Ember Lore","desc":"+12% fire damage","stats":{"fire_inc":0.12},"col":9,"row":1,"group":"elements","lane":"Fire","requires":["origin"],"any":[],"major":false},
	{"id":"embersmith","name":"Ember Smith","desc":"25% physical to fire","requires":["firestudy"],"stats":{"physical_to_fire":0.25},"col":9,"row":2,"group":"elements","any":[],"major":false,"lane":"Fire"},
	{"id":"crossiron","name":"Crucible","desc":"+18% area, +8% fire damage","requires":["embersmith"],"stats":{"area_inc":0.18,"fire_inc":0.08},"col":9,"row":3,"group":"elements","any":[],"major":false,"lane":"Fire"},
	{"id":"crossfire","name":"March of Ash","desc":"+15% area, +0.5 speed","requires":["crossiron"],"stats":{"area_inc":0.15,"move_speed":0.5},"col":9,"row":4,"group":"elements","any":[],"major":false,"lane":"Fire"},
	{"id":"scorch","name":"Ash Covenant","desc":"+25% fire damage; -10% frost res","stats":{"fire_inc":0.25,"frost_res":-0.1},"col":9,"row":5,"group":"elements","lane":"Fire","requires":["crossfire"],"any":[],"major":true},
	{"id":"froststudy","name":"Rime Lore","desc":"+12% frost damage","stats":{"frost_inc":0.12},"col":10,"row":1,"group":"elements","lane":"Frost","requires":["origin"],"any":[],"major":false},
	{"id":"winterguard","name":"Winter Guard","desc":"+12% frost resistance","requires":["froststudy"],"stats":{"frost_res":0.12},"col":10,"row":2,"group":"elements","any":[],"major":false,"lane":"Frost"},
	{"id":"crosschill","name":"Winterthorn","desc":"+15% frost damage, +12% ailment chance","requires":["winterguard"],"stats":{"frost_inc":0.15,"ailment_chance":0.12},"col":10,"row":3,"group":"elements","any":[],"major":false,"lane":"Frost"},
	{"id":"deepwinter","name":"Deep Winter","desc":"+22% frost damage","requires":["crosschill"],"stats":{"frost_inc":0.22},"col":10,"row":4,"group":"elements","any":[],"major":false,"lane":"Frost"},
	{"id":"iceheart","name":"Winter Covenant","desc":"+18% frost damage, +15 ward","stats":{"frost_inc":0.18,"ward":15},"col":10,"row":5,"group":"elements","lane":"Frost","requires":["deepwinter"],"any":[],"major":true},
	{"id":"stormstudy","name":"Storm Lore","desc":"+12% storm damage","stats":{"storm_inc":0.12},"col":11,"row":1,"group":"elements","lane":"Storm","requires":["origin"],"any":[],"major":false},
	{"id":"crossveil","name":"Tempest Heart","desc":"+15% ailment damage, +12% storm damage","requires":["stormstudy"],"stats":{"ailment_inc":0.15,"storm_inc":0.12},"col":11,"row":2,"group":"elements","any":[],"major":false,"lane":"Storm"},
	{"id":"flashover","name":"Flashover","desc":"+18% storm damage","requires":["crossveil"],"stats":{"storm_inc":0.18},"col":11,"row":3,"group":"elements","any":[],"major":false,"lane":"Storm"},
	{"id":"circuit","name":"Storm Circuit","desc":"+10% storm damage, +10% ailment chance","stats":{"storm_inc":0.1,"ailment_chance":0.1},"col":11,"row":4,"group":"elements","lane":"Storm","requires":["flashover"],"any":[],"major":false},
	{"id":"lightningrod","name":"Lightning Rod","desc":"+1 chain","requires":["circuit"],"stats":{"chain_count":1},"col":11,"row":5,"group":"elements","any":[],"major":true,"lane":"Storm"},
	{"id":"swiftmote","name":"Swift Motes","desc":"+20% projectile speed","requires":["origin"],"stats":{"projectile_speed_inc":0.2},"col":12,"row":1,"group":"weave","any":[],"major":false,"lane":"Velocity"},
	{"id":"windborne","name":"Windborne","desc":"+20% speed, +10% projectile damage","requires":["swiftmote"],"stats":{"projectile_speed_inc":0.2,"projectile_inc":0.1},"col":12,"row":2,"group":"weave","any":[],"major":false,"lane":"Velocity"},
	{"id":"conductor","name":"Conductor","desc":"+1 pierce, +15% projectile speed","requires":["windborne"],"stats":{"pierce_count":1,"projectile_speed_inc":0.15},"col":12,"row":3,"group":"weave","any":[],"major":false,"lane":"Velocity"},
	{"id":"gale","name":"Gale Engine","desc":"+35% speed, +15% cast speed","requires":["conductor"],"stats":{"projectile_speed_inc":0.35,"cast_speed":0.15},"col":12,"row":4,"group":"weave","any":[],"major":true,"lane":"Velocity"},
	{"id":"afterimage","name":"Afterimage","desc":"+20% skill duration","requires":["origin"],"stats":{"duration_inc":0.2},"col":13,"row":1,"group":"weave","any":[],"major":false,"lane":"Persistence"},
	{"id":"resonance","name":"Resonance","desc":"+20% duration, +1 focus/sec","requires":["afterimage"],"stats":{"duration_inc":0.2,"focus_regen":1.0},"col":13,"row":2,"group":"weave","any":[],"major":false,"lane":"Persistence"},
	{"id":"accretion","name":"Accretion","desc":"+1 projectile","requires":["resonance"],"stats":{"projectile_count":1},"col":13,"row":3,"group":"weave","any":[],"major":false,"lane":"Persistence"},
	{"id":"everlight","name":"Everlight","desc":"+40% duration, +1 projectile","requires":["accretion"],"stats":{"duration_inc":0.4,"projectile_count":1},"col":13,"row":4,"group":"weave","any":[],"major":true,"lane":"Persistence"},
	{"id":"ion","name":"Ion Study","desc":"+12% storm, +4 spell power","requires":["origin"],"stats":{"storm_inc":0.12,"spell_power":4},"col":14,"row":1,"group":"weave","any":[],"major":false,"lane":"Voltage"},
	{"id":"charged","name":"Charged","desc":"+12% spell critical chance","requires":["ion"],"stats":{"spell_crit_chance":0.12},"col":14,"row":2,"group":"weave","any":[],"major":false,"lane":"Voltage"},
	{"id":"surge","name":"Surge","desc":"+18% projectile damage, +10% cast speed","requires":["charged"],"stats":{"projectile_inc":0.18,"cast_speed":0.1},"col":14,"row":3,"group":"weave","any":[],"major":false,"lane":"Voltage"},
	{"id":"overcurrent","name":"Overcurrent","desc":"+20% storm damage, +1 chain","requires":["surge"],"stats":{"storm_inc":0.2,"chain_count":1},"col":14,"row":4,"group":"weave","any":[],"major":false,"lane":"Voltage"},
	{"id":"thunderheart","name":"Thunderheart","desc":"+25% critical multiplier, +8% penetration","requires":["overcurrent"],"stats":{"crit_multiplier":0.25,"penetration":0.08},"col":14,"row":5,"group":"weave","any":[],"major":true,"lane":"Voltage"},
	{"id":"nullcraft","name":"Null Lore","desc":"+12% void damage","requires":["origin"],"stats":{"void_inc":0.12},"col":15,"row":1,"group":"occult","any":[],"major":false,"lane":"Void"},
	{"id":"deepnull","name":"Deep Null","desc":"+15% void damage, +4 spell power","requires":["nullcraft"],"stats":{"void_inc":0.15,"spell_power":4},"col":15,"row":2,"group":"occult","any":[],"major":false,"lane":"Void"},
	{"id":"veilrend","name":"Veil Rend","desc":"+5% penetration","requires":["deepnull"],"stats":{"penetration":0.05},"col":15,"row":3,"group":"occult","any":[],"major":false,"lane":"Void"},
	{"id":"nightwell","name":"Night Well","desc":"+15 ward, +15% void damage","requires":[],"stats":{"ward":15,"void_inc":0.15},"col":15,"row":4,"group":"occult","any":["veilrend","sickness"],"major":false,"lane":"Void"},
	{"id":"eclipseking","name":"Eclipse Sovereign","desc":"+22% void damage, +6% spell crit","requires":["nightwell"],"stats":{"void_inc":0.22,"spell_crit_chance":0.06},"col":15,"row":5,"group":"occult","any":[],"major":false,"lane":"Void"},
	{"id":"duskheart","name":"Dusk Heart","desc":"+18% void and frost, -6% health","requires":["eclipseking"],"stats":{"void_inc":0.18,"frost_inc":0.18,"health_inc":-0.06},"col":15,"row":6,"group":"occult","any":[],"major":false,"lane":"Void"},
	{"id":"duskcrown","name":"Dusk Crown","desc":"+9% penetration, +18% ward","requires":["duskheart"],"stats":{"penetration":0.09,"ward_inc":0.18},"col":15,"row":7,"group":"occult","any":[],"major":true,"lane":"Void"},
	{"id":"venomlore","name":"Cruel Symptoms","desc":"+12% ailment chance","requires":["origin"],"stats":{"ailment_chance":0.12},"col":16,"row":1,"group":"occult","any":[],"major":false,"lane":"Affliction"},
	{"id":"festergraft","name":"Fester","desc":"+18% ailment damage","requires":["venomlore"],"stats":{"ailment_inc":0.18},"col":16,"row":2,"group":"occult","any":[],"major":false,"lane":"Affliction"},
	{"id":"sickness","name":"Sickness","desc":"+15% ailment damage, +7% chance","requires":["festergraft"],"stats":{"ailment_inc":0.15,"ailment_chance":0.07},"col":16,"row":3,"group":"occult","any":[],"major":false,"lane":"Affliction"},
	{"id":"slowrot","name":"Slow Rot","desc":"+22% ailment damage","requires":["sickness"],"stats":{"ailment_inc":0.22},"col":16,"row":4,"group":"occult","any":[],"major":false,"lane":"Affliction"},
	{"id":"plaguebearer","name":"Plague Bearer","desc":"+12% ailment chance, +8% increased damage","requires":[],"stats":{"ailment_chance":0.12,"damage_inc":0.08},"col":16,"row":5,"group":"occult","any":["slowrot","widefield"],"major":false,"lane":"Affliction"},
	{"id":"remnant","name":"Remnant","desc":"+24% ailment damage, +1 life/sec","requires":["plaguebearer"],"stats":{"ailment_inc":0.24,"life_regen":1},"col":16,"row":6,"group":"occult","any":[],"major":false,"lane":"Affliction"},
	{"id":"mortality","name":"Mortality","desc":"+35% ailment damage, -8% cast speed","requires":["remnant"],"stats":{"ailment_inc":0.35,"cast_speed":-0.08},"col":16,"row":7,"group":"occult","any":[],"major":true,"lane":"Affliction"},
	{"id":"wideward","name":"Wide Circle","desc":"+14% area","requires":["origin"],"stats":{"area_inc":0.14},"col":17,"row":1,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"radiantreach","name":"Radiant Reach","desc":"+15% area, +4 spell power","requires":["wideward"],"stats":{"area_inc":0.15,"spell_power":4},"col":17,"row":2,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"horizon","name":"Horizon","desc":"+18% area","requires":["radiantreach"],"stats":{"area_inc":0.18},"col":17,"row":3,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"widefield","name":"Wide Field","desc":"+15% area, +14% duration","requires":["horizon"],"stats":{"area_inc":0.15,"duration_inc":0.14},"col":17,"row":4,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"sweeping","name":"Sweeping Rite","desc":"+15% area, +8% spell damage","requires":["widefield"],"stats":{"area_inc":0.15,"spell_inc":0.08},"col":17,"row":5,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"consecrate","name":"Consecrate","desc":"+25% duration, +12% area","requires":["sweeping"],"stats":{"duration_inc":0.25,"area_inc":0.12},"col":17,"row":6,"group":"occult","any":[],"major":false,"lane":"Area"},
	{"id":"vastness","name":"Vastness","desc":"+25% area, +15% cost reduction","requires":["consecrate"],"stats":{"area_inc":0.25,"cost_reduction":0.15},"col":17,"row":7,"group":"occult","any":[],"major":true,"lane":"Area"},
	{"id":"reinforced","name":"Reinforced","desc":"+18 armor, +6% health","requires":["ironvow"],"stats":{"armor":18,"health_inc":0.06},"col":0,"row":8,"group":"iron","any":[],"major":true,"lane":"Guard"},
	{"id":"redvigil","name":"Red Vigil","desc":"+3 life/sec, +10% health","requires":[],"stats":{"life_regen":3,"health_inc":0.1},"col":1,"row":7,"group":"iron","any":["crossblood","bastion"],"major":true,"lane":"Vitality"},
	{"id":"ironedge","name":"Iron Edge","desc":"+8% crit, +16% physical damage","requires":["razorwind"],"stats":{"crit_chance":0.08,"physical_inc":0.16},"col":2,"row":7,"group":"iron","any":[],"major":true,"lane":"Strike"},
	{"id":"mindwell","name":"Mind Well","desc":"+25 focus, +2 focus/sec","requires":["wellmaster"],"stats":{"max_focus":25,"focus_regen":2},"col":3,"row":8,"group":"veil","any":[],"major":true,"lane":"Focus"},
	{"id":"sigilrite","name":"Sigil Rite","desc":"+15% spell damage, +8% spell crit","requires":["sacrifice"],"stats":{"spell_inc":0.15,"spell_crit_chance":0.08},"col":4,"row":8,"group":"veil","any":[],"major":true,"lane":"Spellcraft"},
	{"id":"wardseal","name":"Ward Seal","desc":"+15% ward, +12% void resist","requires":["crossward"],"stats":{"ward_inc":0.15,"void_res":0.12},"col":5,"row":6,"group":"veil","any":[],"major":true,"lane":"Ward"},
	{"id":"wardthread","name":"Ward Thread","desc":"+12% recovery, +20 ward","requires":[],"stats":{"recovery_inc":0.12,"ward":20},"col":5,"row":7,"group":"veil","any":["wardseal","spellweaver"],"major":true,"lane":"Ward"},
	{"id":"footwind","name":"Footwind","desc":"+0.6 move speed, +10 evasion","requires":["fleetshadow"],"stats":{"move_speed":0.6,"evasion":10},"col":6,"row":6,"group":"trail","any":[],"major":true,"lane":"Agility"},
	{"id":"aimsharp","name":"Aim Sharp","desc":"+10% spell crit, +12% crit multiplier","requires":["sunder"],"stats":{"spell_crit_chance":0.1,"crit_multiplier":0.12},"col":7,"row":6,"group":"trail","any":[],"major":true,"lane":"Precision"},
	{"id":"firesong","name":"Fire Song","desc":"+8% penetration, +12% fire damage","requires":["scorch"],"stats":{"penetration":0.08,"fire_inc":0.12},"col":9,"row":6,"group":"elements","any":[],"major":true,"lane":"Fire"},
	{"id":"permafrost","name":"Permafrost","desc":"+15% frost damage, +14% ailment damage","requires":["iceheart"],"stats":{"frost_inc":0.15,"ailment_inc":0.14},"col":10,"row":6,"group":"elements","any":[],"major":true,"lane":"Frost"},
	{"id":"skyforge","name":"Sky Forge","desc":"+18% storm damage, +6% cast speed","requires":["lightningrod"],"stats":{"storm_inc":0.18,"cast_speed":0.06},"col":11,"row":6,"group":"elements","any":[],"major":true,"lane":"Storm"},
	{"id":"windchannel","name":"Wind Channel","desc":"+22% projectile speed, +12% projectile damage","requires":["gale"],"stats":{"projectile_speed_inc":0.22,"projectile_inc":0.12},"col":12,"row":5,"group":"weave","any":[],"major":true,"lane":"Velocity"},
	{"id":"windcross","name":"Windcross","desc":"+15% projectile damage, +8% cast speed","requires":[],"stats":{"projectile_inc":0.15,"cast_speed":0.08},"col":12,"row":6,"group":"weave","any":["windchannel","everlight"],"major":true,"lane":"Velocity"},
	{"id":"lastingrite","name":"Lasting Rite","desc":"+24% duration, +15% area","requires":["everlight"],"stats":{"duration_inc":0.24,"area_inc":0.15},"col":13,"row":5,"group":"weave","any":[],"major":true,"lane":"Persistence"},
	{"id":"gather","name":"Gathering","desc":"+1 projectile, +10% duration","requires":["lastingrite"],"stats":{"projectile_count":1,"duration_inc":0.1},"col":13,"row":6,"group":"weave","any":[],"major":true,"lane":"Persistence"},
	{"id":"stormcrest","name":"Storm Crest","desc":"+18% crit multiplier, +15% storm damage","requires":["thunderheart"],"stats":{"crit_multiplier":0.18,"storm_inc":0.15},"col":14,"row":6,"group":"weave","any":[],"major":true,"lane":"Voltage"},
]
static func find(id:String)->Dictionary:
	for node in NODES:
		if node.id==id: return node
	return {}

static func can_allocate(id:String,owned:Array,points:int)->bool:
	if points<=0 or id in owned: return false
	var node:=find(id)
	if node.is_empty(): return false
	for prerequisite in node.requires:
		if prerequisite not in owned: return false
	if not node.any.is_empty():
		for prerequisite in node.any:
			if prerequisite in owned: return true
		return false
	return true

static func validate(owned:Array)->Array:
	var result:Array=[]
	var changed:=true
	while changed:
		changed=false
		for node in NODES:
			if node.id in owned and can_allocate(node.id,result,1):
				result.append(node.id)
				changed=true
	return result

static func can_refund(id:String,owned:Array)->bool:
	if id not in owned: return false
	var remaining:=owned.duplicate()
	remaining.erase(id)
	return validate(remaining).size()==remaining.size()
