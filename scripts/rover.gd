extends CharacterBody3D

const GEO = preload("res://scripts/geometry.gd")
const SPEED := 6.3
var visual: Node3D
var move_input := Vector2.ZERO

func _ready() -> void:
	var bounds := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.46
	shape.height = 1.0
	bounds.shape = shape
	bounds.position.y = 0.52
	add_child(bounds)
	visual = Node3D.new()
	add_child(visual)
	var body := GEO.material(Color("#d0e3df"), 0.0, 0.35)
	var dark := GEO.material(Color("#172d36"))
	var teal := GEO.material(Color("#4ef3d1"), 1.0)
	var brass := GEO.material(Color("#e7a467"), 0.0, 0.45)
	GEO.box(visual, Vector3(0.88, 0.36, 1.25), dark, Vector3(0, 0.34, 0))
	GEO.box(visual, Vector3(0.72, 0.42, 0.86), body, Vector3(0, 0.62, 0.08))
	GEO.box(visual, Vector3(0.57, 0.22, 0.38), teal, Vector3(0, 0.73, -0.33))
	GEO.box(visual, Vector3(0.82, 0.18, 0.18), brass, Vector3(0, 0.39, -0.68))
	for x in [-0.54, 0.54]:
		for z in [-0.43, 0.43]:
			var wheel := GEO.cylinder(visual, 0.27, 0.23, dark, Vector3(x, 0.29, z), 10)
			wheel.rotation.z = PI / 2.0
			var hub := GEO.cylinder(visual, 0.12, 0.25, brass, Vector3(x, 0.29, z), 10)
			hub.rotation.z = PI / 2.0
	GEO.cylinder(visual, 0.045, 0.55, dark, Vector3(0.22, 1.04, 0.33))
	GEO.sphere(visual, 0.10, teal, Vector3(0.22, 1.36, 0.33))

func _physics_process(delta: float) -> void:
	var input := move_input.limit_length()
	var direction := Vector3(input.x, 0, input.y)
	velocity.x = move_toward(velocity.x, direction.x * SPEED, delta * 31.0)
	velocity.z = move_toward(velocity.z, direction.z * SPEED, delta * 31.0)
	velocity.y = -0.5 if is_on_floor() else maxf(velocity.y - 20.0 * delta, -25.0)
	move_and_slide()
	if direction.length_squared() > 0.01:
		var heading := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-delta * 13.0))
	if position.y < -3.0:
		position = Vector3(0, 0.2, 4)
		velocity = Vector3.ZERO
