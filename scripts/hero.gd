extends CharacterBody3D
const GEO = preload("res://scripts/geometry.gd")
var visual: Node3D
var sword: Node3D
var legs: Array[Node3D] = []
var move_input := Vector2.ZERO
var move_speed := 6.4
var aim := Vector3(0,0,-1)
var dash_time := 0.0
var dash_dir := Vector3.ZERO
var swing := 0.0
var walk_clock := 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var collision:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.43
	capsule.height=1.6
	collision.shape=capsule
	collision.position.y=0.83
	add_child(collision)
	visual=Node3D.new()
	add_child(visual)
	var steel:=GEO.material(Color("#a4a9a6"),0,0.35)
	var shadow:=GEO.material(Color("#28323c"))
	var leather:=GEO.material(Color("#6a4e3f"))
	var gold:=GEO.material(Color("#caac72"),0,0.5)
	var glow:=GEO.material(Color("#eac386"),0.35)
	# Segmented armor and a tapered cloak silhouette.
	GEO.cylinder(visual,0.34,0.69,steel,Vector3(0,1.04,0),8,0.47)
	GEO.box(visual,Vector3(0.63,0.17,0.50),leather,Vector3(0,0.66,0))
	GEO.box(visual,Vector3(0.64,0.11,0.56),gold,Vector3(0,0.74,0))
	GEO.sphere(visual,0.28,steel,Vector3(0,1.59,0))
	GEO.box(visual,Vector3(0.43,0.13,0.16),shadow,Vector3(0,1.60,-0.24))
	GEO.box(visual,Vector3(0.08,0.36,0.12),gold,Vector3(0,1.65,-0.25))
	var cloak:=GEO.box(visual,Vector3(0.66,1.0,0.13),shadow,Vector3(0,0.88,0.32))
	cloak.rotation.x=-0.21
	for side in [-1.0,1.0]:
		GEO.sphere(visual,0.25,gold,Vector3(side*0.52,1.25,0))
		var arm:=GEO.cylinder(visual,0.14,0.53,steel,Vector3(side*0.59,0.96,0),8,0.19)
		arm.rotation.z=side*0.17
		var leg:=Node3D.new()
		leg.position=Vector3(side*0.20,0.58,0)
		visual.add_child(leg)
		GEO.cylinder(leg,0.13,0.43,shadow,Vector3(0,-0.22,0),8,0.18)
		GEO.box(leg,Vector3(0.27,0.23,0.38),steel,Vector3(0,-0.44,-0.06))
		legs.append(leg)
	sword=Node3D.new()
	sword.position=Vector3(0.68,0.88,-0.1)
	visual.add_child(sword)
	var blade:=GEO.box(sword,Vector3(0.15,0.12,0.94),steel,Vector3(0,0,-0.50))
	blade.rotation.y=-0.08
	GEO.box(sword,Vector3(0.38,0.10,0.12),gold,Vector3(0,0,-0.09))
	GEO.box(sword,Vector3(0.11,0.11,0.24),leather,Vector3(0,0,0.07))
	GEO.sphere(sword,0.095,glow,Vector3(0,0,0.19))

func face(dir: Vector3) -> void:
	if dir.length_squared()>0.001:
		aim=Vector3(dir.x,0,dir.z).normalized()
		visual.rotation.y=atan2(-aim.x,-aim.z)

func strike(dir: Vector3) -> void:
	face(dir)
	swing=0.29

func begin_dash(dir: Vector3) -> void:
	dash_dir=dir.normalized()
	dash_time=0.18
	face(dir)

func _physics_process(delta: float) -> void:
	var direction:=Vector3(move_input.x,0,move_input.y).limit_length()
	if dash_time>0.0:
		dash_time=maxf(0.0,dash_time-delta)
		velocity.x=dash_dir.x*23
		velocity.z=dash_dir.z*23
	else:
		velocity.x=move_toward(velocity.x,direction.x*move_speed,delta*38.0)
		velocity.z=move_toward(velocity.z,direction.z*move_speed,delta*38.0)
		if direction.length_squared()>0.01 and swing<=0:
			face(direction)
	velocity.y=-0.5 if is_on_floor() else maxf(velocity.y-delta*25,-20.0)
	move_and_slide()
	swing=maxf(0.0,swing-delta)
	if is_instance_valid(sword):
		sword.rotation.y=sin(swing/0.29*PI)*2.2
	walk_clock+=delta*10.0
	for i in legs.size():
		legs[i].rotation.x=sin(walk_clock+i*PI)*minf(Vector2(velocity.x,velocity.z).length()/move_speed,1.0)*0.37
	if position.y < -3:
		position=Vector3(0,0.15,13)
		velocity=Vector3.ZERO
