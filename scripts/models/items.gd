extends RefCounted
const KILN=preload("res://scripts/models/kiln.gd")
const STATS = preload("res://scripts/models/stats.gd")
const SLOTS := ["weapon","offhand","head","armor","hands","feet","charm","ring"]
const BASES := [
	{"id":"iron_edge","name":"Iron Edge","slot":"weapon","stats":{"power":12,"attack_speed":0.04},"implicit":{}},
	{"id":"ash_sabre","name":"Ash Sabre","slot":"weapon","stats":{"power":10,"crit_chance":0.045},"implicit":{}},
	{"id":"rift_staff","name":"Rift Staff","slot":"weapon","stats":{"power":8,"spell_power":6},"implicit":{}},
	{"id":"bulwark","name":"Bulwark Coat","slot":"armor","stats":{"armor":9,"max_health":12},"implicit":{}},
	{"id":"veilcoat","name":"Veilcoat","slot":"armor","stats":{"armor":4,"max_focus":15},"implicit":{}},
	{"id":"amber_seal","name":"Amber Seal","slot":"charm","stats":{"max_focus":9,"power":2},"implicit":{}},
	{"id":"bone_talisman","name":"Carved Talisman","slot":"charm","stats":{"max_health":9,"crit_chance":0.025},"implicit":{}},
	{"id":"frost_crown","name":"Rime Crown","slot":"head","stats":{"ward":9},"implicit":{"frost_res":0.08}},
	{"id":"forged_helm","name":"Forged Helm","slot":"head","stats":{"armor":7},"implicit":{"max_health":6}},
	{"id":"silk_grips","name":"Veil Grips","slot":"hands","stats":{"cast_speed":0.08},"implicit":{"spell_power":2}},
	{"id":"iron_gauntlets","name":"Iron Gauntlets","slot":"hands","stats":{"armor":5},"implicit":{"attack_speed":0.06}},
	{"id":"trail_boots","name":"Trail Boots","slot":"feet","stats":{"evasion":9},"implicit":{"move_speed":0.35}},
	{"id":"stone_treads","name":"Stone Treads","slot":"feet","stats":{"armor":6},"implicit":{"fire_res":0.06}},
	{"id":"spark_band","name":"Spark Band","slot":"ring","stats":{"storm_flat":2},"implicit":{"storm_res":0.08}},
	{"id":"blood_band","name":"Blood Band","slot":"ring","stats":{"power":3},"implicit":{"life_regen":0.5}},
	{"id":"bastion","name":"Bastion Guard","slot":"offhand","stats":{"armor":9},"implicit":{"block":0.08}},
	{"id":"mirror","name":"Hollow Mirror","slot":"offhand","stats":{"ward":12},"implicit":{"spell_power":3}},
	{"id":"void_blade","name":"Void Blade","slot":"weapon","stats":{"power":9,"void_flat":5},"implicit":{"penetration":0.04}},
	{"id":"rime_rod","name":"Rime Rod","slot":"weapon","stats":{"power":7,"spell_power":7},"implicit":{"frost_flat":3}},
	{"id":"reliquary_bow","name":"Ashwood Longbow","slot":"weapon","stats":{"power":9,"attack_speed":0.06},"implicit":{"projectile_count":1,"pierce_count":1}},
	{"id":"crown_of_coals","name":"Crown of Coals","slot":"head","stats":{"armor":5,"max_health":8},"implicit":{"physical_to_fire":0.35,"fire_inc":0.15}},
	{"id":"mantle_of_echoes","name":"Mantle of Echoes","slot":"armor","stats":{"ward":14,"max_focus":10},"implicit":{"chain_count":1,"recovery_inc":0.10}},
	{"id":"sages_lantern","name":"Sage's Lantern","slot":"offhand","stats":{"ward":7,"spell_power":3},"implicit":{"skill_rank_bonus":1,"area_inc":0.25}},
	{"id":"bellchain","name":"Brazen Bellchain","slot":"charm","stats":{"max_focus":12,"life_regen":0.8},"implicit":{"area_inc":0.18,"cost_reduction":0.08},"league_only":true},
	{"id":"oathband","name":"Votive Band","slot":"ring","stats":{"ward":9,"power":3},"implicit":{"leech":0.035,"void_res":0.10},"league_only":true},
	{"id":"bellcrown","name":"Uncrowned Diadem","slot":"head","stats":{"ward":14,"armor":8},"implicit":{"skill_rank_bonus":1,"recovery_inc":0.12},"league_only":true},
	{"id":"huntspur","name":"Quarry Treads","slot":"feet","stats":{"evasion":14,"move_speed":0.38},"implicit":{"accuracy":16,"crit_chance":0.04},"league_only":true},
	{"id":"rimeband","name":"Rimeblood Band","slot":"ring","stats":{"frost_flat":4,"max_focus":8},"implicit":{"frost_res":0.12,"ailment_inc":0.15},"league_only":true},
	{"id":"hartmantle","name":"Hartbound Mantle","slot":"armor","stats":{"armor":11,"ward":16,"evasion":12},"implicit":{"move_speed":0.45,"frost_inc":0.22,"ward_inc":0.12},"league_only":true},
	{"id":"storm_wand","name":"Galvanic Wand","slot":"weapon","stats":{"spell_power":9,"power":3},"implicit":{"projectile_speed_inc":0.16}},
	{"id":"scribe_folio","name":"Saltbound Grimoire","slot":"offhand","stats":{"ward":8,"spell_power":5},"implicit":{"duration_inc":0.2}},
	{"id":"copper_sceptre","name":"Copper Sceptre","slot":"weapon","stats":{"spell_power":8,"power":5},"implicit":{"spell_crit_chance":0.035,"storm_flat":3}},
	{"id":"u_glassweather","name":"Glassweather","slot":"weapon","stats":{"spell_power":15,"power":4},"implicit":{"projectile_speed_inc":0.65,"duration_inc":0.35,"cast_speed":0.15},"unique_only":true,"source":"global","min_level":6,"chance":0.0015},
	{"id":"u_wayfarer","name":"Wayfarer's Oath","slot":"feet","stats":{"evasion":24,"armor":9},"implicit":{"move_speed":1.05,"focus_regen":2.0,"life_regen":1.2},"unique_only":true,"source":"global","min_level":3,"chance":0.003},
	{"id":"u_stars","name":"Lantern of Drowned Stars","slot":"offhand","stats":{"ward":22,"spell_power":12},"implicit":{"projectile_count":2,"pierce_count":1,"spell_inc":0.35,"cast_speed":0.12},"unique_only":true,"source":"global","min_level":13,"chance":0.0005},
	{"id":"u_toll","name":"The Silent Toll","slot":"head","stats":{"ward":24,"armor":18,"max_focus":20},"implicit":{"skill_rank_bonus":2,"recovery_inc":0.18,"cost_reduction":0.15},"unique_only":true,"source":"bellkeeper","min_level":8,"chance":0.12},
	{"id":"u_winter","name":"Winter's Testament","slot":"armor","stats":{"ward":48,"armor":29,"max_health":20},"implicit":{"frost_inc":0.38,"frost_res":0.3,"ward_inc":0.2},"unique_only":true,"source":"hart","min_level":12,"chance":0.13},
	{"id":"u_codex","name":"The Unspun Codex","slot":"offhand","stats":{"spell_power":17,"ward":25},"implicit":{"duration_inc":0.65,"spell_crit_chance":0.1,"projectile_inc":0.3,"penetration":0.1},"unique_only":true,"source":"threadless","min_level":14,"chance":0.1},

	{"id":"u_sable_crown","name":"Crown of the Procession","slot":"head","stats":{"ward":32,"max_focus":16},"implicit":{"void_inc":0.42,"duration_inc":0.35,"health_inc":-0.1},"unique_only":true,"source":"sable","min_level":14,"chance":0.14},
	{"id":"u_ashen_heart","name":"Heart of the Cauterized Sun","slot":"charm","stats":{"spell_power":15,"max_focus":12},"implicit":{"fire_inc":0.42,"storm_inc":0.22,"penetration":0.08,"void_res":-0.12},"unique_only":true,"source":"sable","min_level":16,"chance":0.1},
	{"id":"u_mourning_chain","name":"Mourning Chain","slot":"offhand","stats":{"ward":25,"spell_power":10},"implicit":{"chain_count":2,"cast_speed":0.19,"projectile_speed_inc":-0.15},"unique_only":true,"source":"sable","min_level":12,"chance":0.16},
	{"id":"u_bonebrace","name":"Bonebrace","slot":"hands","stats":{"armor":12,"max_health":11},"implicit":{"physical_inc":0.28,"leech":0.035,"cast_speed":-0.1},"unique_only":true,"source":"global","min_level":5,"chance":0.0015},
	{"id":"u_snowblind","name":"Snowblind","slot":"weapon","stats":{"spell_power":19,"power":3},"implicit":{"frost_inc":0.27,"area_inc":0.25,"ailment_inc":0.18,"fire_inc":-0.15},"unique_only":true,"source":"global","min_level":8,"chance":0.0011},
	{"id":"u_votive","name":"Votive Reliquary","slot":"offhand","stats":{"ward":37,"max_focus":16},"implicit":{"ward_inc":0.25,"focus_regen":2.4,"block":0.06},"unique_only":true,"source":"global","min_level":7,"chance":0.0014},
	{"id":"u_ironpilgrim","name":"Iron Pilgrim","slot":"armor","stats":{"armor":42,"max_health":40},"implicit":{"health_inc":0.12,"fire_res":0.18,"move_speed":-0.4},"unique_only":true,"source":"global","min_level":10,"chance":0.001},
	{"id":"u_undertow","name":"Undertow","slot":"ring","stats":{"spell_power":7,"ward":12},"implicit":{"void_inc":0.27,"spell_crit_chance":0.055,"frost_res":0.1},"unique_only":true,"source":"global","min_level":9,"chance":0.0012},
	{"id":"u_candlewax","name":"Candlewax Treads","slot":"feet","stats":{"evasion":20,"ward":12},"implicit":{"move_speed":0.7,"recovery_inc":0.12,"frost_res":-0.08},"unique_only":true,"source":"global","min_level":4,"chance":0.002},
	{"id":"u_glint","name":"Last Glint","slot":"ring","stats":{"max_focus":17,"spell_power":5},"implicit":{"projectile_count":1,"projectile_speed_inc":0.22,"projectile_inc":0.17,"health_inc":-0.05},"unique_only":true,"source":"global","min_level":15,"chance":0.00065},
]
const AFFIXES := [
	{"id":"force","name":"Keen","stat":"power","min":2,"max":5,"side":"prefix","group":"power","level":1,"weight":100,"slots":["*"]},
	{"id":"life","name":"Vital","stat":"max_health","min":5,"max":12,"side":"prefix","group":"life","level":1,"weight":110,"slots":["*"]},
	{"id":"focus","name":"Lucid","stat":"max_focus","min":5,"max":11,"side":"prefix","group":"focus","level":1,"weight":90,"slots":["*"]},
	{"id":"ward","name":"Steadfast","stat":"armor","min":3,"max":7,"side":"prefix","group":"armor","level":1,"weight":100,"slots":["*"]},
	{"id":"precision","name":"Accurate","stat":"crit_chance","min":0.018,"max":0.05,"side":"suffix","group":"crit","level":1,"weight":90,"slots":["*"]},
	{"id":"haste","name":"Swift","stat":"attack_speed","min":0.05,"max":0.11,"side":"suffix","group":"attack_speed","level":1,"weight":90,"slots":["*"]},
	{"id":"spell","name":"Arcane","stat":"spell_power","min":3,"max":7,"side":"prefix","group":"spell_power","level":1,"weight":90,"slots":["*"]},
	{"id":"stride","name":"Wandering","stat":"move_speed","min":0.15,"max":0.48,"side":"suffix","group":"move_speed","level":1,"weight":70,"slots":["*"]},
	{"id":"forged","name":"Severe","stat":"physical_flat","min":2,"max":6,"side":"prefix","group":"flat_physical","level":1,"weight":100,"slots":["weapon","offhand","hands","ring"]},
	{"id":"flame","name":"Searing","stat":"fire_flat","min":2,"max":6,"side":"prefix","group":"flat_fire","level":1,"weight":95,"slots":["weapon","charm","ring","hands"]},
	{"id":"winter","name":"Glacial","stat":"frost_flat","min":2,"max":6,"side":"prefix","group":"flat_frost","level":1,"weight":95,"slots":["weapon","charm","ring","hands"]},
	{"id":"thunder","name":"Crackling","stat":"storm_flat","min":2,"max":6,"side":"prefix","group":"flat_storm","level":1,"weight":95,"slots":["weapon","charm","ring","hands"]},
	{"id":"abyss","name":"Abyssal","stat":"void_flat","min":2,"max":5,"side":"prefix","group":"flat_void","level":3,"weight":70,"slots":["weapon","charm","ring","offhand"]},
	{"id":"shell","name":"Veiled","stat":"ward","min":7,"max":15,"side":"prefix","group":"ward","level":1,"weight":100,"slots":["armor","head","offhand","hands","feet"]},
	{"id":"vigor","name":"Vigorous","stat":"health_inc","min":0.05,"max":0.12,"side":"prefix","group":"health_inc","level":4,"weight":75,"slots":["armor","head","ring","charm"]},
	{"id":"devastate","name":"Ravaging","stat":"damage_inc","min":0.09,"max":0.2,"side":"prefix","group":"damage_inc","level":3,"weight":75,"slots":["weapon","charm","ring"]},
	{"id":"brutal","name":"Brutal","stat":"attack_inc","min":0.1,"max":0.23,"side":"prefix","group":"special_damage","level":1,"weight":85,"slots":["weapon","hands","ring","offhand"]},
	{"id":"sorcery","name":"Runic","stat":"spell_inc","min":0.1,"max":0.23,"side":"prefix","group":"special_damage","level":1,"weight":85,"slots":["weapon","hands","charm","offhand"]},
	{"id":"inferno","name":"Infernal","stat":"fire_inc","min":0.1,"max":0.22,"side":"prefix","group":"element_inc","level":2,"weight":80,"slots":["weapon","charm","ring"]},
	{"id":"rime","name":"Rimed","stat":"frost_inc","min":0.1,"max":0.22,"side":"prefix","group":"element_inc","level":2,"weight":80,"slots":["weapon","charm","ring"]},
	{"id":"tempest","name":"Tempestuous","stat":"storm_inc","min":0.1,"max":0.22,"side":"prefix","group":"element_inc","level":2,"weight":80,"slots":["weapon","charm","ring"]},
	{"id":"null","name":"Nullbound","stat":"void_inc","min":0.1,"max":0.22,"side":"prefix","group":"element_inc","level":3,"weight":65,"slots":["weapon","charm","ring"]},
	{"id":"pierce","name":"Piercing","stat":"penetration","min":0.025,"max":0.08,"side":"suffix","group":"penetration","level":4,"weight":65,"slots":["weapon","ring","charm"]},
	{"id":"casting","name":"Quickened","stat":"cast_speed","min":0.06,"max":0.13,"side":"suffix","group":"cast_speed","level":1,"weight":90,"slots":["*"]},
	{"id":"flameguard","name":"Emberproof","stat":"fire_res","min":0.08,"max":0.18,"side":"suffix","group":"fire_res","level":1,"weight":100,"slots":["*"]},
	{"id":"iceguard","name":"Winterproof","stat":"frost_res","min":0.08,"max":0.18,"side":"suffix","group":"frost_res","level":1,"weight":100,"slots":["*"]},
	{"id":"stormguard","name":"Grounded","stat":"storm_res","min":0.08,"max":0.18,"side":"suffix","group":"storm_res","level":1,"weight":100,"slots":["*"]},
	{"id":"voidguard","name":"Unyielding","stat":"void_res","min":0.07,"max":0.15,"side":"suffix","group":"void_res","level":2,"weight":85,"slots":["*"]},
	{"id":"sight","name":"True","stat":"accuracy","min":12,"max":27,"side":"suffix","group":"accuracy","level":1,"weight":90,"slots":["weapon","hands","head","ring"]},
	{"id":"shadow","name":"Elusive","stat":"evasion","min":8,"max":19,"side":"suffix","group":"evasion","level":1,"weight":90,"slots":["armor","feet","head","hands","charm"]},
	{"id":"parry","name":"Deflecting","stat":"block","min":0.035,"max":0.08,"side":"suffix","group":"block","level":2,"weight":70,"slots":["offhand","armor","weapon"]},
	{"id":"siphon","name":"Leeching","stat":"leech","min":0.025,"max":0.065,"side":"suffix","group":"leech","level":3,"weight":70,"slots":["weapon","ring","charm","hands"]},
	{"id":"mending","name":"Renewing","stat":"life_regen","min":0.6,"max":1.5,"side":"suffix","group":"regen","level":1,"weight":85,"slots":["armor","ring","head","charm"]},
	{"id":"insight","name":"Meditative","stat":"focus_regen","min":0.7,"max":1.7,"side":"suffix","group":"focus_regen","level":1,"weight":85,"slots":["head","charm","ring","offhand"]},
	{"id":"ruin","name":"Ruinous","stat":"crit_multiplier","min":0.12,"max":0.33,"side":"suffix","group":"crit_multi","level":3,"weight":70,"slots":["weapon","ring","charm"]},
	{"id":"affliction","name":"Afflicting","stat":"ailment_chance","min":0.07,"max":0.18,"side":"suffix","group":"ailment_chance","level":2,"weight":80,"slots":["weapon","hands","charm","ring"]},
	{"id":"festering","name":"Festering","stat":"ailment_inc","min":0.1,"max":0.26,"side":"prefix","group":"ailment_inc","level":3,"weight":70,"slots":["weapon","charm","ring"]},
	{"id":"aegis","name":"Aegis","stat":"ward_inc","min":0.1,"max":0.24,"side":"prefix","group":"ward_inc","level":4,"weight":65,"slots":["armor","offhand","head"]},
	{"id":"expansive","name":"Expansive","stat":"area_inc","min":0.10,"max":0.22,"side":"prefix","group":"area","level":3,"weight":75,"slots":["weapon","charm","ring","offhand"]},
	{"id":"through","name":"Boring","stat":"pierce_count","min":1.0,"max":1.0,"side":"suffix","group":"pierce","level":4,"weight":35,"slots":["weapon","hands","ring"]},
	{"id":"ricochet","name":"Rebounding","stat":"chain_count","min":1.0,"max":1.0,"side":"suffix","group":"chain","level":6,"weight":26,"slots":["weapon","charm","offhand"]},
	{"id":"cheap","name":"Frugal","stat":"cost_reduction","min":0.05,"max":0.12,"side":"suffix","group":"cost","level":3,"weight":75,"slots":["head","charm","ring","offhand"]},
	{"id":"recover","name":"Restless","stat":"recovery_inc","min":0.04,"max":0.1,"side":"suffix","group":"recovery","level":4,"weight":65,"slots":["feet","weapon","ring"]},
	{"id":"rank","name":"Studied","stat":"skill_rank_bonus","min":1.0,"max":1.0,"side":"prefix","group":"skill_rank","level":7,"weight":22,"slots":["weapon","offhand","head"]},
	# Endgame-only T1 modifiers. A chart's guardian level is valuable even
	# after the standard five grades are unlocked. Existing affixes keep their ranges.
	{"id":"rending","name":"Rending","stat":"physical_inc","min":0.16,"max":0.30,"side":"prefix","group":"physical_inc","level":16,"weight":18,"slots":["weapon","hands","ring"],"min_grade":5},
	{"id":"salvo","name":"Forked","stat":"projectile_count","min":1.0,"max":1.0,"side":"suffix","group":"projectile","level":17,"weight":12,"slots":["weapon","offhand"],"min_grade":5},
	{"id":"illuminated","name":"Illuminated","stat":"skill_rank_bonus","min":2.0,"max":2.0,"side":"prefix","group":"skill_rank","level":18,"weight":10,"slots":["weapon","offhand","head"],"min_grade":5},
	{"id":"velocity","name":"Windborne","stat":"projectile_speed_inc","min":0.12,"max":0.25,"side":"suffix","group":"projectile_speed","level":2,"weight":70,"slots":["weapon","offhand","hands","ring"]},
	{"id":"lasting","name":"Enduring","stat":"duration_inc","min":0.12,"max":0.25,"side":"suffix","group":"duration","level":3,"weight":65,"slots":["weapon","offhand","head","charm"]},
	{"id":"ballistic","name":"Ballistic","stat":"projectile_inc","min":0.12,"max":0.25,"side":"prefix","group":"projectile_damage","level":4,"weight":70,"slots":["weapon","offhand","hands","ring"]},
	{"id":"spellcrit","name":"Fulgent","stat":"spell_crit_chance","min":0.025,"max":0.065,"side":"suffix","group":"spell_crit","level":5,"weight":65,"slots":["weapon","offhand","head","charm"]},

]
const LABELS := ["Common","Fine","Rare","Mythic","Unique"]
const COLORS := [Color("#d3d3c6"),Color("#84cde9"),Color("#e9c17b"),Color("#e494d1"),Color("#e78b42")]
const LIMITS := [0,1,3,3,0]
const TIER_WEIGHTS := [100,65,40,24,14]
const STAT_LABELS = STATS.LABELS
const CRAFTS := {
	"temper":{"currency":"dust","cost":5,"label":"Temper"},
	"inscribe":{"currency":"dust","cost":3,"label":"Inscribe"},
	"refine":{"currency":"shards","cost":1,"label":"Refine"},
	"ascend":{"currency":"sigils","cost":1,"label":"Ascend"},
}

static func base_by_id(id:String)->Dictionary:
	for base in BASES:
		if base.id==id: return base
	return {}

static func affix_by_id(id:String)->Dictionary:
	for def in AFFIXES:
		if def.id==id: return def
	return {}

static func rarity_for(rng:RandomNumberGenerator,depth:int)->int:
	var chance:=rng.randf()
	var mythic:=minf(0.025+depth*0.006,0.12)
	if chance<mythic: return 3
	if chance<mythic+0.20: return 2
	if chance<0.64: return 1
	return 0

static func max_tier(level:int)->int:
	return mini(5,1+floori(float(maxi(1,level)-1)/3.0))

# Internal ascending grades remain stable for all existing serialized items.
# Player-facing tiers use the customary strongest-first convention: T1 best.
static func display_tier(grade:int)->int:
	return 6-clampi(grade,1,5)

static func bounds(def:Dictionary,tier:int)->Vector2:
	var scale:=1.0+0.16*(tier-1)
	if def.has("min_grade") and def.stat in ["projectile_count","skill_rank_bonus"]: return Vector2(float(def.min),float(def.max))
	if def.stat in ["pierce_count","chain_count","skill_rank_bonus"]: return Vector2(1.0,2.0 if tier==5 else 1.0)
	return Vector2(float(def.min)*scale,float(def.max)*scale)

static func _tier(rng:RandomNumberGenerator,level:int)->int:
	var cap:=max_tier(level)
	var total:=0
	for i in cap: total+=TIER_WEIGHTS[i]
	var roll:=rng.randi_range(1,total)
	for i in cap:
		roll-=TIER_WEIGHTS[i]
		if roll<=0: return i+1
	return cap

static func counts(item:Dictionary)->Dictionary:
	var sides:Dictionary={"prefix":0,"suffix":0}
	for affix in item.affixes:
		sides[affix.side]+=1
	return sides

static func eligible(item:Dictionary)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var sides:=counts(item)
	var limit:int=LIMITS[int(item.rarity)]
	var groups:Dictionary={}
	for affix in item.affixes: groups[affix.group]=true
	for def in AFFIXES:
		if sides[def.side]>=limit or groups.has(def.group) or int(item.level)<int(def.level): continue
		if "*" not in def.slots and item.slot not in def.slots: continue
		result.append(def)
	return result

static func _roll_affix(rng:RandomNumberGenerator,def:Dictionary,level:int)->Dictionary:
	var tier:=maxi(int(def.get("min_grade",1)),_tier(rng,level))
	var range_value:=bounds(def,tier)
	var value:=float(rng.randi_range(roundi(range_value.x),roundi(range_value.y))) if def.stat in ["pierce_count","chain_count","skill_rank_bonus","projectile_count"] else snappedf(rng.randf_range(range_value.x,range_value.y),0.001)
	return {"id":def.id,"name":def.name,"stat":def.stat,"side":def.side,"group":def.group,"tier":tier,"value":value}

static func _append_affix(item:Dictionary,rng:RandomNumberGenerator)->bool:
	var pool:=eligible(item)
	if pool.is_empty(): return false
	var total:=0
	for def in pool: total+=int(def.weight)
	var selection:=rng.randi_range(1,total)
	for def in pool:
		selection-=int(def.weight)
		if selection<=0:
			item.affixes.append(_roll_affix(rng,def,int(item.level)))
			return true
	return false

static func _target_count(rarity:int,rng:RandomNumberGenerator)->int:
	match rarity:
		0: return 0
		1: return rng.randi_range(1,2)
		2: return rng.randi_range(3,5)
		_: return 6

static func _base_stats(base:Dictionary,level:int)->Dictionary:
	var stats:Dictionary={}
	for key in base.stats: stats[key]=float(base.stats[key])*(1.0 if base.get("unique_only",false) else 1.0+0.10*(level-1))
	return stats

static func rebuild(item:Dictionary)->Dictionary:
	var base:=base_by_id(item.base_id)
	item.base_stats=_base_stats(base,int(item.level))
	item.implicit=base.implicit.duplicate(true)
	item.stats=item.base_stats.duplicate()
	STATS.add(item.stats,item.implicit)
	for affix in item.affixes:
		STATS.add(item.stats,{affix.stat:affix.value})
	item.name=base.name if item.affixes.is_empty() else str(item.affixes[0].name)+" "+str(base.name)
	return item

static func roll(rng:RandomNumberGenerator,item_level:int,forced_rarity:=-1,forced_base:="")->Dictionary:
	# Accept legacy high-level items, but new drops pass only the map-derived level.
	var level:=clampi(item_level,1,500)
	var base:=base_by_id(forced_base)
	if base.is_empty():
		var pool:=BASES.filter(func(b): return not b.get("league_only",false) and not b.get("unique_only",false))
		base=pool[rng.randi_range(0,pool.size()-1)]
	var rarity:=rarity_for(rng,level) if forced_rarity<0 else clampi(forced_rarity,0,3)
	if base.get("unique_only",false):
		if level<int(base.min_level): return {}
		rarity=4
	var item:Dictionary={"schema":2,"id":str(rng.randi())+"-"+str(rng.randi()),"base_id":base.id,"slot":base.slot,"rarity":rarity,"level":level,"affixes":[]}
	for i in (0 if rarity==4 else _target_count(rarity,rng)):
		if not _append_affix(item,rng): break
	return rebuild(item)

static func unique_drop(rng:RandomNumberGenerator,level:int,source:String)->Dictionary:
	# Independent source-gated chances. Higher-power global finds are deliberately rarer.
	for base in BASES:
		if base.get("unique_only",false) and base.source==source and level>=int(base.min_level) and rng.randf()<float(base.chance):
			return roll(rng,level,4,base.id)
	return {}

static func craft_possible(item:Dictionary,action:String)->bool:
	if int(item.rarity)==4: return false
	match action:
		"temper": return int(item.rarity)>0
		"inscribe": return not eligible(item).is_empty()
		"refine":
			for affix in item.affixes:
				var range_value:=bounds(affix_by_id(affix.id),int(affix.tier))
				if range_value.y>range_value.x: return true
			return false
		"ascend": return int(item.rarity)<3
	return false

static func craft(item:Dictionary,action:String,rng:RandomNumberGenerator)->Dictionary:
	if not valid(item) or not craft_possible(item,action): return {}
	var result:=item.duplicate(true)
	match action:
		"temper":
			result.affixes.clear()
			for i in _target_count(int(result.rarity),rng):
				if not _append_affix(result,rng): break
		"inscribe":
			if not _append_affix(result,rng): return {}
		"refine":
			for affix in result.affixes:
				var range_value:=bounds(affix_by_id(affix.id),int(affix.tier))
				affix.value=float(rng.randi_range(roundi(range_value.x),roundi(range_value.y))) if affix.stat in ["pierce_count","chain_count","skill_rank_bonus","projectile_count"] else snappedf(rng.randf_range(range_value.x,range_value.y),0.001)
		"ascend":
			result.rarity+=1
			var desired:=_target_count(int(result.rarity),rng)
			while result.affixes.size()<desired:
				if not _append_affix(result,rng): break
		_: return {}
	return rebuild(result)

# Target one explicit line (index >= 0), or add to a vacant prefix (-1)
# / suffix (-2). All nonselected affixes, tier rolls and identity survive.
static func kiln_pool(item:Dictionary,line:int,family:int)->Array[Dictionary]:
	if family<0 or family>=3 or int(item.get("rarity",0)) not in [1,2,3] or line< -2 or line>=item.affixes.size(): return []
	var candidate:=item.duplicate(true)
	var side:="prefix" if line==-1 else "suffix"
	if line>=0:
		side=candidate.affixes[line].side
		candidate.affixes.remove_at(line)
	return eligible(candidate).filter(func(def): return def.side==side and KILN.family(def.stat)==family)

static func kiln_craft(item:Dictionary,line:int,family:int,rng:RandomNumberGenerator)->Dictionary:
	if not valid(item): return {}
	var pool:=kiln_pool(item,line,family)
	if pool.is_empty(): return {}
	if rng.randf()<0.25:
		var candidate:=item.duplicate(true)
		var side:="prefix" if line==-1 else "suffix"
		if line>=0:
			side=candidate.affixes[line].side; candidate.affixes.remove_at(line)
		var other:=eligible(candidate).filter(func(def): return def.side==side and KILN.family(def.stat)!=family)
		if not other.is_empty(): pool.assign(other)
	var sum:=0
	for def in pool: sum+=int(def.weight)
	var draw:=rng.randi_range(1,sum)
	var chosen:Dictionary=pool[-1]
	for def in pool:
		draw-=int(def.weight)
		if draw<=0:
			chosen=def
			break
	var result:=item.duplicate(true)
	var affix:=_roll_affix(rng,chosen,int(item.level))
	if line>=0: result.affixes[line]=affix
	else: result.affixes.append(affix)
	return rebuild(result)

# Earned tier progression: preserve the affix identity and every other roll.
# The existing random tier and modifier weights are deliberately unchanged.
static func anneal_cost(item:Dictionary,line:int)->Dictionary:
	if int(item.rarity) not in [1,2,3] or line<0 or line>=item.affixes.size(): return {}
	var tier:=int(item.affixes[line].tier)
	if tier>=max_tier(int(item.level)): return {}
	return {"sigils":[2,5,10,20][tier-1],"shards":[3,6,12,24][tier-1],"tier":tier+1}

static func anneal(item:Dictionary,line:int,rng:RandomNumberGenerator)->Dictionary:
	var cost:=anneal_cost(item,line)
	if cost.is_empty() or not valid(item): return {}
	var result:=item.duplicate(true)
	var affix:Dictionary=result.affixes[line]
	var old:=roll_info(affix)
	var span:=bounds(affix_by_id(affix.id),int(cost.tier))
	affix.tier=cost.tier
	if affix.stat in ["pierce_count","chain_count","skill_rank_bonus","projectile_count"]:
		affix.value=float(rng.randi_range(roundi(span.x),roundi(span.y))) if old.fixed else float(roundi(lerpf(span.x,span.y,old.quality)))
	else:
		affix.value=snappedf(lerpf(span.x,span.y,old.quality),0.001)
	return rebuild(result)

static func format_stat(key:String,value:float)->String:
	return STATS.label(key,value)

# The display and Refine share the same authoritative tier bounds. Display
# precision matches the actual 0.001 roll granularity, not rounded stat totals.
static func roll_number(stat:String,value:float)->String:
	if stat in STATS.RATIOS: return "%.1f%%" % (value*100.0)
	var label:="%.3f" % value
	return label.rstrip("0").rstrip(".")

static func roll_info(affix:Dictionary)->Dictionary:
	var span:=bounds(affix_by_id(affix.id),int(affix.tier))
	var low:=snappedf(span.x,0.001)
	var high:=snappedf(span.y,0.001)
	var fixed:=is_equal_approx(low,high)
	return {"low":low,"high":high,"fixed":fixed,"quality":1.0 if fixed else clampf((float(affix.value)-low)/(high-low),0,1),
		"current":roll_number(affix.stat,float(affix.value)),"range":roll_number(affix.stat,low)+"–"+roll_number(affix.stat,high)}

static func _int_in_range(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=low and int(value)<=high

static func _same_values(a:Variant,b:Dictionary)->bool:
	if not a is Dictionary or a.size()!=b.size() or not STATS.valid_values(a): return false
	for key in b:
		if not a.has(key) or absf(float(a[key])-float(b[key]))>0.00001: return false
	return true

static func valid(item:Variant)->bool:
	if not item is Dictionary: return false
	for key in ["schema","id","base_id","name","slot","rarity","level","stats","base_stats","implicit","affixes"]:
		if not item.has(key): return false
	if item.schema!=2 or not (item.id is String and item.base_id is String and item.name is String and item.slot is String and item.affixes is Array): return false
	if item.id.is_empty() or item.id.length()>80 or not _int_in_range(item.rarity,0,4) or not _int_in_range(item.level,1,500): return false
	var base:=base_by_id(item.base_id)
	if base.is_empty() or item.slot!=base.slot: return false
	if (int(item.rarity)==4)!=bool(base.get("unique_only",false)): return false
	if int(item.rarity)==4 and int(item.level)<int(base.min_level): return false
	var limit:int=LIMITS[int(item.rarity)]
	if item.affixes.size()>limit*2: return false
	var sides:Dictionary={"prefix":0,"suffix":0}
	var groups:Dictionary={}
	for affix in item.affixes:
		if not affix is Dictionary: return false
		for key in ["id","name","stat","side","group","tier","value"]:
			if not affix.has(key): return false
		if not affix.id is String: return false
		var def:=affix_by_id(affix.id)
		if def.is_empty() or affix.name!=def.name or affix.stat!=def.stat or affix.side!=def.side or affix.group!=def.group: return false
		if groups.has(def.group) or int(item.level)<int(def.level) or ("*" not in def.slots and item.slot not in def.slots): return false
		if not _int_in_range(affix.tier,int(def.get("min_grade",1)),max_tier(int(item.level))) or not (affix.value is float or affix.value is int) or not is_finite(float(affix.value)): return false
		var range_value:=bounds(def,int(affix.tier))
		if def.stat in ["pierce_count","chain_count","skill_rank_bonus","projectile_count"] and float(affix.value)!=floorf(float(affix.value)): return false
		if float(affix.value)<range_value.x-0.001 or float(affix.value)>range_value.y+0.001: return false
		sides[def.side]+=1
		if sides[def.side]>limit: return false
		groups[def.group]=true
	var expected:=rebuild(item.duplicate(true))
	return _same_values(item.stats,expected.stats) and _same_values(item.base_stats,expected.base_stats) and _same_values(item.implicit,expected.implicit) and item.name==expected.name

# v1 used the first eight affix definitions with identical ranges/tier scaling,
# all slots eligible. Preserve roll, base, ID, level and rarity exactly.
static func migrate(item:Variant)->Dictionary:
	if valid(item): return item.duplicate(true)
	if not item is Dictionary or item.has("schema"): return {}
	for key in ["id","base_id","name","slot","rarity","level","stats","affixes"]:
		if not item.has(key): return {}
	if not (item.id is String and item.base_id is String and item.slot is String and item.affixes is Array): return {}
	if not _int_in_range(item.rarity,0,3) or not _int_in_range(item.level,1,500): return {}
	var base:=base_by_id(item.base_id)
	if base.is_empty() or item.slot!=base.slot or item.affixes.size()!=int(item.rarity): return {}
	var next:Dictionary={"schema":2,"id":item.id,"base_id":item.base_id,"slot":item.slot,"rarity":int(item.rarity),"level":int(item.level),"affixes":[]}
	for old in item.affixes:
		if not old is Dictionary or not old.get("id") is String or not old.has("tier") or not old.has("value"): return {}
		var def:=affix_by_id(old.id)
		if def.is_empty() or old.id not in ["force","life","focus","ward","precision","haste","spell","stride"]: return {}
		next.affixes.append({"id":def.id,"name":def.name,"stat":def.stat,"side":def.side,"group":def.group,"tier":old.tier,"value":old.value})
	next=rebuild(next)
	return next if valid(next) else {}
