extends SceneTree
const ITEMS=preload("res://scripts/models/items.gd")
func _initialize() -> void:
	call_deferred("_render")

func _capture(path:String)->bool:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty(): return false
	return image.save_png(path)==OK

func _render() -> void:
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	if not await _capture("res://build/preview.png"):
		printerr("Game render failed")
		quit(1)
		return
	# Seeded representative example for the desktop UI layout, not player loot.
	var rng:=RandomNumberGenerator.new()
	rng.seed=61071
	scene.state.pickup(ITEMS.roll(rng,13,3,"void_blade"))
	scene.hud.modal="bag"
	scene.hud.selection=0
	if not await _capture("res://build/preview-item.png"):
		quit(1)
		return
	scene.hud.selection=-1
	scene.hud.stat_view=true
	if not await _capture("res://build/preview-stats.png"):
		quit(1)
		return
	scene.hud.modal="skills"
	scene.hud.skill_slot=1
	scene.state.level=6
	scene.state.links["lance"]=["fan","needle"]
	if not await _capture("res://build/preview-skills.png"):
		quit(1)
		return
	scene.hud.modal="talents"
	scene.state.allocated=["origin","steel","veil","stride","clarity","hastecast"]
	scene.state.points=3
	scene.hud.talent_sel="archivist"
	if not await _capture("res://build/preview-talents.png"):
		quit(1)
		return
	print("Game, item inspector, character stats, skill links and talent graph captured")
	quit(0)
