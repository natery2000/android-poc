extends CharacterBody3D
const ART=preload("res://scripts/sculpt.gd")
const GEO = preload("res://scripts/geometry.gd")
var visual: Node3D
var sword: Node3D
var staff:Node3D
var legs: Array[Node3D] = []
var move_input := Vector2.ZERO
var move_speed := 6.4
var aim := Vector3(0,0,-1)
var dash_time := 0.0
var dash_dir := Vector3.ZERO
var swing := 0.0
var walk_clock := 0.0
var respawn_pos:=Vector3(0,0.15,13)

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
	var steel:=GEO.material(Color("#797c78"),0,0.30)
	var edge:=GEO.material(Color("#a19e90"),0,0.25)
	var shadow:=GEO.material(Color("#30332f"))
	var leather:=GEO.material(Color("#554133"))
	var bronze:=GEO.material(Color("#8f7450"),0,0.35)
	var cloth:=GEO.material(Color("#513b34"))
	# Long mail coat, angular breastplate, nasal helm and wind-worn cloak.
	GEO.cylinder(visual,0.26,0.76,shadow,Vector3(0,1.02,0),9,0.39)
	GEO.profile_mesh(visual,[Vector2(0.27,0),Vector2(0.27,0.08),Vector2(0.38,0.31),Vector2(0.34,0.52),Vector2(0.19,0.59),Vector2(0.0,0.59)],steel,Vector3(0,0.82,0),14,0.72)
	GEO.box(visual,Vector3(0.12,0.48,0.055),edge,Vector3(0,1.11,-0.32))
	for side in [-1.0,1.0]:
		var plate:=GEO.box(visual,Vector3(0.26,0.24,0.46),steel,Vector3(side*0.34,1.29,0))
		plate.rotation.z=side*0.20
		var shoulder:=GEO.box(visual,Vector3(0.25,0.09,0.46),edge,Vector3(side*0.35,1.39,0))
		shoulder.rotation.z=side*0.20
		var arm:=GEO.cylinder(visual,0.10,0.52,shadow,Vector3(side*0.44,0.98,0),7,0.14)
		arm.rotation.z=side*0.13
		GEO.box(visual,Vector3(0.21,0.32,0.23),steel,Vector3(side*0.47,0.87,-0.025))
		var leg:=Node3D.new()
		leg.position=Vector3(side*0.16,0.63,0)
		visual.add_child(leg)
		GEO.cylinder(leg,0.11,0.47,shadow,Vector3(0,-0.22,0),7,0.14)
		GEO.box(leg,Vector3(0.18,0.29,0.22),steel,Vector3(0,-0.29,-0.04))
		GEO.box(leg,Vector3(0.22,0.18,0.34),leather,Vector3(0,-0.49,-0.05))
		legs.append(leg)
	GEO.box(visual,Vector3(0.57,0.11,0.47),leather,Vector3(0,0.69,0))
	GEO.box(visual,Vector3(0.14,0.13,0.07),bronze,Vector3(0,0.69,-0.25))
	GEO.profile_mesh(visual,[Vector2(0.20,0),Vector2(0.235,0.08),Vector2(0.23,0.28),Vector2(0.18,0.38),Vector2(0.06,0.46),Vector2(0,0.48)],steel,Vector3(0,1.40,0),14,0.91)
	GEO.box(visual,Vector3(0.34,0.055,0.07),shadow,Vector3(0,1.62,-0.215))
	GEO.box(visual,Vector3(0.055,0.29,0.08),edge,Vector3(0,1.64,-0.239))
	ART.cloak(visual,cloth,Vector3(0,0.84,0.30),0.83,1.22,0.34)
	# Folded shoulder mantlet and articulated armor bands make the silhouette legible.
	for side in [-1.0,1.0]:
		GEO.profile_mesh(visual,[Vector2(0.17,0),Vector2(0.23,0.10),Vector2(0.20,0.19),Vector2(0.055,0.26),Vector2(0,0.27)],steel,Vector3(side*0.36,1.31,0),10,1.20)
		for band in 3:
			GEO.box(visual,Vector3(0.25,0.057,0.30),edge,Vector3(side*0.46,0.80+band*0.10,0.0)).rotation.z=side*0.08
		GEO.cylinder(visual,0.045,0.055,bronze,Vector3(side*0.30,1.34,0.25),6)
		GEO.box(visual,Vector3(0.055,0.56,0.055),leather,Vector3(side*0.20,1.06,0.26)).rotation.z=side*0.24
	# Helm central ridge and rear neck plates; viewed from above and behind.
	GEO.profile_mesh(visual,[Vector2(0.23,0),Vector2(0.20,0.13),Vector2(0.12,0.23)],edge,Vector3(0,1.40,0.025),14,0.90)
	GEO.box(visual,Vector3(0.052,0.17,0.40),edge,Vector3(0,1.84,0.015))
	GEO.box(visual,Vector3(0.22,0.25,0.17),leather,Vector3(-0.24,0.65,0.20))
	sword=Node3D.new()
	sword.position=Vector3(0.51,0.88,-0.09)
	visual.add_child(sword)
	ART.blade(sword,Vector3(0,0,-0.13),1.12,0.09,steel,edge)
	GEO.box(sword,Vector3(0.37,0.075,0.09),bronze,Vector3(0,0,-0.09))
	GEO.box(sword,Vector3(0.10,0.09,0.23),leather,Vector3(0,0,0.07))
	GEO.cylinder(sword,0.08,0.075,bronze,Vector3(0,0,0.21),6).rotation.x=PI/2

	# A visible caster staff for spell bases; the melee version remains distinct.
	staff=Node3D.new(); visual.add_child(staff); staff.position=Vector3(0.51,0.88,-0.09)
	GEO.cylinder(staff,0.052,1.90,leather,Vector3(0,0.10,0),9)
	for h in [-0.52,0.52,0.91]: GEO.cylinder(staff,0.075,0.12,bronze,Vector3(0,h,0),10)
	GEO.profile_mesh(staff,[Vector2(0.06,0),Vector2(0.14,0.13),Vector2(0.08,0.30),Vector2(0,0.39)],GEO.material(Color("#9ec9d5"),0.7),Vector3(0,1.05,0),10)
	for h in [0.77,0.89,1.01]:
		GEO.box(visual,Vector3(0.37,0.035,0.025),bronze,Vector3(0,h,-0.24))
	staff.hide()
	GEO.batch_visuals(visual)
	GEO.batch_visuals(staff)
	GEO.batch_visuals(sword)
	for leg in legs: GEO.batch_visuals(leg)

func set_caster_weapon(caster:bool)->void:
	if is_instance_valid(staff): staff.visible=caster; sword.visible=not caster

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
		if is_instance_valid(staff): staff.rotation.z=sin(swing/0.29*PI)*0.4
	walk_clock+=delta*10.0
	for i in legs.size():
		legs[i].rotation.x=sin(walk_clock+i*PI)*minf(Vector2(velocity.x,velocity.z).length()/move_speed,1.0)*0.37
	if position.y < -3:
		position=respawn_pos
		velocity=Vector3.ZERO
