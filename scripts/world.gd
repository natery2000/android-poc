extends Node3D
const GEO = preload("res://scripts/geometry.gd")
const START := Vector3(0, 0.15, 13.0)
const GATE := Vector3(0, 0.12, -17.0)
const HALF_X := 22.0
const HALF_Z := 20.0
var gate: Node3D
var gate_label: Label3D
var gate_material: StandardMaterial3D
var spawn_plan: Array[Dictionary] = []
var mats := {}

func build(seed_value: int, depth: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + depth * 3907
	mats = {
		"earth":GEO.material(Color("#3d4a50")),
		"stone":GEO.material(Color("#4d565d")),
		"dark":GEO.material(Color("#28363e")),
		"edge":GEO.material(Color("#7a807c")),
		"bronze":GEO.material(Color("#967b52"),0,0.4),
		"amber":GEO.material(Color("#db9a55"),0.85),
		"teal":GEO.material(Color("#61cab1"),0.65),
	}
	GEO.box(self,Vector3(90,0.6,80),mats.dark,Vector3(0,-0.68,0))
	GEO.box(self,Vector3(HALF_X*2,0.45,HALF_Z*2),mats.earth,Vector3(0,-0.225,0),true)
	_build_paving(rng)
	# Retaining walls, ruined buttresses, archways, and varied masonry.
	for z in [-HALF_Z+0.2,HALF_Z-0.2]:
		GEO.box(self,Vector3(HALF_X*2,0.8,0.7),mats.dark,Vector3(0,0.4,z),true)
		for x in range(-20,21,5):
			_pillar(Vector3(x,0,z),rng.randf_range(1.0,2.7))
	for x in [-HALF_X+0.2,HALF_X-0.2]:
		GEO.box(self,Vector3(0.7,0.8,HALF_Z*2),mats.dark,Vector3(x,0.4,0),true)
		for z in range(-18,19,6):
			_pillar(Vector3(x,0,z),rng.randf_range(1.15,3.5))
	for loc in [Vector3(-13,0,-7),Vector3(12,0,-6),Vector3(-14,0,8),Vector3(13,0,10)]:
		_ruin(loc,rng)
	for i in 24:
		var a := TAU * i / 24.0 + rng.randf_range(-0.1,0.1)
		var pos := Vector3(cos(a)*rng.randf_range(23,27),0,sin(a)*rng.randf_range(21,25))
		var height := rng.randf_range(1.1,3.5)
		var rock := GEO.cylinder(self,rng.randf_range(1.1,2.7),height,mats.dark,pos+Vector3(0,height/2,0),5,rng.randf_range(0.4,1.0))
		rock.rotation.y = a
		rock.rotation.z = rng.randf_range(-0.2,0.2)
	# Four glowing waystones and crumbling ritual pillars.
	for pos in [Vector3(-5,0,8),Vector3(5,0,8),Vector3(-5,0,-8),Vector3(5,0,-8)]:
		_torch(pos)
	_build_gate()
	# Seeded encounter layout. The opening pack is deliberately within sight.
	spawn_plan = [{"pos":Vector3(0,0.08,8.0),"kind":"stalker"},{"pos":Vector3(3.7,0.08,6.8),"kind":"stalker"},{"pos":Vector3(-4.4,0.08,6),"kind":"caster"}]
	var bases := [Vector3(-10,0,4),Vector3(11,0,4),Vector3(-12,0,-4),Vector3(10,0,-4),Vector3(-7,0,-12),Vector3(8,0,-11),Vector3(0,0,-7)]
	for i in bases.size():
		var amount := 2 + (1 if depth > 2 and i%2 == 0 else 0)
		for j in amount:
			var offset := Vector3(rng.randf_range(-2.3,2.3),0.08,rng.randf_range(-2.0,2.0))
			spawn_plan.append({"pos":bases[i]+offset,"kind":"caster" if (i+j)%4 == 0 else "stalker"})
	# Zone guardian.
	spawn_plan.append({"pos":Vector3(0,0.08,-13),"kind":"guardian"})

func _build_paving(rng: RandomNumberGenerator) -> void:
	var shape := BoxMesh.new()
	shape.size = Vector3(1.18,0.07,1.18)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = shape
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for x in range(-17,18):
		for z in range(-15,16):
			if (absi(x)<=3 or absi(z)<=2 or rng.randf()<0.14) and rng.randf()>0.09:
				var scale := rng.randf_range(0.86,1.02)
				var basis := Basis(Vector3.UP,rng.randf_range(-0.055,0.055)).scaled(Vector3(scale,1,scale))
				transforms.append(Transform3D(basis,Vector3(x*1.24,0.045,z*1.24)))
				var tone := rng.randf_range(0.82,1.12)
				colors.append(Color(0.31*tone,0.36*tone,0.39*tone))
	mesh.instance_count = transforms.size()
	for i in transforms.size():
		mesh.set_instance_transform(i,transforms[i])
		mesh.set_instance_color(i,colors[i])
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var stones := MultiMeshInstance3D.new()
	stones.multimesh = mesh
	stones.material_override = material
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stones)

func _pillar(pos: Vector3,height: float) -> void:
	GEO.box(self,Vector3(1.38,0.24,1.38),mats.edge,pos+Vector3(0,0.12,0))
	GEO.box(self,Vector3(1.02,height,1.02),mats.stone,pos+Vector3(0,height/2+0.24,0))
	GEO.box(self,Vector3(1.3,0.22,1.3),mats.edge,pos+Vector3(0,height+0.35,0))
	if height>2.0:
		GEO.box(self,Vector3(0.68,0.32,0.68),mats.bronze,pos+Vector3(0,height+0.6,0))

func _ruin(pos: Vector3,rng: RandomNumberGenerator) -> void:
	_pillar(pos+Vector3(-1.5,0,0),rng.randf_range(2.0,3.0))
	_pillar(pos+Vector3(1.5,0,0),rng.randf_range(0.9,2.1))
	for i in 5:
		var item:=GEO.box(self,Vector3(rng.randf_range(0.6,1.3),rng.randf_range(0.2,0.5),rng.randf_range(0.5,1.1)),mats.dark,pos+Vector3(rng.randf_range(-2.4,2.4),0.2,rng.randf_range(-1.6,1.6)))
		item.rotation.y = rng.randf_range(-PI,PI)

func _torch(pos: Vector3) -> void:
	GEO.cylinder(self,0.33,0.14,mats.edge,pos+Vector3(0,0.07,0),8)
	GEO.cylinder(self,0.19,1.0,mats.bronze,pos+Vector3(0,0.65,0),8,0.10)
	GEO.cylinder(self,0.29,0.19,mats.dark,pos+Vector3(0,1.24,0),8)
	GEO.sphere(self,0.20,mats.amber,pos+Vector3(0,1.45,0))

func _build_gate() -> void:
	gate = Node3D.new()
	gate.position = GATE
	add_child(gate)
	GEO.cylinder(gate,2.05,0.14,mats.dark,Vector3.ZERO,12)
	gate_material=GEO.material(Color("#745547"),0.25)
	var ring:=TorusMesh.new()
	ring.inner_radius=1.65
	ring.outer_radius=1.88
	ring.rings=32
	ring.ring_segments=6
	GEO.instance(gate,ring,gate_material,Vector3(0,0.14,0))
	for side in [-1.0,1.0]:
		GEO.box(gate,Vector3(0.8,2.6,0.8),mats.stone,Vector3(side*1.48,1.3,-0.5))
		GEO.box(gate,Vector3(1.1,0.24,1.1),mats.edge,Vector3(side*1.48,2.65,-0.5))
	GEO.box(gate,Vector3(3.9,0.45,0.82),mats.edge,Vector3(0,2.88,-0.5))
	GEO.box(gate,Vector3(0.3,0.55,0.22),gate_material,Vector3(0,2.9,0.02))
	gate_label=Label3D.new()
	gate_label.text="SEALED"
	gate_label.position=Vector3(0,3.4,0)
	gate_label.font_size=32
	gate_label.pixel_size=0.014
	gate_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	gate_label.modulate=Color("#e6b68c")
	gate.add_child(gate_label)

func unlock_gate() -> void:
	gate_material.albedo_color=Color("#6ce4bd")
	gate_material.emission=Color("#6ce4bd")
	gate_material.emission_energy_multiplier=0.85
	gate_label.text="DESCEND"
	gate_label.modulate=Color("#aaffdf")
