extends Node3D
const ART=preload("res://scripts/sculpt.gd")
const GEO = preload("res://scripts/geometry.gd")
const DUNGEONS=preload("res://scripts/models/dungeons.gd")
const STONE=preload("res://art/weathered-stone.png")
const EARTH=preload("res://art/soil.webp")
const MASONRY=preload("res://art/masonry.webp")
const SLATE=preload("res://art/slate.webp")
const IRON=preload("res://art/iron.webp")
const START := Vector3(0, 0.15, 13.0)
const GATE := Vector3(0, 0.12, -17.0)
const HALF_X := 22.0
const HALF_Z := 20.0
var gate: Node3D
var exit_barrier:StaticBody3D
var oath_marker:Node3D
var arena_mode:=false
var hideout_mode:=false
var hunt_markers:Array[Node3D]=[]
var event_markers:Dictionary={}
var fault_markers:Array[Node3D]=[]
var fault_channels:Array[Node3D]=[]
var geometry:=PackedVector2Array()
var interior_tiles:Dictionary={}
var wall_segments:Array[Dictionary]=[]
var gate_label: Label3D
var gate_material: StandardMaterial3D
var spawn_plan: Array[Dictionary] = []
var mats := {}
var layout:Dictionary={}
var tiles:Dictionary={}
var navigation:AStarGrid2D
var start_pos:=START
var gate_pos:=GATE
var zone_name:="The Broken Court"
var risk:Dictionary=DUNGEONS.route_def(0)
var required_kills:=18

func point_open(at:Vector3)->bool:
	if geometry.is_empty(): return tiles.is_empty() or tiles.has(DUNGEONS.tile_at(at))
	if interior_tiles.has(DUNGEONS.tile_at(at)): return true
	return Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),geometry)

func line_open(a:Vector3,b:Vector3)->bool:
	if geometry.is_empty(): return DUNGEONS.line_open(tiles,a,b)
	var cell:=DUNGEONS.tile_at(a)
	if cell==DUNGEONS.tile_at(b) and interior_tiles.has(cell): return true
	var count:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/0.40))
	for i in range(count+1):
		if not point_open(a.lerp(b,float(i)/count)): return false
	return true

func projectile_reflect(at:Vector3,motion:Vector3)->Vector3:
	if geometry.is_empty():
		var direction:=motion.normalized()
		var x_ok:=line_open(at,at+Vector3(motion.x,0,0))
		var z_ok:=line_open(at,at+Vector3(0,0,motion.z))
		if not x_ok or (x_ok and z_ok): direction.x=-direction.x
		if not z_ok or (x_ok and z_ok): direction.z=-direction.z
		return direction
	var start:=Vector2(at.x,at.z)
	var end:=start+Vector2(motion.x,motion.z)
	var closest:=INF
	var normal:=Vector2.ZERO
	for segment in wall_segments:
		var hit=Geometry2D.segment_intersects_segment(start,end,segment.a,segment.b)
		if hit==null: continue
		var dist:=start.distance_squared_to(hit)
		if dist<closest:
			closest=dist;normal=Vector2(segment.b-segment.a).normalized().orthogonal()
	var d:=Vector2(motion.x,motion.z).normalized()
	if normal==Vector2.ZERO: d=-d
	else: d=d.bounce(normal)
	return Vector3(d.x,0,d.y)

func safe_spawn(at:Vector3,center:Vector3)->Vector3:
	# Preserve directional warning positions as far as possible, while ensuring
	# the enemy capsule has clearance from the real contour.
	if geometry.is_empty(): return at
	for attempt in 9:
		var clear:=point_open(at)
		for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			if not point_open(at+dir*0.72): clear=false
		if clear: return at
		at=at.lerp(center,0.13)
	return center

func room_center(room:Vector2i)->Vector3:
	if arena_mode or hideout_mode: return Vector3.ZERO
	if layout.has("room_centers"):
		var p:Vector2=layout.room_centers[room]
		return Vector3(p.x,0.15,p.y)
	return DUNGEONS.world_pos(DUNGEONS.center(room))

func _nav_cell(at:Vector3)->Vector2i:
	var cell:=DUNGEONS.tile_at(at)
	if tiles.has(cell): return cell
	var best:=cell
	var dist:=INF
	for dx in range(-2,3):
		for dz in range(-2,3):
			var next:=cell+Vector2i(dx,dz)
			if not tiles.has(next): continue
			var p:=DUNGEONS.world_pos(next)
			var distance:=at.distance_squared_to(p)
			if distance<dist and line_open(at,p): best=next;dist=distance
	return best

func path_heading(a:Vector3,b:Vector3)->Vector3:
	if line_open(a,b): return Vector3(b.x-a.x,0,b.z-a.z).normalized()
	if navigation==null: return Vector3.ZERO
	var from:=_nav_cell(a)
	var to:=_nav_cell(b)
	if not tiles.has(from) or not tiles.has(to): return Vector3.ZERO
	var path:=navigation.get_id_path(from,to)
	if path.size()<2: return Vector3.ZERO
	# Pick the farthest nearby visible waypoint; no stair-stepping in a
	# diagonal corridor. Keep a tight navigation raster only for fallback.
	var waypoint:=DUNGEONS.world_pos(path[0])
	for i in range(1,mini(5,path.size())):
		var point:=DUNGEONS.world_pos(path[i])
		if not line_open(a,point): break
		waypoint=point
	return Vector3(waypoint.x-a.x,0,waypoint.z-a.z).normalized()

func build(seed_value: int, depth: int, route:int=0, expedition:int=0) -> void:
	if depth>1 or expedition>0:
		_build_dungeon(seed_value,depth,route,expedition)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + depth * 3907
	mats = {
		"earth":GEO.textured(Color("#695e4e"),EARTH,18),
		"stone":GEO.textured(Color("#706961"),STONE,2),
		"dark":GEO.textured(Color("#47433c"),STONE,3),
		"edge":GEO.textured(Color("#898176"),STONE,1),
		"bronze":GEO.material(Color("#756047"),0,0.35),
		"iron":GEO.textured(Color("#a9a39a"),IRON,1,0.45),
		"wood":GEO.textured(Color("#554133"),EARTH,1),
		"banner":GEO.material(Color("#663931")),
		"flame":GEO.material(Color("#ee7437"),1.0),
		"amber":GEO.material(Color("#edb766"),1.0),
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
	_add_set_dressing(rng)
	_build_gate()
	# The entrance court begins clear. First foes are beyond the shelter.
	spawn_plan = []
	var bases := [Vector3(-10,0,1),Vector3(11,0,1),Vector3(-12,0,-4),Vector3(10,0,-4),Vector3(-7,0,-12),Vector3(8,0,-11),Vector3(0,0,-7),Vector3(0,0,1)]
	for i in bases.size():
		var amount := 2 + (1 if depth > 2 and i%2 == 0 else 0)
		for j in amount:
			var offset := Vector3(rng.randf_range(-2.3,2.3),0.08,rng.randf_range(-2.0,2.0))
			spawn_plan.append({"pos":bases[i]+offset,"kind":"caster" if (i+j)%4 == 0 else "stalker"})
	# Zone guardian.
	spawn_plan.append({"pos":Vector3(0,0.08,-13),"kind":"guardian"})
	required_kills=spawn_plan.size()
	GEO.batch_visuals(self)

func _build_paving(rng:RandomNumberGenerator)->void:
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=GEO.flagstone_mesh()
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	for z in range(-20,21):
		for x in range(-16,17):
			var offset:=0.66 if z%2!=0 else 0.0
			var pos:=Vector3(x*1.35+offset,0.012,z*0.92)
			var arterial:=absf(pos.x)<4.5 or absf(pos.z)<2.8
			if (arterial or rng.randf()<0.21) and rng.randf()>(0.05 if arterial else 0.35):
				var scale:=Vector3(rng.randf_range(1.12,1.31),rng.randf_range(0.65,1.25),rng.randf_range(0.74,0.89))
				var basis:=Basis(Vector3.UP,rng.randf_range(-0.065,0.065)).scaled(scale)
				transforms.append(Transform3D(basis,pos+Vector3(rng.randf_range(-0.045,0.045),0,rng.randf_range(-0.04,0.04))))
				var tone:=rng.randf_range(0.75,1.10)
				colors.append(Color(0.55*tone,0.52*tone,0.46*tone))
	mesh.instance_count=transforms.size()
	for i in transforms.size():
		mesh.set_instance_transform(i,transforms[i])
		mesh.set_instance_color(i,colors[i])
	var mat:=GEO.textured(Color.WHITE,STONE)
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var stones:=MultiMeshInstance3D.new()
	stones.multimesh=mesh
	stones.material_override=mat
	stones.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stones)

func _pillar(pos:Vector3,height:float)->void:
	GEO.box(self,Vector3(1.32,0.22,1.32),mats.dark,pos+Vector3(0,0.11,0))
	GEO.box(self,Vector3(1.15,0.14,1.15),mats.edge,pos+Vector3(0,0.29,0))
	var courses:=maxi(2,roundi(height/0.43))
	var course_height:=height/courses
	for i in courses:
		var width:=1.0 if i%2==0 else 0.94
		var stone:=GEO.box(self,Vector3(width,course_height-0.027,width),mats.stone,pos+Vector3(0,0.36+course_height*(i+0.5),0))
		stone.rotation.y=0.025 if i%2==0 else -0.025
	if height>2.0:
		GEO.box(self,Vector3(1.22,0.19,1.22),mats.edge,pos+Vector3(0,height+0.40,0))
		GEO.box(self,Vector3(0.86,0.17,0.86),mats.dark,pos+Vector3(0,height+0.56,0))

func _ruin(pos: Vector3,rng: RandomNumberGenerator) -> void:
	_pillar(pos+Vector3(-1.5,0,0),rng.randf_range(2.0,3.0))
	_pillar(pos+Vector3(1.5,0,0),rng.randf_range(0.9,2.1))
	for i in 5:
		var item:=GEO.box(self,Vector3(rng.randf_range(0.6,1.3),rng.randf_range(0.2,0.5),rng.randf_range(0.5,1.1)),mats.dark,pos+Vector3(rng.randf_range(-2.4,2.4),0.2,rng.randf_range(-1.6,1.6)))
		item.rotation.y = rng.randf_range(-PI,PI)

func _torch(pos:Vector3)->void:
	GEO.cylinder(self,0.37,0.16,mats.dark,pos+Vector3(0,0.08,0),8)
	GEO.cylinder(self,0.10,1.14,mats.iron,pos+Vector3(0,0.68,0),7,0.07)
	GEO.cylinder(self,0.20,0.14,mats.iron,pos+Vector3(0,1.24,0),8,0.32)
	for i in 6:
		var angle:=TAU*float(i)/6
		var cage:=GEO.box(self,Vector3(0.05,0.32,0.05),mats.iron,pos+Vector3(cos(angle)*0.21,1.43,sin(angle)*0.21))
		cage.rotation.z=0.17
	GEO.cylinder(self,0.23,0.36,mats.flame,pos+Vector3(0,1.48,0),6,0.0)
	GEO.cylinder(self,0.12,0.29,mats.amber,pos+Vector3(0.06,1.65,0.02),5,0.0).rotation.z=-0.22
	var light:=OmniLight3D.new()
	light.position=pos+Vector3(0,1.5,0)
	light.light_color=Color("#ff9f54")
	light.light_energy=0.70
	light.omni_range=4.5
	light.shadow_enabled=false
	add_child(light)

func _add_set_dressing(rng:RandomNumberGenerator)->void:
	# Remains of a medieval courtyard: two tattered standards, casks, beams and fallen masonry.
	for side in [-1.0,1.0]:
		var pos:=Vector3(side*8.8,0,11.6)
		GEO.cylinder(self,0.075,3.0,mats.wood,pos+Vector3(0,1.5,0),7)
		GEO.box(self,Vector3(1.30,0.09,0.10),mats.wood,pos+Vector3(0,2.83,0))
		GEO.cloth_panel(self,mats.banner,pos+Vector3(0,1.95,0.05),1.05,1.60,0.28)
		GEO.box(self,Vector3(0.075,0.72,0.025),mats.bronze,pos+Vector3(0,2.02,0.19))
		GEO.box(self,Vector3(0.39,0.07,0.025),mats.bronze,pos+Vector3(0,2.14,0.19))
		for k in 3:
			var loc:=Vector3(side*(10.5+k*0.78),0,12.9+rng.randf_range(-0.25,0.25))
			GEO.cylinder(self,0.33,0.73,mats.wood,loc+Vector3(0,0.38,0),10,0.31)
			for h in [0.20,0.57]: GEO.cylinder(self,0.34,0.064,mats.iron,loc+Vector3(0,h,0),10)
		var beam:=GEO.box(self,Vector3(2.65,0.22,0.24),mats.wood,Vector3(side*7.5,0.14,16.1))
		beam.rotation.y=side*0.22
	for i in 38:
		var pos:=Vector3(rng.randf_range(-19,19),0.05,rng.randf_range(-18,18))
		if absf(pos.x)<4.0 and absf(pos.z)>3.0: continue
		if absf(pos.x)<7 and pos.z>9: continue
		var item:=GEO.box(self,Vector3(rng.randf_range(0.16,0.49),rng.randf_range(0.07,0.20),rng.randf_range(0.22,0.54)),mats.stone,pos)
		item.rotation.y=rng.randf_range(-PI,PI)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_gate() -> void:
	gate = Node3D.new()
	gate.position = gate_pos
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
	for i in 9:
		var a:=PI*float(i)/8.0
		var block:=GEO.box(gate,Vector3(0.44,0.54,0.86),mats.stone,Vector3(cos(a)*1.43,2.44+sin(a)*1.34,-0.5))
		block.rotation.z=a-PI/2
	GEO.box(gate,Vector3(0.32,0.48,0.25),gate_material,Vector3(0,3.82,-0.03))
	gate_label=Label3D.new()
	gate_label.text="SEALED"
	gate_label.position=Vector3(0,4.2,0)
	gate_label.font_size=32
	gate_label.pixel_size=0.014
	gate_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	gate_label.modulate=Color("#e6b68c")
	gate.add_child(gate_label)

func unlock_gate(label:String="DESCEND") -> void:
	if is_instance_valid(exit_barrier):
		exit_barrier.collision_layer=0
		exit_barrier.visible=false
	gate_material.albedo_color=Color("#6ce4bd")
	gate_material.emission=Color("#6ce4bd")
	gate_material.emission_energy_multiplier=0.85
	gate_label.text=label
	gate_label.modulate=Color("#aaffdf")

# Dungeon geometry is built from the same cells used by the graph. A single
# static collider owns merged boundary runs; surfaces are batched by material.
func build_arena(seed_value:int,attempt:int,depth:int,style:="bellkeeper")->void:
	arena_mode=true
	var cells:Dictionary={}
	for x in range(-5,6):
		for y in range(-5,6): cells[Vector2i(x,y)]=true
	var arena_risk:Dictionary={"name":"The Oath","health":1.0,"damage":1.0,"speed":1.0,"loot":1.0,"xp":1.0,"level":0,"elites":0,"pack":0}
	layout={"rooms":[Vector2i(1,1)],"tiles":cells,"start":Vector3(0,0.15,7),"gate":Vector3(0,0.15,9),"boss_room":Vector2i(1,1),"spawn":[{"pos":Vector3(0,0.08,-4),"kind":"guardian","elite":false,"boss_style":"bellkeeper"}],"biome":{"id":"bell","name":"The Hollow Belfry","floor":"#2b2c32","stone":"#414149","accent":"#ceac75"},"risk":arena_risk,"required":1}
	if style=="sable":
		layout.biome={"id":"sable","name":"The Black Reliquary","floor":"#58504c","stone":"#5d5049","accent":"#d4a16d"}
		layout.risk.name="Sable Procession"
		layout.spawn[0].boss_style="sable"
	if style=="threadless":
		layout.biome={"id":"threadless","name":"The Unwoven Vault","floor":"#50475b","stone":"#45404c","accent":"#c6a1e5"}
		layout.risk.name="Sepulchral Loom"
		layout.spawn[0].boss_style="threadless"
	if style=="hart":
		layout.biome={"id":"hart","name":"The Winter Court","floor":"#39494b","stone":"#414e50","accent":"#a5d5e4"}
		layout.risk.name="Pale Hunt"
		layout.spawn[0].boss_style="hart"
	_render_dungeon(seed_value,depth,attempt)
	gate_label.text="RETURN SEALED"
	if style=="hart":
		_dress_hart_arena()
		return
	if style=="sable":
		for side in [-1.0,1.0]:
			for z in [-8.0,-3.0,3.0,7.0]:
				ART.prop(self,Vector3(side*8.8,0,z),"ossuary",mats,RandomNumberGenerator.new())
		_sable_shrine(Vector3(0,0,-6.5))
		GEO.batch_visuals(self)
		return
	if style=="threadless":
		# Vault of broken weaving pylons, with actual open combat lanes.
		for side in [-1.0,1.0]:
			for z in [-7.7,-1.5,5.9]:
				var at:=Vector3(side*8.4,0,z)
				_pillar(at,2.8)
				GEO.cylinder(self,0.34,0.9,mats.teal,at+Vector3(0,3.3,0),5,0.04)
				GEO.cloth_panel(self,mats.banner,at+Vector3(0,1.8,0.62),0.9,2.2,0.15)
		GEO.cylinder(self,3.5,0.08,mats.dark,Vector3(0,0,-4),12)
		GEO.batch_visuals(self)
		return
	# Weathered inlaid dais, ritual floor and two monumental bells. All
	# dressing is cosmetic and the combat lanes remain fully traversable.
	GEO.cylinder(self,2.55,0.12,mats.dark,Vector3(0,0.05,-4),12)
	var brass:=GEO.material(Color("#a38754"),0.06,0.45)
	for radius in [2.35,3.95]:
		var annulus:=TorusMesh.new()
		annulus.inner_radius=radius-0.06
		annulus.outer_radius=radius
		annulus.rings=48
		annulus.ring_segments=4
		var ring:=GEO.instance(self,annulus,brass,Vector3(0,0.13,-4))
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 12:
		var angle:=TAU*float(i)/12
		var line:=GEO.box(self,Vector3(0.075,0.024,0.8),brass,Vector3(sin(angle)*3.4,0.14,-4+cos(angle)*3.4))
		line.rotation.y=angle
	for side in [-1.0,1.0]:
		var at:=Vector3(side*7.4,0,-7.9)
		_pillar(at+Vector3(-0.94,0,0),2.7)
		_pillar(at+Vector3(0.94,0,0),2.7)
		GEO.box(self,Vector3(3.0,0.35,0.55),mats.wood,at+Vector3(0,3.12,0))
		GEO.cylinder(self,0.10,0.5,mats.iron,at+Vector3(0,2.79,0),6)
		GEO.cylinder(self,0.67,0.94,brass,at+Vector3(0,2.18,0),12,0.32)
		GEO.cylinder(self,0.78,0.20,brass,at+Vector3(0,1.66,0),12,0.63)
		GEO.sphere(self,0.14,mats.iron,at+Vector3(0,1.48,0))
		GEO.box(self,Vector3(1.8,0.12,1.45),mats.dark,at+Vector3(0,0.06,0))
		GEO.cloth_panel(self,mats.banner,Vector3(side*8.9,2.0,-3.7),1.05,1.8,0.10)
		_torch(Vector3(side*7.5,0,6.7))
	GEO.batch_visuals(self)

func build_hideout(seed_value:int)->void:
	hideout_mode=true
	var cells:Dictionary={}
	for x in range(-6,7):
		for y in range(-5,6): cells[Vector2i(x,y)]=true
	layout={"rooms":[Vector2i(1,1)],"tiles":cells,"start":Vector3(0,0.15,4),"gate":Vector3(0,0.15,-1),"boss_room":Vector2i(1,1),"spawn":[],"biome":{"id":"hideout","name":"Hearthstone Refuge","floor":"#5a4e3a","stone":"#5c5748","accent":"#76c4ae"},"risk":DUNGEONS.route_def(0),"required":0}
	layout.risk.name="Refuge"
	_render_dungeon(seed_value,1,0)
	unlock_gate("WAYGATE")
	# Warm hearth, supply tables and wooden shelters. No combat colliders.
	var brick:=GEO.material(Color("#744b38"))
	var linen:=GEO.material(Color("#9d9479"))
	for side in [-1.0,1.0]:
		var base:=Vector3(side*7.7,0,-2.9)
		for dx in [-1.7,1.7]:
			GEO.box(self,Vector3(0.20,2.8,0.20),mats.wood,base+Vector3(dx,1.4,0))
		GEO.box(self,Vector3(3.8,0.18,2.3),mats.banner,base+Vector3(0,2.77,0)).rotation.x=0.12
		GEO.box(self,Vector3(3.0,0.22,1.05),mats.wood,base+Vector3(0,0.88,0.4))
		for dx in [-1.1,1.1]:
			GEO.box(self,Vector3(0.20,0.8,0.65),mats.wood,base+Vector3(dx,0.4,0.4))
		for i in 3: GEO.box(self,Vector3(0.38,0.13,0.58),linen,base+Vector3(-0.75+i*0.65,1.07,0.35))
		for i in 3: GEO.cylinder(self,0.42,0.79,mats.wood,Vector3(side*(6.7+i*0.98),0.4,5.6),10)
		_torch(Vector3(side*3.5,0,1.9))
	var hearth:=Vector3(-2.5,0,-7.8)
	var forge:=Vector3(5.5,0,-6.7)
	ART.prop(self,forge,"forge",mats,RandomNumberGenerator.new())
	for family in 3: ART.kiln(self,forge+Vector3((family-1)*1.60,0,1.85),family,mats)

	GEO.box(self,Vector3(3.0,0.35,1.65),mats.dark,hearth+Vector3(0,0.17,0))
	GEO.box(self,Vector3(3.0,1.8,0.4),brick,hearth+Vector3(0,1.15,-0.6))
	for i in 5: GEO.box(self,Vector3(0.17,0.18,1.4),mats.wood,hearth+Vector3((i-2)*0.25,0.40,0)).rotation.y=0.12*i
	_torch(hearth+Vector3(0,0,0.15))
	GEO.batch_visuals(self)

func _dress_hart_arena()->void:
	var frost:=GEO.material(Color("#7ab5cc"),0.3,0.24)
	# Bare trunks and snowy cairns framing an open boss arena.
	for side in [-1.0,1.0]:
		for z in [-8.3,-1.4,7.5]:
			var at:=Vector3(side*8.8,0,z)
			GEO.cylinder(self,0.38,3.9,mats.wood,at+Vector3(0,1.95,0),7,0.17)
			for k in 3:
				var branch:=GEO.cylinder(self,0.13,1.8,mats.wood,at+Vector3(side*(0.37+k*0.13),2.2+k*0.4,0.2*k),5,0.045)
				branch.rotation.z=-side*(0.65+k*0.14)
			GEO.cylinder(self,0.65,0.23,frost,at+Vector3(0,0.11,0),8)
	for side in [-1.0,1.0]:
		var at:=Vector3(side*5.2,0,-7.0)
		_pillar(at,2.4)
		GEO.cylinder(self,0.42,0.56,frost,at+Vector3(0,3.0,0),6,0.0)
	GEO.batch_visuals(self)

func mark_hunt(index:int)->void:
	if index>=0 and index<hunt_markers.size(): hunt_markers[index].visible=false

func _build_dungeon(seed_value:int,depth:int,route:int,expedition:int)->void:
	layout=DUNGEONS.generate(seed_value,depth,expedition,route)
	_render_dungeon(seed_value,depth,expedition)
	gate_label.text="RETURN SEALED"

func _render_dungeon(seed_value:int,depth:int,expedition:int)->void:
	tiles=layout.tiles
	geometry=layout.get("geometry",PackedVector2Array())
	interior_tiles=layout.get("interior_tiles",{})
	navigation=DUNGEONS.navigation(tiles)
	start_pos=layout.start
	gate_pos=layout.gate
	zone_name=layout.biome.name
	risk=layout.risk
	spawn_plan.assign(layout.spawn)
	required_kills=layout.required
	var rng:=RandomNumberGenerator.new()
	rng.seed=DUNGEONS.seed_for(seed_value,expedition)+119
	var stone:Color=Color(layout.biome.stone).lerp(Color("#414b4d"),0.27)
	var floor:Color=Color(layout.biome.floor).lerp(Color("#343b3c"),0.25)
	var accent:Color=Color(layout.biome.accent)
	mats={
		"earth":GEO.textured(floor.lerp(Color.WHITE,0.60),EARTH if layout.biome.id in ["fen","ravine","hideout"] else SLATE,1),
		"stone":GEO.textured(stone.lerp(Color.WHITE,0.52),MASONRY,1),
		"dark":GEO.textured(stone.lerp(Color.WHITE,0.20),MASONRY,1),
		"edge":GEO.textured(stone.lerp(Color.WHITE,0.62),MASONRY,1),
		"bronze":GEO.material(Color("#756047"),0,0.35),
		"iron":GEO.textured(Color("#a9a39a"),IRON,1,0.45),
		"wood":GEO.textured(Color("#594735"),EARTH,1),
		"banner":GEO.material(accent.darkened(0.35)),
		"flame":GEO.material(Color("#ee7437"),1.0),
		"amber":GEO.material(Color("#edb766"),1.0),
		"teal":GEO.material(accent,0.55),
	}
	# World-aligned texture projection avoids stretching the stone grain along
	# long walls, and removes the identical texture repeat on every floor slab.
	for key in ["earth","stone","dark","edge"]:
		var material:StandardMaterial3D=mats[key]
		material.uv1_triplanar=true
		material.uv1_world_triplanar=true
		material.uv1_scale=Vector3(0.29,0.29,0.29)
	# Outside the floor contour is true black void.
	# The base slab is physics-only outside the mapped floor.
	var collision:=StaticBody3D.new()
	add_child(collision)
	_collider(collision,Vector3(92,0.5,92),Vector3(0,-0.26,0))
	if not geometry.is_empty():
		_build_polygon_floor(collision)
	else:
		var floor_shape:=BoxMesh.new()
		floor_shape.size=Vector3(2.0,0.12,2.0)
		var paving:=MultiMesh.new()
		paving.transform_format=MultiMesh.TRANSFORM_3D
		paving.use_colors=true
		paving.mesh=floor_shape
		paving.instance_count=tiles.size()
		var idx:=0
		for tile in tiles:
			var pos:=DUNGEONS.world_pos(tile)
			pos.y=-0.065
			paving.set_instance_transform(idx,Transform3D(Basis.IDENTITY,pos))
			var tone:=0.94+0.06*sin(float(tile.x)*0.32+float(tile.y)*0.24)
			# Continuous ground under the masonry, without a checkerboard of navigation cells.
			paving.set_instance_color(idx,Color(tone,tone,tone))
			idx+=1
		var surface:=MultiMeshInstance3D.new()
		surface.multimesh=paving
		var floor_mat:StandardMaterial3D=mats.earth
		floor_mat.vertex_color_use_as_albedo=true
		surface.material_override=floor_mat
		surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(surface)
		# Boundaries are merged along each grid line. Walls never overlap entrances.
		for axis in 2:
			for side in [-1,1]:
				for line in range(-21,22):
					var start:=-100
					for along in range(-21,23):
						var tile:=Vector2i(along,line) if axis==0 else Vector2i(line,along)
						var step:=Vector2i(0,side) if axis==0 else Vector2i(side,0)
						var edge:bool=along<=21 and tiles.has(tile) and not tiles.has(tile+step)
						if edge and start==-100: start=along
						if not edge and start!=-100:
							var length:=float(along-start)*DUNGEONS.TILE
							var center_line:float=(float(start+along-1)*0.5)*DUNGEONS.TILE
							var crossing:=float(line)*DUNGEONS.TILE+float(side)*1.17
							# Low foreground walls retain collision but never obscure the hero.
							var height:=0.48 if axis==0 and side==1 else (1.22 if axis==1 else 1.68)
							if layout.biome.id in ["fen","frost","ravine"]: height*=0.70
							if layout.biome.id=="keep" and height>1.0: height+=0.28
							var pos:=Vector3(center_line,height/2,crossing) if axis==0 else Vector3(crossing,height/2,center_line)
							var size:=Vector3(length+0.24,height,0.50) if axis==0 else Vector3(0.50,height,length+0.24)
							_masonry_wall(pos,length+0.24,height,0.50,0.0 if axis==0 else PI/2,layout.biome.id=="keep")
							_collider(collision,Vector3(size.x,2.3,size.z),Vector3(pos.x,1.15,pos.z))
							start=-100
	_dress_floor(rng,floor)
	# Room-specific silhouettes, all props clear of enemy spawn and corridor paths.
	for room in layout.rooms:
		var center:=room_center(room)
		for offset in [Vector3(-3.6,0,-3.6),Vector3(3.6,0,3.6)]:
			var at:Vector3=center+offset
			at.y=0
			if not point_open(at): at=center+offset*0.78; at.y=0
			if not point_open(at): continue
			ART.prop(self,at,layout.biome.id,mats,rng)
			if layout.biome.id in ["keep","sanctuary","cloister"] and rng.randf()<0.50:
				_grave_arch(at, rng)
		# Four lights maximum (other rooms use emissive markers).
		var marker:=center+Vector3(3.6,0,-3.6)
		marker.y=0
		if not point_open(marker): marker=center+Vector3(2.9,0,-2.9)
		if room==DUNGEONS.START_ROOM or room==layout.boss_room: _torch(marker)
		else:
			GEO.cylinder(self,0.19,0.9,mats.iron,marker+Vector3(0,0.45,0),6)
			GEO.cylinder(self,0.19,0.34,mats.flame,marker+Vector3(0,1.06,0),5,0.0)
	_build_gate()
	if not arena_mode and not hideout_mode:
		# Physically block the final chamber, not just its descend interaction.
		exit_barrier=StaticBody3D.new()
		add_child(exit_barrier)
		exit_barrier.position=layout.exit_lock
		var direction:=Vector2(layout.exit_dir).normalized()
		exit_barrier.rotation.y=atan2(direction.x,direction.y)
		_collider(exit_barrier,Vector3(5.9,2.4,0.34),Vector3(0,1.05,0))
		for i in 7:
			var offset:=(float(i)-3.0)*0.82
			GEO.box(exit_barrier,Vector3(0.17,2.3,0.17),mats.iron,Vector3(offset,1.12,0))
		GEO.box(exit_barrier,Vector3(5.9,0.18,0.22),mats.bronze,Vector3(0,1.15,0))
		if layout.has("oath_pos"):
			oath_marker=Node3D.new()
			add_child(oath_marker)
			oath_marker.position=layout.oath_pos
			var bronze:=GEO.material(Color("#b19658"),0.25,0.45)
			var flame:=GEO.material(Color("#ffbd70"),0.9)
			GEO.cylinder(oath_marker,0.75,0.14,mats.dark,Vector3(0,0.06,0),10)
			GEO.cylinder(oath_marker,0.36,1.35,bronze,Vector3(0,0.9,0),8,0.12)
			GEO.cylinder(oath_marker,0.57,0.22,bronze,Vector3(0,0.32,0),12)
			GEO.sphere(oath_marker,0.18,flame,Vector3(0,1.55,0))
			var label:=Label3D.new()
			label.text="OATH BELL"
			label.position=Vector3(0,2.0,0)
			label.font_size=30
			label.pixel_size=0.012
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.modulate=Color("#f4cd86")
			oath_marker.add_child(label)
		var ice:=GEO.material(Color("#8dbdcf"),0.65)
		for at in layout.hunt_positions:
			var sign:=Node3D.new()
			add_child(sign)
			sign.position=at
			hunt_markers.append(sign)
			GEO.cylinder(sign,0.70,0.11,mats.dark,Vector3(0,0.03,0),10)
			var shard:=GEO.box(sign,Vector3(0.26,0.26,0.26),ice,Vector3(0,0.65,0))
			shard.rotation_degrees=Vector3(45,45,45)
			for i in 3:
				var angle:=TAU*float(i)/3
				GEO.cylinder(sign,0.08,0.65,ice,Vector3(cos(angle)*0.45,0.32,sin(angle)*0.45),5,0.02)
			var tag:=Label3D.new()
			tag.text="PALE TRAIL"
			tag.position=Vector3(0,1.55,0)
			tag.font_size=28
			tag.pixel_size=0.011
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.modulate=Color("#aee5f1")
			sign.add_child(tag)
		for family in layout.get("kiln_positions",[]).size():
			var pos:Vector3=layout.kiln_positions[family]
			# Offset from the center spawn lane while retaining the minimap marker.
			var at:=pos+Vector3(1.45,0,-1.40)
			if not point_open(at): at=pos
			event_markers["kiln%d" % family]=ART.kiln(self,at,family,mats)
		if layout.has("procession_pos"):
			event_markers["procession"]=_sable_shrine(layout.procession_pos)
		if layout.has("loom_pos"):
			event_markers["loom"]=_event_marker("SEPULCHRAL LOOM",layout.loom_pos,Color("#c09de3"),true)
		for at in layout.get("fault_positions",[]):
			var mark:=_event_marker("GRAVEFAULT",at,Color("#86bc70"),false)
			fault_markers.append(mark)
			mark.visible=fault_markers.size()==1
		for path in layout.get("fault_paths",[]):
			fault_channels.append(_build_fault_channel(path))
			fault_channels[-1].hide()

	GEO.batch_visuals(self)

# A continuous polygon is rendered and collides at its real angled edges:
# navigation cells are no longer visible masonry or collision geometry.
func _build_polygon_floor(collision:StaticBody3D)->void:
	var triangles:=Geometry2D.triangulate_polygon(geometry)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		var point:=geometry[index]
		surface.set_normal(Vector3.UP)
		surface.set_uv(point*0.25)
		surface.add_vertex(Vector3(point.x,-0.008,point.y))
	var ground:StandardMaterial3D=mats.earth
	ground.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh:=GEO.instance(self,surface.commit(),ground,Vector3.ZERO)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in geometry.size():
		var a:=geometry[i];var b:=geometry[(i+1)%geometry.size()]
		var length:=a.distance_to(b)
		if length<0.075: continue
		wall_segments.append({"a":a,"b":b})
		var mid:=(a+b)*0.5
		var tangent:=(b-a).normalized()
		var outward:=tangent.orthogonal()
		if Geometry2D.is_point_in_polygon(mid+outward*0.18,geometry): outward=-outward
		var height:=0.48 if outward.y>0.35 else (1.65 if outward.y<-0.35 else 1.18)
		if layout.biome.id in ["fen","frost","ravine"]: height*=0.70
		var p:=mid+outward*0.13
		var angle:=atan2(-tangent.y,tangent.x)
		_masonry_wall(Vector3(p.x,height/2,p.y),length+0.20,height,0.36,angle,false)
		var shape:=BoxShape3D.new()
		shape.size=Vector3(length+0.28,2.3,0.40)
		var coll:=CollisionShape3D.new();coll.shape=shape
		coll.position=Vector3(p.x,1.15,p.y);coll.rotation.y=angle
		collision.add_child(coll)

# Actual staggered ashlar, beveled corners and raised coping. The collision
# remains a single inexpensive straight segment, unchanged by the art.
func _masonry_wall(pos:Vector3,length:float,height:float,thickness:float,angle:float,crenellated:bool)->void:
	var rotation:=Vector3(0,angle,0)
	var axis:=Vector3(cos(angle),0,-sin(angle))
	var base:=pos-Vector3.UP*height*0.5
	GEO.box(self,Vector3(length,height*0.93,thickness*0.82),mats.dark,pos-Vector3.UP*height*0.035,false,rotation)
	var courses:=maxi(1,roundi(height/0.43))
	var course:=height/courses
	for row in courses:
		var cursor:=-length*0.5
		var count:=0
		while cursor<length*0.5-0.015:
			var target:=0.66 if row%2==1 and count==0 else 1.22+0.16*sin(float(count)*2.47+row*3.12+pos.x*0.12)
			var width:=minf(target,length*0.5-cursor)
			var center:=base+axis*(cursor+width*0.5)+Vector3.UP*((row+0.5)*course)
			GEO.rounded_block(self,Vector3(maxf(0.04,width-0.024),course-0.024,thickness),mats.stone,center,rotation)
			cursor+=width
			count+=1
	var cap_count:=maxi(1,ceili(length/1.38))
	for i in cap_count:
		var width:=length/cap_count
		var center:=base+axis*(-length/2+(i+0.5)*width)+Vector3.UP*(height+0.06)
		GEO.rounded_block(self,Vector3(width-0.012,0.15,thickness+0.11),mats.edge,center,rotation)
		if crenellated and height>1.0 and i%2==0:
			GEO.rounded_block(self,Vector3(width*0.70,0.46,thickness+0.06),mats.stone,center+Vector3.UP*0.28,rotation)

# MultiMesh slate beds use irregular hand-shaped stones, not the
# two-metre navigation squares. Different terrain families share few batches.
func _dress_floor(rng:RandomNumberGenerator,palette:Color)->void:
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var biome:String=layout.biome.id
	# Lay paving in staggered, unequal-width bands in world coordinates.
	# The navigation grid is only used to clip each stone at the perimeter.
	var width_range:=Vector2(0.86,1.90)
	var height_range:=Vector2(0.60,1.15)
	var coverage:=0.87
	var turn:=0.06
	match biome:
		"cloister":
			width_range=Vector2(1.30,2.20);height_range=Vector2(0.54,0.79);coverage=0.94
		"keep":
			width_range=Vector2(1.32,2.15);height_range=Vector2(0.72,1.18);coverage=0.97;turn=0.018
		"forge":
			width_range=Vector2(1.95,2.75);height_range=Vector2(0.72,0.99);coverage=0.88
		"causeway":
			width_range=Vector2(1.65,2.65);height_range=Vector2(0.75,1.15);coverage=0.93;turn=0.045
		"ravine":
			width_range=Vector2(0.85,1.72);height_range=Vector2(0.65,1.10);coverage=0.37;turn=0.23
		"fen":
			width_range=Vector2(0.65,1.22);height_range=Vector2(0.75,1.15);coverage=0.27;turn=0.30
		"frost":
			width_range=Vector2(0.82,1.85);height_range=Vector2(0.75,1.30);coverage=0.57;turn=0.16
		"sanctuary":
			width_range=Vector2(1.75,2.65);height_range=Vector2(1.14,1.65);coverage=0.95
		"bell","threadless","hart":
			width_range=Vector2(1.22,2.20);height_range=Vector2(0.84,1.30);coverage=0.96
	var z:=-41.0
	while z<42.0:
		var h:=rng.randf_range(height_range.x,height_range.y)
		var x:=-41.0-rng.randf_range(0,1.65)
		while x<42.0:
			var w:=rng.randf_range(width_range.x,width_range.y)
			var at:=Vector3(x+w/2.0,0.014,z+h/2.0)
			var yaw:=rng.randf_range(-turn,turn)
			var b:=Basis(Vector3.UP,yaw).scaled(Vector3(w*0.95,rng.randf_range(0.47,0.95),h*0.92))
			if rng.randf()<coverage*0.63 and point_open(at):
				var fits:=true
				for dx in [-0.51,0.51]:
					for dz in [-0.51,0.51]:
						if not point_open(at+b*Vector3(dx,0,dz)): fits=false
				if fits:
					transforms.append(Transform3D(b,at))
					colors.append(palette.lerp(Color.WHITE,0.65).darkened(rng.randf_range(0.02,0.13)))
			x+=w
		z+=h
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D; mesh.use_colors=true
	mesh.mesh=GEO.flagstone_mesh(); mesh.instance_count=transforms.size()
	for i in transforms.size():
		mesh.set_instance_transform(i,transforms[i]); mesh.set_instance_color(i,colors[i])
	var surface:=MultiMeshInstance3D.new()
	surface.multimesh=mesh
	var mat:=GEO.textured(Color("#e1ddd2"),SLATE,1.0)
	mat.vertex_color_use_as_albedo=true; mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.material_override=mat
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	# Terrain-specific weathering: irregular pooled water / ice rather than
	# merely repainted masonry. Flat non-colliding rings around organic patches.
	if biome in ["fen","frost","ravine"]:
		var puddle_mat:=GEO.material(Color("#344c40") if biome=="fen" else Color("#8ba1b2"),0,0.23)
		puddle_mat.roughness=0.29 if biome=="fen" else 0.57
		for room in layout.rooms:
			var center:=room_center(room)
			for j in 4:
				var at:=center+Vector3(rng.randf_range(-3.1,3.1),-0.003,rng.randf_range(-3.1,3.1))
				if not point_open(at): continue
				var patch:=GEO.cylinder(self,rng.randf_range(0.5,0.93),0.026,puddle_mat,at,9)
				patch.scale=Vector3(rng.randf_range(0.7,1.15),1.0,rng.randf_range(0.60,1.05))
				patch.rotation.y=rng.randf_range(0,TAU)
				patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Peripheral rubble, broken slabs and patches, kept cosmetic.
	var rubble:=GEO.material(palette.darkened(0.20))
	for tile in tiles:
		if rng.randf()>0.13: continue
		var boundary:=false
		for step in DUNGEONS.STEP:
			if not tiles.has(tile+step): boundary=true; break
		if not boundary: continue
		var p:=DUNGEONS.world_pos(tile)+Vector3(rng.randf_range(-0.65,0.65),-0.08,rng.randf_range(-0.65,0.65))
		var rock:=GEO.cylinder(self,rng.randf_range(0.13,0.34),rng.randf_range(0.08,0.27),rubble,p,5,0.12)
		rock.rotation.y=rng.randf_range(0,TAU)
		rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _grave_arch(at:Vector3,rng:RandomNumberGenerator)->void:
	var root:=Node3D.new();add_child(root);root.position=at
	root.rotation.y=rng.randf_range(-0.7,0.7)
	for side in [-1.0,1.0]:
		var p:=Vector3(side*0.63,0,0)
		GEO.profile_mesh(root,[Vector2(0.28,0),Vector2(0.28,0.13),Vector2(0.19,0.22),Vector2(0.17,1.45),Vector2(0.24,1.52),Vector2(0.26,1.67)],mats.edge,p,10)
		for i in 5:
			var t:=float(i)/5.0
			var q:=Vector3(side*0.63*(1-t),1.67+sin(t*PI*0.5)*0.83,0)
			var block:=GEO.box(root,Vector3(0.27,0.25,0.36),mats.stone,q)
			block.rotation.z=side*t*1.1
	GEO.box(root,Vector3(0.25,0.32,0.36),mats.edge,Vector3(0,2.47,0))
	GEO.batch_visuals(root)

func _sable_shrine(at:Vector3)->Node3D:
	var root:=Node3D.new(); add_child(root); root.position=at
	var gild:=GEO.material(Color("#a9804a"),0.38,0.45)
	var black:StandardMaterial3D=mats.dark
	GEO.cylinder(root,1.25,0.12,black,Vector3(0,0.05,0),16)
	GEO.cylinder(root,0.90,0.23,mats.stone,Vector3(0,0.24,0),12)
	GEO.profile_mesh(root,[Vector2(0.46,0),Vector2(0.72,0.18),Vector2(0.57,0.36),Vector2(0.38,0.91),Vector2(0.12,1.23)],black,Vector3(0,0.33,0),12)
	for i in 8:
		var angle:=TAU*i/8.0
		var rib:=GEO.box(root,Vector3(0.07,0.85,0.11),gild,Vector3(sin(angle)*0.48,0.76,cos(angle)*0.48))
		rib.rotation.y=angle; rib.rotation.x=0.27
	GEO.sphere(root,0.18,GEO.material(Color("#df9752"),1.1),Vector3(0,1.65,0))
	var ring:=TorusMesh.new(); ring.inner_radius=1.1;ring.outer_radius=1.17;ring.rings=48;ring.ring_segments=5
	GEO.instance(root,ring,gild,Vector3(0,0.10,0)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tag:=Label3D.new();tag.text="RELIQUARY";tag.font_size=24;tag.pixel_size=0.010;tag.position=Vector3(0,2.05,0);tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED;tag.modulate=Color("#d8b184");root.add_child(tag)
	GEO.batch_visuals(root)
	return root

func _event_marker(title:String,at:Vector3,color:Color,loom:bool)->Node3D:
	var node:=Node3D.new(); add_child(node); node.position=at
	var glow:=GEO.material(color,0.8)
	var ring:=TorusMesh.new()
	ring.inner_radius=1.23 if loom else 0.82; ring.outer_radius=1.33 if loom else 0.98; ring.rings=32; ring.ring_segments=5
	GEO.instance(node,ring,glow,Vector3(0,0.05,0)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if loom:
		GEO.cylinder(node,0.95,0.20,mats.dark,Vector3(0,0.08,0),10)
		for j in 5:
			var a:=TAU*j/5.0
			GEO.cylinder(node,0.075,1.45,mats.bronze,Vector3(cos(a)*0.66,0.75,sin(a)*0.66),6,0.04)
		var gem:=GEO.cylinder(node,0.30,0.75,glow,Vector3(0,1.25,0),5,0.02)
		gem.rotation.z=0.32
	else:
		for j in 5:
			var crack:=GEO.box(node,Vector3(0.10,0.025,0.65),glow,Vector3(j*0.32-0.64,0.035,sin(j*1.8)*0.32))
			crack.rotation.y=float(j)*0.61
	var label:=Label3D.new(); node.add_child(label)
	label.text=title; label.position=Vector3(0,1.7 if loom else 0.75,0); label.font_size=28; label.pixel_size=0.012
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.modulate=color.lightened(0.25)
	return node

func _build_fault_channel(path:PackedVector3Array)->Node3D:
	var node:=Node3D.new();add_child(node)
	var dark:=GEO.material(Color("#262c20"))
	var glow:=GEO.material(Color("#8bb75d"),0.55)
	for i in range(path.size()-1):
		var a:=path[i];var b:=path[i+1]
		var length:=a.distance_to(b)
		if length<0.02: continue
		var at:=(a+b)*0.5
		var angle:=atan2(-(b.z-a.z),b.x-a.x)
		var crack:=GEO.box(node,Vector3(length+0.045,0.016,0.31),dark,Vector3(at.x,0.066,at.z))
		crack.rotation.y=angle;crack.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var vein:=GEO.box(node,Vector3(length+0.04,0.018,0.095),glow,Vector3(at.x,0.078,at.z))
		vein.rotation.y=angle;vein.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i%5==2:
			var branch:=GEO.box(node,Vector3(0.60,0.015,0.062),glow,at+Vector3(0,0.042,0))
			branch.rotation.y=angle+(0.85 if i%2==0 else -0.85)
			branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	GEO.batch_visuals(node)
	return node

func show_fault(index:int)->void:
	for i in fault_markers.size(): fault_markers[i].visible=i==index
	for i in fault_channels.size(): fault_channels[i].visible=i<index

func finish_event(kind:String)->void:
	if kind=="oath" and is_instance_valid(oath_marker): oath_marker.hide()
	if event_markers.has(kind): event_markers[kind].visible=false
	if kind=="fault":
		for node in fault_markers: node.visible=false
		for node in fault_channels: node.visible=false

func _collider(body:StaticBody3D,extent:Vector3,pos:Vector3)->void:
	var shape:=BoxShape3D.new()
	shape.size=extent
	var coll:=CollisionShape3D.new()
	coll.shape=shape
	coll.position=pos
	body.add_child(coll)
