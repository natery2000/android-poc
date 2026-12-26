extends RefCounted

# Original item bases and affix pools. All values are generated from an explicit RNG.
const BASES := [
	{"id":"iron_edge","name":"Iron Edge","slot":"weapon","stats":{"power":12.0,"attack_speed":0.04}},
	{"id":"ash_sabre","name":"Ash Sabre","slot":"weapon","stats":{"power":10.0,"crit_chance":0.045}},
	{"id":"rift_staff","name":"Rift Staff","slot":"weapon","stats":{"power":8.0,"spell_power":6.0}},
	{"id":"bulwark","name":"Bulwark Coat","slot":"armor","stats":{"armor":9.0,"max_health":12.0}},
	{"id":"veilcoat","name":"Veilcoat","slot":"armor","stats":{"armor":4.0,"max_focus":15.0}},
	{"id":"amber_seal","name":"Amber Seal","slot":"charm","stats":{"max_focus":9.0,"power":2.0}},
	{"id":"bone_talisman","name":"Carved Talisman","slot":"charm","stats":{"max_health":9.0,"crit_chance":0.025}},
]
const AFFIXES := [
	{"id":"force","name":"Keen","stat":"power","min":2.0,"max":5.0},
	{"id":"life","name":"Vital","stat":"max_health","min":5.0,"max":12.0},
	{"id":"focus","name":"Lucid","stat":"max_focus","min":5.0,"max":11.0},
	{"id":"ward","name":"Steadfast","stat":"armor","min":3.0,"max":7.0},
	{"id":"precision","name":"Accurate","stat":"crit_chance","min":0.018,"max":0.05},
	{"id":"haste","name":"Swift","stat":"attack_speed","min":0.05,"max":0.11},
	{"id":"spell","name":"Arcane","stat":"spell_power","min":3.0,"max":7.0},
	{"id":"stride","name":"Wandering","stat":"move_speed","min":0.15,"max":0.48},
]
const LABELS := ["Common","Fine","Rare","Mythic"]
const COLORS := [Color("#d3d3c6"),Color("#84cde9"),Color("#e9c17b"),Color("#e494d1")]
const STAT_LABELS := {"power":"Power","armor":"Armor","max_health":"Health","max_focus":"Focus","crit_chance":"Crit chance","attack_speed":"Attack speed","spell_power":"Spell power","move_speed":"Move speed"}

static func base_by_id(id: String) -> Dictionary:
	for base in BASES:
		if base.id == id:
			return base
	return {}

static func rarity_for(rng: RandomNumberGenerator, depth: int) -> int:
	var chance := rng.randf()
	var mythic := minf(0.025 + depth * 0.006, 0.12)
	if chance < mythic:
		return 3
	if chance < mythic + 0.20:
		return 2
	if chance < 0.64:
		return 1
	return 0

static func roll(rng: RandomNumberGenerator, depth: int, forced_rarity := -1, forced_base := "") -> Dictionary:
	var tier := maxi(1, depth)
	var base: Dictionary = base_by_id(forced_base)
	if base.is_empty():
		base = BASES[rng.randi_range(0, BASES.size()-1)]
	var rarity := rarity_for(rng, tier) if forced_rarity < 0 else clampi(forced_rarity, 0, 3)
	var stats: Dictionary = {}
	for key in base.stats:
		stats[key] = float(base.stats[key]) * (1.0 + 0.10 * (tier - 1))
	var affixes: Array = []
	var pool: Array = AFFIXES.duplicate()
	for n in rarity:
		var index := rng.randi_range(0, pool.size()-1)
		var def: Dictionary = pool.pop_at(index)
		var quality := mini(5, 1 + floori(float(tier-1) / 3.0))
		var value := rng.randf_range(float(def.min), float(def.max)) * (1.0 + 0.16 * (quality-1))
		value = snappedf(value, 0.001)
		affixes.append({"id":def.id,"name":def.name,"stat":def.stat,"tier":quality,"value":value})
		stats[def.stat] = float(stats.get(def.stat, 0.0)) + value
	var title: String = base.name
	if rarity > 0:
		title = str(affixes[0].name) + " " + title
	return {"id":str(rng.randi())+"-"+str(rng.randi()),"base_id":base.id,"name":title,"slot":base.slot,"rarity":rarity,"level":tier,"stats":stats,"affixes":affixes}

static func format_stat(key: String, value: float) -> String:
	var label: String = STAT_LABELS.get(key, key)
	if key == "crit_chance" or key == "attack_speed":
		return "+%.1f%% %s" % [value*100.0, label]
	return "+%.1f %s" % [value, label]

static func valid(item: Variant) -> bool:
	if not item is Dictionary:
		return false
	for key in ["id","base_id","name","slot","rarity","level","stats","affixes"]:
		if not item.has(key):
			return false
	if not (item.id is String and item.base_id is String and item.name is String and item.slot is String and item.stats is Dictionary and item.affixes is Array):
		return false
	var base := base_by_id(item.base_id)
	if base.is_empty() or item.slot != base.slot or int(item.rarity) < 0 or int(item.rarity) > 3 or int(item.level) < 1:
		return false
	for key in item.stats:
		if not STAT_LABELS.has(key) or not (item.stats[key] is int or item.stats[key] is float):
			return false
		if float(item.stats[key]) < 0 or float(item.stats[key]) > 100000.0:
			return false
	return true
