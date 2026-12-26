extends RefCounted
const ITEMS = preload("res://scripts/models/items.gd")
const TALENTS = preload("res://scripts/models/talents.gd")
const CAPACITY := 24
const BASE_STATS := {"max_health":100.0,"max_focus":50.0,"power":8.0,"spell_power":3.0,"armor":3.0,"crit_chance":0.05,"attack_speed":0.0,"move_speed":6.4}
var level := 1
var xp := 0
var points := 1
var depth := 1
var dust := 0
var run_seed := 743127
var inventory: Array = []
var equipment: Dictionary = {}
var allocated: Array = []

func initialize(seed_value := 743127) -> void:
	level = 1
	xp = 0
	points = 1
	depth = 1
	dust = 0
	run_seed = seed_value
	allocated.clear()
	inventory.clear()
	equipment.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	equipment["weapon"] = ITEMS.roll(rng, 1, 0, "iron_edge")

func xp_needed() -> int:
	return 28 + 22 * (level - 1)

func award_xp(amount: int) -> int:
	xp += maxi(0, amount)
	var levels := 0
	while xp >= xp_needed() and level < 100:
		xp -= xp_needed()
		level += 1
		points += 1
		levels += 1
	return levels

func stats() -> Dictionary:
	var result := BASE_STATS.duplicate()
	for item in equipment.values():
		for key in item.stats:
			result[key] = float(result.get(key, 0.0)) + float(item.stats[key])
	for id in allocated:
		var node := TALENTS.find(id)
		for key in node.stats:
			result[key] = float(result.get(key, 0.0)) + float(node.stats[key])
	result.max_health += (level-1) * 5
	result.max_focus += (level-1) * 2
	result.power += (level-1) * 1.5
	result.crit_chance = minf(0.75, result.crit_chance)
	return result

func pickup(item: Dictionary) -> bool:
	if inventory.size() >= CAPACITY or not ITEMS.valid(item):
		return false
	inventory.append(item)
	return true

func equip(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var chosen: Dictionary = inventory[index]
	var slot: String = chosen.slot
	var previous: Variant = equipment.get(slot)
	equipment[slot] = chosen
	if previous is Dictionary:
		inventory[index] = previous
	else:
		inventory.remove_at(index)
	return true

func salvage(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	dust += 1 + int(inventory[index].rarity) * 2
	inventory.remove_at(index)
	return true

func temper(index: int, rng: RandomNumberGenerator) -> bool:
	if index < 0 or index >= inventory.size() or dust < 5:
		return false
	var item: Dictionary = inventory[index]
	if int(item.rarity) == 0:
		return false
	dust -= 5
	inventory[index] = ITEMS.roll(rng, int(item.level), int(item.rarity), item.base_id)
	return true

func allocate(id: String) -> bool:
	if not TALENTS.can_allocate(id, allocated, points):
		return false
	allocated.append(id)
	points -= 1
	return true

func to_dict() -> Dictionary:
	return {"version":1,"level":level,"xp":xp,"points":points,"depth":depth,"dust":dust,"seed":run_seed,"inventory":inventory,"equipment":equipment,"allocated":allocated}

func restore(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != 1:
		return false
	if not (data.get("inventory") is Array and data.get("equipment") is Dictionary and data.get("allocated") is Array):
		return false
	var bag: Array = data.inventory
	var equipped: Dictionary = data.equipment
	if bag.size() > CAPACITY or not equipped.has("weapon"):
		return false
	for item in bag:
		if not ITEMS.valid(item):
			return false
	for slot in equipped:
		if not ITEMS.valid(equipped[slot]) or slot != equipped[slot].slot:
			return false
	level = clampi(int(data.get("level", 1)), 1, 100)
	xp = clampi(int(data.get("xp", 0)), 0, xp_needed()-1)
	depth = clampi(int(data.get("depth", 1)), 1, 500)
	dust = clampi(int(data.get("dust", 0)), 0, 1000000)
	run_seed = int(data.get("seed", 743127))
	inventory = bag.duplicate(true)
	equipment = equipped.duplicate(true)
	allocated = TALENTS.validate(data.allocated)
	points = clampi(int(data.get("points", 0)), 0, maxi(0, level - allocated.size()))
	return true

func save_to(path: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	return DirAccess.rename_absolute(temp, path) == OK

func load_from(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data is Dictionary and restore(data)
