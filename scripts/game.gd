extends Node3D

const GEO = preload("res://scripts/geometry.gd")
const Progress = preload("res://scripts/progress.gd")
const Rover = preload("res://scripts/rover.gd")
const HUD = preload("res://scripts/hud.gd")
const SAVE_PATH := "user://relay_progress.json"
const START := Vector3(0, 0.12, 4.0)
const SHARDS: Array[Vector3] = [
	Vector3(-7, 0, 6), Vector3(-12, 0, 1), Vector3(-10, 0, -9),
	Vector3(-3, 0, -12), Vector3(6, 0, -11), Vector3(12, 0, -5),
	Vector3(12, 0, 4), Vector3(7, 0, 9), Vector3(-4, 0, 11),
	Vector3(-6, 0, -3), Vector3(4, 0, -6), Vector3(5, 0, 3),
]

var progress := Progress.new()
var player: CharacterBody3D
var camera: Camera3D
var hud: Control
var shard_roots: Array[Node3D] = []
var crystals: Array[Node3D] = []
var relay_parts: Array[Node3D] = []
var beacon: Node3D
var beacon_light: OmniLight3D
var clock := 0.0
var test_mode := false
var movement_logged := false
var mats := {}

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	_make_materials()
	_make_environment()
	_make_basin()
	_make_relay()
	_make_shards()
	player = Rover.new()
	player.name = "Rover"
	player.position = START
	add_child(player)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.0
	camera.near = 0.1
	camera.far = 120.0
	add_child(camera)
	camera.current = true
	_update_camera(1.0)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HUD.new()
	layer.add_child(hud)
	hud.reset_requested.connect(_reset)
	for pos in SHARDS:
		hud.map_nodes.append(Vector2(pos.x, pos.z))
	_load()
	_refresh()
	if progress.complete():
		hud.hint = "Relay online. Expedition complete!"
	if OS.is_debug_build() and not test_mode:
		print("SIGNAL_FOUNDRY_READY")

func _make_materials() -> void:
	mats = {
		"sand": GEO.material(Color("#647e7c")),
		"rim": GEO.material(Color("#263b47")),
		"rock": GEO.material(Color("#354d58")),
		"rock_light": GEO.material(Color("#466169")),
		"track": GEO.material(Color("#435d62")),
		"metal": GEO.material(Color("#263f49"), 0, 0.45),
		"silver": GEO.material(Color("#9aaeb0"), 0, 0.45),
		"amber": GEO.material(Color("#f4b46e"), 0.7),
		"teal": GEO.material(Color("#56eed1"), 1.0),
		"crystal": GEO.material(Color("#35cca8"), 0.55, 0.25),
		"bright": GEO.material(Color("#bcffed"), 0.65, 0.15),
		"black": GEO.material(Color("#14252e")),
	}

func _make_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#112431")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cee5ed")
	env.ambient_light_energy = 0.73
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color("#fff0cc")
	sun.light_energy = 1.18
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50
	add_child(sun)

func _make_basin() -> void:
	# Mobile-friendly original geometry, authored procedurally with a fixed seed.
	GEO.box(self, Vector3(72, 0.65, 65), mats.rim, Vector3(0, -0.72, 0))
	GEO.box(self, Vector3(32, 0.45, 29), mats.sand, Vector3(0, -0.225, 0), true)
	# Four low retaining walls contain the rover.
	for z in [-14.3, 14.3]:
		GEO.box(self, Vector3(32, 0.68, 0.65), mats.rock, Vector3(0, 0.34, z), true)
		GEO.box(self, Vector3(32, 0.10, 0.18), mats.silver, Vector3(0, 0.72, z))
	for x in [-15.8, 15.8]:
		GEO.box(self, Vector3(0.65, 0.68, 29), mats.rock, Vector3(x, 0.34, 0), true)
		GEO.box(self, Vector3(0.18, 0.10, 29), mats.silver, Vector3(x, 0.72, 0))
	# Paths guide the rover back to the illuminated construction pad.
	for i in range(-3, 4):
		if i != 0:
			GEO.box(self, Vector3(3.2, 0.035, 2.55), mats.track, Vector3(0, 0.023, i * 3.7))
			GEO.box(self, Vector3(2.55, 0.035, 3.2), mats.track, Vector3(i * 4.5, 0.023, 0))
	for side in [-1, 1]:
		for i in range(-3, 4):
			GEO.box(self, Vector3(0.12, 0.042, 0.55), mats.silver, Vector3(side * 1.45, 0.03, i * 3.7))
			GEO.box(self, Vector3(0.55, 0.042, 0.12), mats.silver, Vector3(i * 4.5, 0.03, side * 1.45))
	# Sculpted rock silhouettes outside the wall.
	var rng := RandomNumberGenerator.new()
	rng.seed = 420115
	for i in 30:
		var angle := TAU * float(i) / 30.0 + rng.randf_range(-0.06, 0.06)
		var position_on_rim := Vector3(cos(angle) * rng.randf_range(18.4, 23.0), 0, sin(angle) * rng.randf_range(16.8, 22.0))
		var height := rng.randf_range(1.1, 4.3)
		var boulder := GEO.cylinder(self, rng.randf_range(0.9, 2.8), height, mats.rock if i % 2 == 0 else mats.rock_light, position_on_rim + Vector3(0, height / 2.0 - 0.15, 0), 5, rng.randf_range(0.5, 1.1))
		boulder.rotation.y = angle
		boulder.rotation.z = rng.randf_range(-0.20, 0.20)
	# Scattered equipment creates landmarks and physical obstacles without blocking shards.
	for pos in [Vector3(-12.8, 0, 9.8), Vector3(11.4, 0, 11.4), Vector3(-13.0, 0, -11.5), Vector3(11.1, 0, -11.7)]:
		GEO.box(self, Vector3(1.45, 0.85, 1.25), mats.metal, pos + Vector3(0, 0.42, 0), true)
		GEO.box(self, Vector3(1.5, 0.14, 1.3), mats.silver, pos + Vector3(0, 0.91, 0))
		GEO.box(self, Vector3(0.4, 0.10, 1.05), mats.amber, pos + Vector3(0, 1.02, 0))
		GEO.cylinder(self, 0.08, 1.45, mats.metal, pos + Vector3(0.55, 1.1, 0.48))
		GEO.sphere(self, 0.13, mats.teal, pos + Vector3(0.55, 1.8, 0.48))

func _ring(parent: Node3D, center: Vector3, radius: float, thickness: float, material_ref: Material) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = radius - thickness
	shape.outer_radius = radius
	shape.rings = 28
	shape.ring_segments = 6
	return GEO.instance(parent, shape, material_ref, center)

func _make_relay() -> void:
	GEO.cylinder(self, 2.52, 0.18, mats.metal, Vector3(0, 0.09, 0), 8)
	GEO.cylinder(self, 2.25, 0.08, mats.track, Vector3(0, 0.205, 0), 8)
	_ring(self, Vector3(0, 0.255, 0), 2.2, 0.12, mats.amber)
	for i in 8:
		var a := TAU * i / 8.0
		var point := Vector3(cos(a) * 2.40, 0.19, sin(a) * 2.40)
		GEO.box(self, Vector3(0.3, 0.16, 0.26), mats.amber, point)
	# Keep the actual tower to the north of the pad so the rover can traverse it.
	var base := Node3D.new()
	base.position = Vector3(0, 0.27, -0.65)
	add_child(base)
	GEO.cylinder(base, 0.80, 0.22, mats.black, Vector3(0, 0.11, 0), 8)
	GEO.cylinder(base, 0.45, 0.21, mats.silver, Vector3(0, 0.32, 0), 8)
	beacon = Node3D.new()
	beacon.position = Vector3(0, 0.83, 0)
	base.add_child(beacon)
	GEO.sphere(beacon, 0.20, mats.amber, Vector3.ZERO)
	var stage_one := Node3D.new()
	base.add_child(stage_one)
	GEO.cylinder(stage_one, 0.52, 0.80, mats.silver, Vector3(0, 0.62, 0), 8, 0.38)
	for x in [-0.57, 0.57]:
		GEO.box(stage_one, Vector3(0.25, 0.66, 0.50), mats.metal, Vector3(x, 0.49, 0))
		GEO.box(stage_one, Vector3(0.10, 0.45, 0.40), mats.teal, Vector3(x, 0.50, -0.26))
	relay_parts.append(stage_one)
	var stage_two := Node3D.new()
	base.add_child(stage_two)
	GEO.cylinder(stage_two, 0.19, 1.75, mats.metal, Vector3(0, 1.55, 0), 8, 0.12)
	GEO.cylinder(stage_two, 0.35, 0.18, mats.silver, Vector3(0, 1.76, 0), 8)
	for sign_value in [-1, 1]:
		GEO.box(stage_two, Vector3(0.85, 0.15, 0.50), mats.silver, Vector3(0.55 * sign_value, 1.50, 0))
		GEO.box(stage_two, Vector3(0.73, 0.06, 0.42), mats.teal, Vector3(0.55 * sign_value, 1.62, 0))
	relay_parts.append(stage_two)
	var stage_three := Node3D.new()
	base.add_child(stage_three)
	GEO.cylinder(stage_three, 0.13, 0.44, mats.silver, Vector3(0, 2.50, 0), 8)
	GEO.sphere(stage_three, 0.31, mats.teal, Vector3(0, 2.83, 0))
	var antenna := _ring(stage_three, Vector3(0, 2.80, 0), 0.79, 0.09, mats.silver)
	antenna.rotation.x = PI * 0.5
	var array_two := _ring(stage_three, Vector3(0, 2.80, 0), 0.72, 0.065, mats.teal)
	array_two.rotation.z = PI * 0.5
	beacon_light = OmniLight3D.new()
	beacon_light.position.y = 2.85
	beacon_light.light_color = Color("#6bffd4")
	beacon_light.omni_range = 4.0
	beacon_light.light_energy = 1.4
	stage_three.add_child(beacon_light)
	relay_parts.append(stage_three)

func _make_shards() -> void:
	for i in SHARDS.size():
		var holder := Node3D.new()
		holder.position = SHARDS[i]
		add_child(holder)
		shard_roots.append(holder)
		GEO.cylinder(holder, 0.59, 0.11, mats.rock, Vector3(0, 0.06, 0), 6)
		_ring(holder, Vector3(0, 0.15, 0), 0.54, 0.065, mats.teal)
		var crystal := Node3D.new()
		crystal.position.y = 0.82
		holder.add_child(crystal)
		GEO.cylinder(crystal, 0.27, 0.54, mats.crystal, Vector3.ZERO, 5, 0.27)
		GEO.cylinder(crystal, 0.27, 0.41, mats.bright, Vector3(0, 0.475, 0), 5, 0.0)
		var bottom := GEO.cylinder(crystal, 0.27, 0.31, mats.crystal, Vector3(0, -0.425, 0), 5, 0.0)
		bottom.rotation.x = PI
		crystals.append(crystal)

func _process(delta: float) -> void:
	clock += delta
	for i in crystals.size():
		if shard_roots[i].visible:
			crystals[i].position.y = 0.85 + sin(clock * 2.4 + i) * 0.12
			crystals[i].rotation.y = clock * 1.5 + i
	beacon.position.y = 0.75 + sin(clock * 2.0) * 0.12
	beacon.rotation.y = clock
	_update_camera(delta)
	hud.map_player = Vector2(player.position.x, player.position.z)
	if OS.is_debug_build() and not test_mode and not movement_logged and _flat_distance(player.position, START) > 0.75:
		movement_logged = true
		print("SIGNAL_FOUNDRY_MOVED")

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var keys := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		keys.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		keys.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		keys.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		keys.y += 1
	var controller := Vector2.ZERO
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		controller = Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y))
		if controller.length() < 0.16:
			controller = Vector2.ZERO
	player.move_input = (keys + controller + hud.steer).limit_length()
	if hud.confirm_panel.visible:
		player.move_input = Vector2.ZERO
		return
	_check_interactions()

func _update_camera(delta: float) -> void:
	var target := Vector3(clampf(player.position.x * 0.68, -8.0, 8.0), 0, clampf(player.position.z * 0.74, -7.0, 7.0))
	var desired := target + Vector3(0, 19, 17)
	var weight := 1.0 - exp(-delta * 6.0)
	camera.position = desired if clock == 0.0 else camera.position.lerp(desired, weight)
	camera.look_at(camera.position - Vector3(0, 19, 17), Vector3.UP)

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _check_interactions() -> void:
	for i in SHARDS.size():
		if not progress.collected(i) and _flat_distance(player.position, SHARDS[i]) < 1.22:
			if progress.collect(i):
				hud.hint = "Shard recovered. Return to the relay." if progress.cargo == Progress.CAPACITY else "Shard recovered. Keep exploring."
				hud.flash = 1.6
				_refresh()
				_save()
			elif progress.cargo == Progress.CAPACITY:
				hud.hint = "Cargo full. Return to the amber relay pad."
	if _flat_distance(player.position, Vector3.ZERO) < 2.2 and progress.cargo > 0:
		var prior_stage := progress.stage()
		var delivered_now := progress.deposit()
		hud.hint = "Delivered %d shard%s." % [delivered_now, "" if delivered_now == 1 else "s"]
		if progress.complete():
			hud.hint = "All shards delivered. RELAY ONLINE!"
		elif progress.stage() > prior_stage:
			hud.hint = "Relay upgraded. Recover more shards."
		hud.flash = 2.2
		_refresh()
		_save()

func _refresh() -> void:
	for i in shard_roots.size():
		shard_roots[i].visible = not progress.collected(i)
	for i in relay_parts.size():
		relay_parts[i].visible = i < progress.stage()
	beacon.visible = progress.stage() < 3
	beacon_light.visible = progress.complete()
	hud.cargo = progress.cargo
	hud.delivered = progress.delivered
	hud.stages = progress.stage()
	hud.map_mask = progress.collected_mask

func _reset() -> void:
	progress.reset()
	player.position = START
	player.velocity = Vector3.ZERO
	hud.hint = "New expedition. Collect glowing shards."
	_refresh()
	_save()

func _save() -> void:
	if test_mode:
		return
	if not progress.save_to(SAVE_PATH):
		push_warning("Unable to save expedition.")

func _load() -> void:
	if test_mode or not FileAccess.file_exists(SAVE_PATH):
		return
	if not progress.load_from(SAVE_PATH):
		push_warning("Corrupt expedition save ignored.")
