extends SceneTree

const Progress = preload("res://scripts/progress.gd")
var failures := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var p := Progress.new()
	check(not p.collect(-1) and not p.collect(12), "invalid indices rejected")
	check(p.collect(0), "first pickup")
	check(not p.collect(0), "duplicate pickup rejected")
	for i in range(1, 4):
		check(p.collect(i), "pickup %d" % i)
	check(not p.collect(4), "cargo capacity enforced")
	check(p.deposit() == 4 and p.stage() == 1, "first delivery upgrades relay")
	check(p.deposit() == 0, "empty delivery harmless")
	var q := Progress.new()
	var test_path := "user://test_progress.json"
	check(p.save_to(test_path), "save file created")
	check(q.load_from(test_path) and q.delivered == 4, "save file loaded")
	check(p.save_to(test_path), "existing save atomically replaced")
	DirAccess.remove_absolute(test_path)
	check(q.restore(p.to_dict()) and q.delivered == 4 and q.collected(0), "save roundtrip")
	check(not q.restore({"mask": 8, "cargo": 4, "delivered": 9}), "corrupt save rejected")
	check(not q.restore({"mask": 1.5, "cargo": 1, "delivered": 0}), "fractional values rejected")
	for i in range(4, 12):
		check(p.collect(i), "pickup %d" % i)
		if p.cargo == 4:
			p.deposit()
	check(p.complete() and p.stage() == 3, "finished expedition")
	p.reset()
	check(p.cargo == 0 and p.delivered == 0 and p.collected_mask == 0, "reset clears state")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.shard_roots.size() == 12, "field built")
	check(game.relay_parts.size() == 3, "relay stages built")
	var touch := InputEventScreenTouch.new()
	touch.index = 2
	touch.pressed = true
	touch.position = game.hud.joy_center + Vector2(45, 0)
	game.hud._input(touch)
	check(game.hud.steer.x > 0.5 and game.hud.finger == 2, "touch joystick engages")
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = game.hud.joy_center + Vector2(0, -80)
	game.hud._input(drag)
	check(is_equal_approx(game.hud.steer.y, -1.0), "touch drag updates bounded steering")
	touch.pressed = false
	game.hud._input(touch)
	check(game.hud.steer == Vector2.ZERO and game.hud.finger == -1, "touch release clears steering")
	for batch in 3:
		for offset in 4:
			var index := batch * 4 + offset
			game.player.position = game.SHARDS[index] + Vector3(0, 0.1, 0)
			game._check_interactions()
			check(not game.shard_roots[index].visible, "shard collected in scene %d" % index)
		game.player.position = Vector3(0, 0.1, 0)
		game._check_interactions()
		check(game.relay_parts[batch].visible, "relay part %d revealed" % batch)
	check(game.progress.complete() and game.hud.delivered == 12, "gameplay and HUD completion")
	game._reset()
	check(game.shard_roots[0].visible and not game.relay_parts[0].visible, "scene resets")
	game.queue_free()
	await process_frame
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
