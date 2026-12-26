extends SceneTree
const CHARACTER=preload("res://scripts/models/character.gd")
const ITEMS=preload("res://scripts/models/items.gd")

func _initialize()->void:
	var state=CHARACTER.new()
	state.initialize(743127)
	state.level=8
	state.points=5
	state.allocated=["origin","steel","edge"]
	state.map_tier=2
	state.map_unlocked=2
	state.route=1
	state.expedition=1
	state.shards=4
	state.dust=15
	var rng:=RandomNumberGenerator.new()
	rng.seed=77941
	for i in 3: state.pickup(ITEMS.roll(rng,15,0,"iron_edge"))
	state.pickup(ITEMS.roll(rng,15,3,"sages_lantern"))
	state.pickup(ITEMS.roll(rng,15,1,"bulwark"))
	state.toggle_item_lock(0)
	# Use a schema-4 fixture to exercise migration on actual Android.
	var fixture:Dictionary=state.to_dict()
	fixture.version=4
	fixture.depth=2
	fixture.erase("map_tier")
	fixture.erase("map_unlocked")
	fixture.erase("auto_salvage")
	var file:=FileAccess.open("res://build/smoke-save.json",FileAccess.WRITE)
	if file==null:
		quit(1)
		return
	file.store_string(JSON.stringify(fixture,"",true,true))
	file.close()
	quit(0)
