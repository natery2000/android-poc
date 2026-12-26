extends SceneTree
const CHARACTER=preload("res://scripts/models/character.gd")
const ITEMS=preload("res://scripts/models/items.gd")

func _initialize()->void:
	var state=CHARACTER.new()
	state.initialize(743127)
	state.level=8
	state.depth=2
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
	quit(0 if state.save_to("res://build/smoke-save.json") else 1)
