extends RefCounted
const ITEMS = preload("res://scripts/models/items.gd")
const TALENTS = preload("res://scripts/models/talents.gd")
const STATS = preload("res://scripts/models/stats.gd")
const CAPACITY := 36
const BASE_STATS = STATS.DEFAULTS
var level := 1
var xp := 0
var points := 1
var depth := 1
var dust := 0
var shards := 0
var sigils := 0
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
	shards = 0
	sigils = 0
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
	for slot in ITEMS.SLOTS:
		if equipment.has(slot): STATS.add(result,equipment[slot].stats)
	for node in TALENTS.NODES:
		if node.id in allocated: STATS.add(result,node.stats)
	result.max_health += (level-1) * 5
	result.max_focus += (level-1) * 2
	result.power += (level-1) * 1.5
	return STATS.finalize(result)

func pickup(item: Dictionary) -> bool:
	if inventory.size() >= CAPACITY or not ITEMS.valid(item):
		return false
	for existing in inventory+equipment.values():
		if existing.id==item.id: return false
	inventory.append(item.duplicate(true))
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
	var rarity:int=inventory[index].rarity
	dust += 1 + rarity * 2
	if rarity>=1: shards+=1
	if rarity>=2: sigils+=1
	inventory.remove_at(index)
	return true

func currency(name:String)->int:
	match name:
		"dust": return dust
		"shards": return shards
		"sigils": return sigils
	return 0

func can_craft(index:int,action:String)->bool:
	if index<0 or index>=inventory.size() or not ITEMS.CRAFTS.has(action): return false
	var recipe:Dictionary=ITEMS.CRAFTS[action]
	return currency(recipe.currency)>=int(recipe.cost) and ITEMS.craft_possible(inventory[index],action)

func craft(index:int,action:String,rng:RandomNumberGenerator)->bool:
	if not can_craft(index,action): return false
	var item:=ITEMS.craft(inventory[index],action,rng)
	if item.is_empty() or not ITEMS.valid(item): return false
	var recipe:Dictionary=ITEMS.CRAFTS[action]
	match recipe.currency:
		"dust": dust-=int(recipe.cost)
		"shards": shards-=int(recipe.cost)
		"sigils": sigils-=int(recipe.cost)
	inventory[index]=item
	return true

func temper(index:int,rng:RandomNumberGenerator)->bool:
	return craft(index,"temper",rng)

func unequip(slot:String)->bool:
	if slot=="weapon" or not equipment.has(slot) or inventory.size()>=CAPACITY: return false
	inventory.append(equipment[slot])
	equipment.erase(slot)
	return true

func allocate(id: String) -> bool:
	if not TALENTS.can_allocate(id, allocated, points):
		return false
	allocated.append(id)
	points -= 1
	return true

func to_dict() -> Dictionary:
	return {"version":2,"level":level,"xp":xp,"points":points,"depth":depth,"dust":dust,"shards":shards,"sigils":sigils,"seed":run_seed,"inventory":inventory,"equipment":equipment,"allocated":allocated}

func restore(data: Dictionary) -> bool:
	var version:=int(data.get("version",0))
	if version not in [1,2]:
		return false
	if not (data.get("inventory") is Array and data.get("equipment") is Dictionary and data.get("allocated") is Array):
		return false
	var bag: Array = data.inventory
	var equipped: Dictionary = data.equipment
	if bag.size() > CAPACITY or not equipped.has("weapon"):
		return false
	var next_bag:Array=[]
	var next_equipped:Dictionary={}
	var ids:Dictionary={}
	for item in bag:
		var migrated:Dictionary=ITEMS.migrate(item) if version==1 else (item.duplicate(true) if ITEMS.valid(item) else {})
		if migrated.is_empty() or ids.has(migrated.id): return false
		ids[migrated.id]=true
		next_bag.append(migrated)
	for slot in equipped:
		var migrated:Dictionary=ITEMS.migrate(equipped[slot]) if version==1 else (equipped[slot].duplicate(true) if ITEMS.valid(equipped[slot]) else {})
		if migrated.is_empty() or slot!=migrated.slot or ids.has(migrated.id): return false
		ids[migrated.id]=true
		next_equipped[slot]=migrated
	level = clampi(int(data.get("level", 1)), 1, 100)
	xp = clampi(int(data.get("xp", 0)), 0, xp_needed()-1)
	depth = clampi(int(data.get("depth", 1)), 1, 500)
	dust = clampi(int(data.get("dust", 0)), 0, 1000000)
	shards=clampi(int(data.get("shards",0)),0,1000000)
	sigils=clampi(int(data.get("sigils",0)),0,1000000)
	run_seed = int(data.get("seed", 743127))
	inventory = next_bag
	equipment = next_equipped
	allocated = TALENTS.validate(data.allocated)
	points = clampi(int(data.get("points", 0)), 0, maxi(0, level - allocated.size()))
	return true

func save_to(path: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(),"",true,true))
	file.close()
	return DirAccess.rename_absolute(temp, path) == OK

func load_from(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data is Dictionary and restore(data)
