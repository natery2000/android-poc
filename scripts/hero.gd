extends CharacterBody3D
const ART=preload("res://scripts/sculpt.gd")
const GEO=preload("res://scripts/geometry.gd")
const IRON=preload("res://art/iron.webp")
var visual:Node3D
var torso:Node3D
var cloak:Node3D
var sword:Node3D
var staff:Node3D
var legs:Array[Node3D]=[]
var shins:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var move_input:=Vector2.ZERO
var move_speed:=6.4
var aim:=Vector3(0,0,-1)
var dash_time:=0.0
var dash_dir:=Vector3.ZERO
var swing:=0.0
var walk_clock:=0.0
var respawn_pos:=Vector3(0,0.15,13)
var caster:=false

func _ready()->void:
	collision_layer=4; collision_mask=1
	var collision:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.43;capsule.height=1.6
	collision.shape=capsule;collision.position.y=0.83;add_child(collision)
	visual=Node3D.new();add_child(visual)
	torso=Node3D.new();visual.add_child(torso)
	var steel:=GEO.textured(Color("#e0ded4"),IRON,1.2,0.36); steel.roughness=0.48
	var edge:=GEO.material(Color("#9a978a"),0,0.48);edge.roughness=0.43
	var mail:=GEO.textured(Color("#77766e"),IRON,3.8,0.18)
	var leather:=GEO.material(Color("#382b20"));var tan:=GEO.material(Color("#70513a"))
	var bronze:=GEO.material(Color("#a1854e"),0,0.43)
	var cloth:=GEO.material(Color("#472823")); var fold:=GEO.material(Color("#2e1f1d"))
	var liner:=GEO.material(Color("#1c1c1b"))
	# Tapered waist, broad anatomical chest, individual overlapping plate sections.
	var breast:=[Vector2(0.25,0),Vector2(0.27,0.10),Vector2(0.35,0.32),Vector2(0.37,0.49),Vector2(0.32,0.64),Vector2(0.18,0.73),Vector2(0.12,0.74)]
	GEO.profile_mesh(torso,breast,steel,Vector3(0,0.83,0),24,0.73)
	GEO.profile_mesh(torso,[Vector2(0.28,0),Vector2(0.29,0.12),Vector2(0.31,0.29),Vector2(0.27,0.42)],mail,Vector3(0,0.60,0),20,0.79)
	for i in 4:
		GEO.profile_mesh(torso,[Vector2(0.28+0.015*i,0),Vector2(0.31+0.012*i,0.05),Vector2(0.30+0.01*i,0.13)],steel,Vector3(0,0.78+i*0.073,0),18,0.79)
	# Split faulds and buckled padded belt.
	GEO.profile_mesh(torso,[Vector2(0.295,0),Vector2(0.315,0.10),Vector2(0.30,0.14)],leather,Vector3(0,0.77,0),22,0.77)
	GEO.rounded_block(torso,Vector3(0.16,0.12,0.04),bronze,Vector3(0,0.82,-0.247))
	GEO.box(torso,Vector3(0.09,0.065,0.06),liner,Vector3(0,0.82,-0.273))
	for side in [-1.0,1.0]:
		var fauld:=GEO.profile_mesh(torso,[Vector2(0.17,0),Vector2(0.21,0.09),Vector2(0.18,0.37)],steel,Vector3(side*0.19,0.46,0.00),16,1.23)
		fauld.rotation.z=side*0.12
		for i in 3:
			GEO.box(torso,Vector3(0.23,0.027,0.05),edge,Vector3(side*0.17,0.55+i*0.09,-0.245))
		var strap:=GEO.box(torso,Vector3(0.055,0.51,0.035),tan,Vector3(side*0.16,1.22,-0.249));strap.rotation.z=-side*0.26
		GEO.sphere(torso,0.045,bronze,Vector3(side*0.27,1.48,-0.17))
	# High gorget, bascinet with distinctive pointed visor and fine rivets.
	GEO.profile_mesh(torso,[Vector2(0.20,0),Vector2(0.22,0.075),Vector2(0.17,0.18)],edge,Vector3(0,1.46,0),24,0.92)
	GEO.profile_mesh(torso,[Vector2(0.17,0),Vector2(0.215,0.065),Vector2(0.226,0.20),Vector2(0.218,0.29),Vector2(0.180,0.39),Vector2(0.125,0.47),Vector2(0.058,0.51),Vector2(0.006,0.53)],steel,Vector3(0,1.56,0),36,0.94)
	GEO.profile_mesh(torso,[Vector2(0.20,0),Vector2(0.234,0.05),Vector2(0.224,0.125)],edge,Vector3(0,1.65,0),24,1.05)
	GEO.box(torso,Vector3(0.34,0.032,0.042),liner,Vector3(0,1.79,-0.223))
	var visor:=GEO.profile_mesh(torso,[Vector2(0.075,0),Vector2(0.205,0.13),Vector2(0.165,0.29)],steel,Vector3(0,1.55,-0.09),18,0.9)
	visor.rotation.x=-0.12
	for i in 5:
		GEO.box(torso,Vector3(0.021,0.043,0.021),liner,Vector3((i-2)*0.055,1.685,-0.275))
	for side in [-1.0,1.0]:
		for i in 3: GEO.sphere(torso,0.022,bronze,Vector3(side*0.194,1.67+i*0.075,-0.04))
	# Articulated sleeves, vambrace, knees, sabatons, sword hand.
	for side in [-1.0,1.0]:
		var arm:=Node3D.new();arm.position=Vector3(side*0.36,1.46,0);torso.add_child(arm);arms.append(arm)
		GEO.profile_mesh(arm,[Vector2(0.09,0),Vector2(0.23,0.05),Vector2(0.24,0.17),Vector2(0.12,0.25),Vector2(0.02,0.29)],steel,Vector3(side*0.04,-0.09,0),20,1.12)
		for plate in 3:
			GEO.profile_mesh(arm,[Vector2(0.165,0),Vector2(0.19,0.065),Vector2(0.14,0.13)],edge,Vector3(side*0.07,-0.19-plate*0.083,0),16,1.20)
		GEO.profile_mesh(arm,[Vector2(0.103,0),Vector2(0.135,0.13),Vector2(0.105,0.28)],steel,Vector3(side*0.10,-0.58,-0.015),18,0.9)
		GEO.sphere(arm,0.12,mail,Vector3(side*0.09,-0.32,0))
		GEO.sphere(arm,0.088,leather,Vector3(side*0.11,-0.62,-0.03))
		for i in 3: GEO.rounded_block(arm,Vector3(0.16,0.025,0.12),edge,Vector3(side*0.11,-0.58-i*0.032,-0.05))
		var leg:=Node3D.new();leg.position=Vector3(side*0.15,0.68,0);visual.add_child(leg);legs.append(leg)
		GEO.profile_mesh(leg,[Vector2(0.10,0),Vector2(0.14,0.09),Vector2(0.145,0.29),Vector2(0.13,0.39)],steel,Vector3(0,-0.38,0),18,0.88)
		var shin:=Node3D.new();leg.add_child(shin);shin.position=Vector3(0,-0.37,0);shins.append(shin)
		GEO.sphere(shin,0.13,steel,Vector3(0,0,-0.04))
		GEO.profile_mesh(shin,[Vector2(0.085,0),Vector2(0.106,0.10),Vector2(0.115,0.25),Vector2(0.12,0.34)],steel,Vector3(0,-0.32,0),18,0.89)
		GEO.box(shin,Vector3(0.025,0.28,0.035),edge,Vector3(0,-0.17,-0.108))
		GEO.profile_mesh(shin,[Vector2(0.13,0),Vector2(0.137,0.06),Vector2(0.09,0.15)],leather,Vector3(0,-0.32,-0.063),18,1.6)
		for i in 4: GEO.rounded_block(shin,Vector3(0.205,0.032,0.06),edge,Vector3(0,-0.27,-0.21+i*0.045))
		GEO.batch_visuals(arm);GEO.batch_visuals(leg);GEO.batch_visuals(shin)
	arms[0].rotation.z=-0.12;arms[1].rotation.z=0.12
	# A real cloth silhouette composed of draped facets, separately posed.
	cloak=Node3D.new();torso.add_child(cloak);cloak.position=Vector3(0,1.49,0.17)
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 10:
		for x in 14:
			for pair in [[x,y],[x+1,y],[x+1,y+1],[x,y],[x+1,y+1],[x,y+1]]:
				var u:=float(pair[0])/14.0;var v:=float(pair[1])/10.0
				var wide:=lerpf(0.31,0.59,v)
				var px:=(u*2.0-1.0)*wide
				var pz:=0.07+0.17*v+0.085*sin(u*TAU*4.0)*(0.35+v)+0.12*pow(absf(u*2-1),2)
				surf.set_uv(Vector2(u,v));surf.set_color(Color(0.78+0.20*sin(u*TAU*4),0.63+0.16*sin(u*TAU*4),0.61+0.13*sin(u*TAU*4)))
				surf.add_vertex(Vector3(px,-v*1.34+0.06*sin(u*TAU*2.0)*v*v,pz))
	surf.generate_normals();cloth.cull_mode=BaseMaterial3D.CULL_DISABLED;cloth.vertex_color_use_as_albedo=true
	GEO.instance(cloak,surf.commit(),cloth,Vector3.ZERO)
	# Mantle clasp and cloth emblem at the upper back (not neon).
	for side in [-1.0,1.0]:
		GEO.box(torso,Vector3(0.09,0.25,0.075),fold,Vector3(side*0.24,1.41,0.21)).rotation.z=-side*0.32
		GEO.sphere(torso,0.046,bronze,Vector3(side*0.25,1.49,0.25))
	GEO.box(cloak,Vector3(0.051,0.29,0.016),bronze,Vector3(0,-0.27,0.18))
	GEO.box(cloak,Vector3(0.18,0.04,0.016),bronze,Vector3(0,-0.26,0.18))
	# Weapons carried by the right hand. Their geometry tracks the arm during casts.
	sword=Node3D.new();arms[1].add_child(sword);sword.position=Vector3(0.11,-0.62,-0.09)
	ART.blade(sword,Vector3(0,0,-0.14),1.34,0.078,steel,edge)
	GEO.box(sword,Vector3(0.36,0.055,0.10),bronze,Vector3(0,0,-0.10))
	GEO.cylinder(sword,0.052,0.22,leather,Vector3(0,0,0.08),12).rotation.x=PI/2
	GEO.sphere(sword,0.073,bronze,Vector3(0,0,0.22))
	staff=Node3D.new();arms[1].add_child(staff);staff.position=sword.position
	GEO.cylinder(staff,0.042,1.92,tan,Vector3(0,0.17,0),14)
	for h in [-0.54,-0.39,0.20,0.78,0.96]: GEO.cylinder(staff,0.068,0.075,bronze,Vector3(0,h,0),14)
	GEO.profile_mesh(staff,[Vector2(0.044,0),Vector2(0.19,0.15),Vector2(0.12,0.36),Vector2(0.045,0.43)],steel,Vector3(0,0.99,0),16)
	var gem:=GEO.material(Color("#c3d6d9"),0.6)
	GEO.profile_mesh(staff,[Vector2(0,0),Vector2(0.095,0.08),Vector2(0.078,0.22),Vector2(0,0.37)],gem,Vector3(0,1.15,0),10)
	GEO.batch_visuals(sword);GEO.batch_visuals(staff);GEO.batch_visuals(torso);GEO.batch_visuals(cloak);staff.hide()

func set_caster_weapon(value:bool)->void:
	caster=value
	if is_instance_valid(staff): staff.visible=caster;sword.visible=not caster

func face(dir:Vector3)->void:
	if dir.length_squared()>0.001:
		aim=Vector3(dir.x,0,dir.z).normalized()
		visual.rotation.y=atan2(-aim.x,-aim.z)

func strike(dir:Vector3)->void:
	face(dir);swing=0.29

func begin_dash(dir:Vector3)->void:
	dash_dir=dir.normalized();dash_time=0.18;face(dir)

func _physics_process(delta:float)->void:
	var direction:=Vector3(move_input.x,0,move_input.y).limit_length()
	if dash_time>0:
		dash_time=maxf(0,dash_time-delta);velocity.x=dash_dir.x*23;velocity.z=dash_dir.z*23
	else:
		velocity.x=move_toward(velocity.x,direction.x*move_speed,delta*38)
		velocity.z=move_toward(velocity.z,direction.z*move_speed,delta*38)
		if direction.length_squared()>0.01 and swing<=0: face(direction)
	velocity.y=-0.5 if is_on_floor() else maxf(velocity.y-delta*25,-20)
	move_and_slide();swing=maxf(0,swing-delta)
	var pace:=minf(Vector2(velocity.x,velocity.z).length()/move_speed,1.0)
	walk_clock+=delta*(4+8*pace)
	var attack:=sin(swing/0.29*PI)
	torso.position.y=0.035*absf(sin(walk_clock))*pace+sin(walk_clock*0.35)*0.009
	torso.rotation.x=-0.10*pace
	torso.rotation.y=sin(walk_clock)*pace*0.10+attack*(0.14 if caster else 0.35)
	cloak.rotation.x=-pace*0.27-attack*0.13;cloak.rotation.z=sin(walk_clock*0.7)*pace*0.06
	for i in legs.size():
		var cycle:=sin(walk_clock+i*PI)
		legs[i].rotation.x=cycle*pace*0.48
		shins[i].rotation.x=maxf(0,-cycle)*pace*0.62
		arms[i].rotation.x=-cycle*pace*0.35-attack*(0.40 if i==0 else 1.30)
	arms[1].rotation.y=attack*(0.40 if caster else 1.65)
	if position.y < -3: position=respawn_pos;velocity=Vector3.ZERO
