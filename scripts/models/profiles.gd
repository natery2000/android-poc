extends RefCounted
const CHARACTER=preload("res://scripts/models/character.gd")
const ACTIVE_PATH:="user://gravenwake-active-slot.txt"
const COUNT:=3

static func path(slot:int)->String:
	return "user://gravenwake-v1.json" if slot==0 else "user://gravenwake-slot-%d.json" % (slot+1)

static func active_slot()->int:
	var file:=FileAccess.open(ACTIVE_PATH,FileAccess.READ)
	if file==null: return 0
	return clampi(file.get_as_text().to_int(),0,COUNT-1)

static func select(slot:int)->bool:
	if slot<0 or slot>=COUNT: return false
	var temp:=ACTIVE_PATH+".tmp"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null: return false
	file.store_string(str(slot))
	file.close()
	return DirAccess.rename_absolute(temp,ACTIVE_PATH)==OK

static func describe(slot:int)->Dictionary:
	var save:=path(slot)
	if not FileAccess.file_exists(save): return {"status":"empty"}
	var model=CHARACTER.new()
	if not model.load_from(save): return {"status":"invalid"}
	return {"status":"saved","level":model.level,"map_tier":model.map_tier,"map_unlocked":model.map_unlocked,"route":model.route}
