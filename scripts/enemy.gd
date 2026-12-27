extends CharacterBody3D
const ART=preload("res://scripts/sculpt.gd")
const IRON_MATERIAL=preload("res://art/iron.webp")
const GEO = preload("res://scripts/geometry.gd")
const CONDITIONS = preload("res://scripts/models/conditions.gd")
const PINNACLE_LIFE_MULTIPLIER:=15.0
var conditions=CONDITIONS.new()
var defenses:Dictionary={}
var offense:Dictionary={}
var attack_type:="physical"
var kind := "stalker"
var last_skill:=""
var label_name := "Cinder Stalker"
var hp := 35.0
var max_hp := 35.0
var attack_damage := 12.0
var speed := 2.6
var reward := 8
var active := true
var visual: Node3D
var telegraph: MeshInstance3D
var windup := 0.0
var recovery := 0.0
var target_pos := Vector3.ZERO
var attack_radius := 1.8
var reach := 1.8
var tint := Color("#a5644d")
var trigger_dist := 10.0
var jiggle := 0.0
var elite:=false
var encounter:="normal"
var kiln_family:=-1
var kiln_leader:=false
const KILN=preload("res://scripts/models/kiln.gd")
var shielded:=false
var seal_visual:MeshInstance3D
var boss_style:=""
var attack_cycle:=0
var strike_radius:=1.8
var strike_damage:=12.0
var strike_type:="physical"
var strike_spell:=false
var strike_hazard:=false
var alerted:=false
var nav_delay:=0.0
var nav_heading:=Vector3.ZERO

func configure(type: String,depth: int,risk:Dictionary={},is_elite:bool=false,style:String="") -> void:
	elite=is_elite
	boss_style=style
	kind=type
	var factor:=1.0+0.20*(depth-1)
	if type=="caster":
		label_name="Hollow Seer"; max_hp=27*factor; attack_damage=14*factor; speed=2.0; reward=11; reach=6.5; attack_radius=1.65; tint=Color("#514457")
	elif type=="burrowling":
		label_name="Grave Burrowling"; max_hp=30*factor; attack_damage=10*factor; speed=3.25; reward=8; reach=1.6; attack_radius=1.4; tint=Color("#675b35")
	elif type=="shellback":
		label_name="Tomb Shellback"; max_hp=65*factor; attack_damage=17*factor; speed=1.75; reward=12; reach=2.1; attack_radius=2.1; tint=Color("#53604a")
	elif type=="spitter":
		label_name="Rot Spitter"; max_hp=28*factor; attack_damage=12*factor; speed=2.2; reward=10; reach=6.0; attack_radius=1.7; tint=Color("#69784b")
	elif type=="guardian":
		label_name="The Gatebound"; max_hp=145*factor; attack_damage=22*factor; speed=1.9; reward=35; reach=3.2; attack_radius=2.9; tint=Color("#665947")
	elif type=="warden":
		label_name="Ossuary Warden"; max_hp=56*factor; attack_damage=12*factor; speed=2.1; reward=12; reach=2.0; attack_radius=1.9; tint=Color("#71746a")
	elif type=="marksman":
		label_name="Cloister Bowman"; max_hp=29*factor; attack_damage=13*factor; speed=2.3; reward=10; reach=7.4; attack_radius=1.10; tint=Color("#5b6141")
	elif type=="brute":
		label_name="Ashbound Mauler"; max_hp=75*factor; attack_damage=19*factor; speed=1.85; reward=15; reach=2.7; attack_radius=2.3; tint=Color("#856044")
	else:
		label_name="Cinder Stalker"; max_hp=37*factor; attack_damage=10*factor; speed=2.8; reward=8; reach=1.65; attack_radius=1.7; tint=Color("#793f34")
	hp=max_hp
	defenses={"armor":3.0*factor,"evasion":maxf(0,depth-1)*1.5}
	offense={"accuracy":105.0+depth*2,"crit_chance":0.025,"crit_multiplier":1.4}
	if kind=="caster":
		attack_type="fire"
		defenses={"fire_res":0.24,"frost_res":-0.10,"evasion":maxf(0,depth-1)*2.0}
	elif kind=="guardian":
		attack_type="void"
		defenses={"armor":10.0*factor,"fire_res":0.15,"frost_res":0.15,"storm_res":0.15,"void_res":0.25,"block":0.10,"evasion":maxf(0,depth-1)}

	if kind=="shellback":
		defenses.armor=12*factor
		defenses.block=0.12
	elif kind=="spitter":
		attack_type="void"
		defenses.void_res=0.30
	elif kind=="warden":
		defenses.armor=13*factor
		defenses.block=0.16
	elif kind=="brute":
		defenses.armor=7*factor
		defenses.fire_res=0.20
	elif kind=="marksman":
		defenses.evasion=8+depth*2
		trigger_dist=12
	if kind=="guardian":
		match boss_style:
			"ossuary":
				label_name="The Bone Regent"; max_hp*=1.18; tint=Color("#777b72"); attack_type="frost"; defenses.frost_res=0.32
			"cloister":
				label_name="The Veiled Prior"; max_hp*=1.08; tint=Color("#515b48"); attack_type="void"; defenses.void_res=0.35
			"bellkeeper":
				label_name="The Uncrowned Bellkeeper"; max_hp*=4.2*PINNACLE_LIFE_MULTIPLIER; attack_damage*=1.12; tint=Color("#75644b"); defenses.void_res=0.28; defenses.block=0.06
			"quarry":
				label_name="The Pale Quarry"; max_hp*=1.55; attack_damage*=0.95; speed=3.0; tint=Color("#6f9399"); attack_type="frost"; defenses.frost_res=0.30; defenses.fire_res=-0.10; defenses.block=0.04
			"hart":
				label_name="The Hart of Winter"; max_hp*=3.9*PINNACLE_LIFE_MULTIPLIER; attack_damage*=1.05; speed=2.4; tint=Color("#718d94"); attack_type="frost"; defenses.frost_res=0.38; defenses.fire_res=-0.08; defenses.block=0.04
			"threadless":
				label_name="The Threadless"; max_hp*=4.6*PINNACLE_LIFE_MULTIPLIER; attack_damage*=1.1; tint=Color("#796394"); attack_type="void"; defenses.void_res=0.32; defenses.block=0.05
			"sable":
				label_name="The Sable Regent"; max_hp*=4.8*PINNACLE_LIFE_MULTIPLIER; attack_damage*=1.12; tint=Color("#5c392e"); attack_type="fire"; defenses.fire_res=0.28; defenses.void_res=0.22; defenses.block=0.04
			"sable_ember","sable_frost","sable_void":
				var band:=["sable_ember","sable_frost","sable_void"].find(boss_style)
				label_name=["Ember Confessor","Rime Penitent","Hollow Celebrant"][band]; max_hp*=1.02; speed=2.2; attack_type=["fire","frost","void"][band]; tint=Color(["#895745","#526b77","#63516e"][band])
			"gravefault":
				label_name="The Rootburrow Wyrm"; max_hp*=1.35; attack_damage*=0.95; tint=Color("#57694a"); attack_type="physical"; speed=2.25
			"castellan":
				label_name="The Iron Castellan"; max_hp*=1.25; tint=Color("#596067"); attack_type="physical"; defenses.armor*=1.4
			"forge":
				label_name="The Furnace Castellan"; max_hp*=1.32; tint=Color("#824d39"); attack_type="fire"; defenses.fire_res=0.38
		if boss_style!="": reach=6.0; trigger_dist=12
		if boss_style in ["bellkeeper","hart","threadless","sable"]: reach=8.0; trigger_dist=22.0
		if boss_style=="quarry": reach=5.2; trigger_dist=10.0
	max_hp*=float(risk.get("health",1.0))
	attack_damage*=float(risk.get("damage",1.0))
	speed*=float(risk.get("speed",1.0))
	if elite:
		label_name="Vowed "+label_name
		max_hp*=1.65
		attack_damage*=1.22
		reward=roundi(reward*1.6)
		tint=tint.lightened(0.12)
	hp=max_hp

func mark_kiln(family:int,leader:bool)->void:
	kiln_family=family
	kiln_leader=leader
	label_name=KILN.FAMILIES[family]+(" Foreman" if leader else " Retainer")
	if leader:
		max_hp*=1.45
		attack_damage*=1.12
	else: max_hp*=1.10
	match family:
		0:
			attack_type="fire"
			attack_damage*=1.04
			if leader: reach=3.8
		1:
			defenses.armor=float(defenses.get("armor",0))*1.35+4
			defenses.block=minf(0.20,float(defenses.get("block",0))+0.05)
		2:
			speed*=1.15
			if leader: reach=4.4
	hp=max_hp
	tint=tint.lerp(KILN.COLORS[family],0.25)

func _ready() -> void:
	collision_layer=2
	collision_mask=1
	var bounds:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	var scale_factor:=1.8 if boss_style=="hart" else (1.5 if kind=="guardian" else (1.16 if elite or kind=="brute" else 1.0)) # apex silhouette
	shape.radius=0.45*scale_factor
	shape.height=(1.0 if is_creature() else 1.5)*scale_factor
	bounds.shape=shape
	bounds.position.y=(0.51 if is_creature() else 0.76)*scale_factor
	add_child(bounds)
	visual=Node3D.new()
	visual.scale=Vector3.ONE*scale_factor
	add_child(visual)
	var body:=GEO.material(tint)
	var dark:=GEO.material(Color("#302b2a"))
	var bone:=GEO.material(Color("#a99b85"))
	var iron:=GEO.textured(Color("#c4bcaa"),IRON_MATERIAL,1.5,0.34);iron.roughness=0.62
	var glow:=GEO.material(Color("#d97b49"),0.36)
	if is_creature():
		_build_creature(body,dark,bone)
	else:
		# Ragged mail and fabric, narrow silhouettes, recessed eyes and real weapons.
		GEO.profile_mesh(visual,[Vector2(0.32 if kind=="caster" else 0.26,0),Vector2(0.26,0.15),Vector2(0.23,0.32),Vector2(0.36 if kind=="brute" else 0.31,0.55),Vector2(0.21,0.73),Vector2(0,0.76)],body,Vector3(0,0.62,0),12,0.75)
		GEO.box(visual,Vector3(0.48,0.10,0.43),dark,Vector3(0,0.67,0))
		GEO.profile_mesh(visual,[Vector2(0.12,0),Vector2(0.16,0.06),Vector2(0.21,0.19),Vector2(0.20,0.31),Vector2(0.13,0.39),Vector2(0.015,0.43)],bone,Vector3(0,1.28,0),20,0.88)
		GEO.box(visual,Vector3(0.31,0.075,0.06),dark,Vector3(0,1.51,-0.193))
		GEO.box(visual,Vector3(0.19,0.10,0.12),bone,Vector3(0,1.33,-0.09))
		GEO.profile_mesh(visual,[Vector2(0.25,0),Vector2(0.24,0.17),Vector2(0.14,0.30),Vector2(0,0.36)],dark,Vector3(0,1.55,0.03),12,0.85)
		ART.cloak(visual,body,Vector3(0,0.80,0.26),0.72,1.09,0.23)
		for side in [-1.0,1.0]:
			GEO.sphere(visual,0.032,glow,Vector3(side*0.086,1.51,-0.232))
			GEO.cylinder(visual,0.10,0.62,dark,Vector3(side*0.16,0.34,0),7,0.13)
			GEO.rounded_block(visual,Vector3(0.21,0.17,0.31),iron,Vector3(side*0.16,0.13,-0.04))
			var arm:=GEO.cylinder(visual,0.095,0.58,body,Vector3(side*0.40,0.97,-0.02),6,0.14)
			arm.rotation.z=side*0.21
			GEO.rounded_block(visual,Vector3(0.20,0.14,0.30),iron,Vector3(side*0.33,1.23,0))
		for side in [-1.0,1.0]:
			GEO.profile_mesh(visual,[Vector2(0.16,0),Vector2(0.22,0.09),Vector2(0.17,0.18),Vector2(0.045,0.26)],iron,Vector3(side*0.33,1.24,0),9,1.08)
			for j in 2: GEO.box(visual,Vector3(0.16,0.047,0.25),bone,Vector3(side*0.39,0.90+j*0.10,0))
		if kind=="caster":
			GEO.profile_mesh(visual,[Vector2(0.42,0),Vector2(0.31,0.37),Vector2(0.23,0.64)],body,Vector3(0,0.16,0),12,0.78)
			GEO.cylinder(visual,0.038,1.77,dark,Vector3(0.50,0.91,-0.08),7)
			GEO.cylinder(visual,0.15,0.27,GEO.material(Color("#9f91b5"),0.65),Vector3(0.50,1.83,-0.08),5,0.02)
		elif kind in ["guardian","warden","brute"]:
			GEO.rounded_block(visual,Vector3(0.72,0.13,0.52),iron,Vector3(0,1.23,0.04))
			ART.blade(visual,Vector3(0.50,0.85,0),1.18,0.10,iron,bone)
			GEO.box(visual,Vector3(0.36,0.09,0.08),iron,Vector3(0.50,0.85,0))
			ART.shield(visual,Vector3(-0.46,0.89,-0.16),body,iron,1.14).rotation.y=0.20
		elif kind=="marksman":
			var bow:=GEO.cylinder(visual,0.06,1.35,dark,Vector3(0.46,0.90,-0.10),6)
			bow.rotation.z=0.20
			GEO.box(visual,Vector3(0.06,0.06,0.72),bone,Vector3(0.46,0.91,-0.28))
		else:
			GEO.box(visual,Vector3(0.095,0.06,0.63),iron,Vector3(0.46,0.82,-0.36))
			GEO.box(visual,Vector3(0.24,0.07,0.08),dark,Vector3(0.46,0.82,-0.06))
		if boss_style in ["bellkeeper","threadless","sable"]:
			var bronze:=GEO.material(Color("#b49150"),0.1,0.48)
			GEO.cylinder(visual,0.27,0.16,bronze,Vector3(0,1.78,0),8)
			for i in 6:
				var angle:=TAU*float(i)/6
				GEO.box(visual,Vector3(0.08,0.30,0.08),bronze,Vector3(cos(angle)*0.24,1.94,sin(angle)*0.24))
			GEO.cloth_panel(visual,GEO.material(Color("#62414a")),Vector3(0,0.87,0.31),0.78,1.20,0.25)
		if boss_style in ["hart","quarry"]:
			var ivory:=GEO.material(Color("#c7c9bf"))
			var ice:=GEO.material(Color("#9bdcf2"),0.5)
			GEO.box(visual,Vector3(0.28,0.18,0.12),ivory,Vector3(0,1.58,-0.21))
			GEO.sphere(visual,0.065,ice,Vector3(0,1.50,-0.29))
			for side in [-1.0,1.0]:
				var horn:=GEO.cylinder(visual,0.09,0.83,ivory,Vector3(side*0.31,2.00,0.02),6,0.015)
				horn.rotation.z=-side*0.46
				for j in 2:
					var branch:=GEO.cylinder(visual,0.056,0.41,ivory,Vector3(side*(0.42+j*0.11),2.09+j*0.20,0),5,0.01)
					branch.rotation.z=-side*0.82
			GEO.cloth_panel(visual,GEO.material(Color("#42666e")),Vector3(0,0.84,0.31),0.78,1.17,0.23)
		if kind=="brute":
			for side in [-1.0,1.0]:
				GEO.cylinder(visual,0.10,0.43,bone,Vector3(side*0.27,1.81,0),7,0.02).rotation.z=-side*0.52
				GEO.profile_mesh(visual,[Vector2(0.05,0),Vector2(0.22,0.12),Vector2(0.18,0.25),Vector2(0.03,0.31)],iron,Vector3(side*0.34,1.25,0),10)
		if boss_style=="threadless":
			var thread:=GEO.material(Color("#c7a8e6"),0.5)
			for j in 5:
				var a:=TAU*j/5.0
				GEO.cylinder(visual,0.075,0.58,thread,Vector3(cos(a)*0.27,1.95,sin(a)*0.27),6,0.0)
			ART.cloak(visual,body,Vector3(0,0.84,0.34),0.96,1.26,0.35)
		if elite:
			var badge:=GEO.material(Color("#d9ab62"),0.5)
			GEO.box(visual,Vector3(0.64,0.13,0.40),badge,Vector3(0,1.27,0))
	if kiln_family>=0:
		var seal:=GEO.material(KILN.COLORS[kiln_family],0.55,0.3)
		GEO.profile_mesh(visual,[Vector2(0.26,0),Vector2(0.40,0.12),Vector2(0.33,0.22)],seal,Vector3(0,1.22,0),8,0.75)
		if kiln_leader:
			for side in [-1.0,1.0]:
				GEO.cylinder(visual,0.12,0.55,seal,Vector3(side*0.35,1.56,0),7,0.025).rotation.z=side*0.30
		var mark:=TorusMesh.new()
		mark.inner_radius=0.61; mark.outer_radius=0.70; mark.rings=16; mark.ring_segments=4
		GEO.instance(self,mark,seal,Vector3(0,0.085,0)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	GEO.batch_visuals(visual)
	var ring:=TorusMesh.new()
	ring.inner_radius=attack_radius-0.12
	ring.outer_radius=attack_radius
	ring.rings=24
	ring.ring_segments=5
	telegraph=GEO.instance(self,ring,GEO.material(Color("#f06b52"),0.80),Vector3(0,0.09,0))
	telegraph.visible=false
	if boss_style in ["bellkeeper","threadless","sable"]:
		var seal:=TorusMesh.new()
		seal.inner_radius=1.5
		seal.outer_radius=1.78
		seal.rings=32
		seal.ring_segments=5
		seal_visual=GEO.instance(self,seal,GEO.material(Color("#dabe78"),0.8),Vector3(0,0.22,0))
		seal_visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seal_visual.visible=false

func is_creature()->bool:
	return kind in ["burrowling","shellback","spitter"] or boss_style=="gravefault"

func _ellipse(at:Vector3,dimensions:Vector3,mat:Material)->MeshInstance3D:
	var mesh:=GEO.sphere(visual,0.5,mat,at)
	mesh.scale=dimensions
	return mesh

func _limb(a:Vector3,b:Vector3,r:float,mat:Material,tip:float=-1.0)->void:
	var part:=GEO.cylinder(visual,r,a.distance_to(b),mat,(a+b)*0.5,6,tip)
	part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _build_creature(body:Material,dark:Material,bone:Material)->void:
	# Chitin, mandibles and jointed limbs. The wyrm is built from tapered
	# overlapping segments, not a reskin of the humanoid equipment mesh.
	var shell:=GEO.material(tint.darkened(0.18))
	var eye:=GEO.material(Color("#c3d87a"),0.65)
	var wyrm:=boss_style=="gravefault"
	var width:=1.12 if kind=="shellback" else (0.83 if wyrm else 0.62)
	var height:=0.78 if kind=="shellback" else (0.86 if wyrm else 0.46)
	var length:=1.12 if kind=="shellback" else 0.76
	var segments:=6 if wyrm else 2
	for i in segments:
		var f:=float(i)/maxf(1,segments-1)
		var taper:=lerpf(1.0,0.38,f) if wyrm else (1.0 if i==0 else 0.82)
		var z:=-0.12+i*(0.40 if wyrm else 0.46)
		var y:=height*0.68*taper+0.19
		_ellipse(Vector3(0,y,z),Vector3(width,height,length)*taper,body)
		_ellipse(Vector3(0,y+height*0.15*taper,z+0.02),Vector3(width*0.94,height*0.52,length*0.94)*taper,shell)
		if i<segments-1 or not wyrm:
			for side in [-1.0,1.0]:
				var hip:=Vector3(side*width*0.35*taper,y-0.06,z)
				var knee:=Vector3(side*(width*0.66+0.16)*taper,y+0.14,z-0.08)
				var foot:=Vector3(side*(width*0.76+0.20)*taper,0.06,z+0.17)
				_limb(hip,knee,0.075*taper,body)
				_limb(knee,foot,0.07*taper,bone,0.018)
	var head_y:=0.63 if wyrm else 0.34
	_ellipse(Vector3(0,head_y,-0.57),Vector3(width*0.70,height*0.65,0.60),dark)
	for side in [-1.0,1.0]:
		_ellipse(Vector3(side*width*0.24,head_y+0.08,-0.79),Vector3(0.10,0.10,0.10),eye)
		_limb(Vector3(side*0.17,head_y,-0.74),Vector3(side*0.30,head_y-0.03,-1.02),0.09,bone,0.018)
		_limb(Vector3(side*0.30,head_y-0.03,-1.02),Vector3(side*0.12,head_y-0.03,-1.11),0.05,bone,0.0)
		_limb(Vector3(side*0.13,head_y+0.16,-0.56),Vector3(side*0.38,head_y+0.31,-0.93),0.031,dark,0.008)
		if not wyrm:
			_limb(Vector3(side*0.18,head_y,-0.38),Vector3(side*width*0.90,0.08,-0.71),0.065,body,0.018)
	if kind=="spitter":
		_ellipse(Vector3(0,0.61,0.39),Vector3(0.46,0.47,0.68),eye)
	if kind=="shellback":
		for i in 3:
			_ellipse(Vector3(0,0.92,0.10+i*0.24),Vector3(0.70,0.18,0.31),bone)
	if wyrm:
		for i in 5:
			var at:=Vector3(0,0.94-i*0.09,-0.12+i*0.40)
			_limb(at,at+Vector3(0,0.26,0.18),0.11,bone,0.012)

func set_sealed(value:bool)->void:
	shielded=value
	if is_instance_valid(seal_visual): seal_visual.visible=value

func _prepare_attack(target:Vector3,dir:Vector3)->void:
	attack_cycle+=1
	strike_radius=attack_radius
	strike_damage=attack_damage
	strike_type=attack_type
	strike_spell=kind in ["caster","spitter"]
	strike_hazard=false
	var aimed:=kind in ["caster","marksman","spitter"]
	windup=0.75 if kind=="guardian" else 0.58
	if kind in ["brute","shellback"]: windup=0.95
	if kind=="spitter": windup=0.88
	if kind=="marksman": windup=0.92
	if kind=="guardian" and boss_style!="":
		var enraged:=hp/max_hp<0.5
		var heavy:=attack_cycle%2==0
		match boss_style:
			"ossuary":
				aimed=heavy
				strike_spell=heavy
				strike_type="frost" if heavy else "physical"
				strike_radius=2.5 if heavy else 3.4
				windup=1.10 if heavy else 0.85
			"cloister":
				aimed=true
				strike_spell=true
				strike_radius=3.0 if heavy else 1.7
				windup=1.20 if heavy else 0.65
			"bellkeeper":
				var pattern:=attack_cycle%3
				aimed=pattern!=1
				strike_spell=aimed
				strike_type=["void","physical","fire"][pattern]
				strike_radius=[2.4,3.7,3.2][pattern]
				windup=[0.75,1.05,1.35][pattern]
			"quarry":
				aimed=heavy
				strike_spell=heavy
				strike_type="frost" if heavy else "physical"
				strike_radius=2.1 if heavy else 2.8
				windup=1.15 if heavy else 0.65
			"hart":
				var pattern:=attack_cycle%3
				aimed=pattern!=1
				strike_spell=aimed
				strike_type="frost" if aimed else "physical"
				strike_radius=[2.6,3.4,2.9][pattern]
				windup=[0.95,1.05,1.35][pattern]
				strike_hazard=pattern==2 or (hp/max_hp<0.25 and aimed)
			"threadless":
				var pattern:=attack_cycle%3
				aimed=pattern!=0
				strike_spell=aimed
				strike_type="void" if aimed else "physical"
				strike_radius=[4.0,2.1,3.1][pattern]
				windup=[1.25,0.8,1.35][pattern]
				strike_hazard=pattern==2
			"sable":
				var pattern:=attack_cycle%4
				aimed=pattern!=1; strike_spell=aimed
				strike_type=["fire","physical","frost","void"][pattern]
				strike_radius=[2.8,4.2,2.4,3.5][pattern]
				windup=[0.90,1.20,0.75,1.45][pattern]
				strike_hazard=pattern in [0,3]
			"sable_ember","sable_frost","sable_void":
				aimed=heavy; strike_spell=heavy; strike_radius=2.7 if heavy else 1.9; windup=1.0 if heavy else 0.70
				strike_hazard=heavy
			"gravefault":
				aimed=heavy; strike_spell=heavy; strike_type="void" if heavy else "physical"
				strike_radius=3.2 if heavy else 2.4; windup=1.1 if heavy else 0.7
				strike_hazard=heavy
			"castellan":
				strike_type="physical"; aimed=heavy; strike_radius=3.5 if heavy else 2.3; windup=1.25 if heavy else 0.72
			"forge":
				aimed=heavy
				strike_spell=heavy
				strike_radius=3.8 if heavy else 2.5
				windup=1.35 if heavy else 0.85
		if heavy: strike_damage*=1.35
		if enraged:
			windup*=0.78
			strike_radius*=1.12
			strike_damage*=1.12
	if kiln_leader:
		match kiln_family:
			0:
				aimed=true; strike_spell=true; strike_type="fire"
				strike_radius=1.8; windup=0.90; strike_hazard=attack_cycle%2==0
			1:
				aimed=false; strike_type="physical"; strike_radius=2.75; windup=1.05
			2:
				aimed=true; strike_spell=true; strike_type="storm"; strike_radius=1.50; windup=0.67
	target_pos=target if aimed else position+dir.normalized()*0.85
	var ring:=telegraph.mesh as TorusMesh
	if strike_radius>ring.outer_radius:
		ring.outer_radius=strike_radius
		ring.inner_radius=strike_radius-0.12
	else:
		ring.inner_radius=strike_radius-0.12
		ring.outer_radius=strike_radius
	telegraph.visible=true
	telegraph.global_position=Vector3(target_pos.x,0.1,target_pos.z)

func tick(delta: float,target: Vector3,separation: Vector3,world=null) -> Dictionary:
	if not active: return {}
	if shielded:
		telegraph.visible=false
		velocity=Vector3.ZERO
		return {}
	var dir:=Vector3(target.x-position.x,0,target.z-position.z)
	var dist:=dir.length()
	if not alerted and dist>trigger_dist and windup<=0 and recovery<=0: return {}
	var clear:bool=world==null or world.line_open(position,target)
	if dist<trigger_dist and clear: alerted=true
	if not alerted: return {}
	velocity.y=-0.5 if is_on_floor() else maxf(-18.0,velocity.y-delta*24.0)
	velocity.x=0; velocity.z=0
	if windup>0:
		windup-=delta*conditions.move_factor()
		telegraph.global_position=Vector3(target_pos.x,0.10,target_pos.z)
		telegraph.visible=true
		if windup<=0:
			telegraph.visible=false
			recovery=1.35 if kind in ["caster","marksman","spitter"] else 0.85
			if kind=="guardian" and hp/max_hp<0.5: recovery*=0.72
			move_and_slide()
			return {"position":target_pos,"radius":strike_radius,"damage":strike_damage,"type":strike_type,"tags":["spell"] if strike_spell else ["attack"],"hazard":strike_hazard}
	elif recovery>0:
		recovery-=delta*conditions.move_factor()
		telegraph.visible=false
	elif dist<reach and clear and (kind!="guardian" or boss_style=="" or dist<3.5 or attack_cycle%2==1 or boss_style in ["cloister","bellkeeper","hart","threadless","sable"]):
		_prepare_attack(target,dir)
	else:
		nav_delay-=delta
		if clear: nav_heading=dir.normalized()
		elif nav_delay<=0:
			nav_heading=world.path_heading(position,target)
			nav_delay=0.30
		var move:Vector3=(nav_heading+separation*0.25).normalized()
		velocity.x=move.x*speed*conditions.move_factor(); velocity.z=move.z*speed*conditions.move_factor()
		if move.length_squared()>0.001:
			visual.rotation.y=atan2(-move.x,-move.z)
	move_and_slide()
	jiggle+=delta*8
	visual.position.y=sin(jiggle)*0.035 if absf(velocity.x)+absf(velocity.z)>0.2 else 0
	return {}

func damage(amount: float) -> bool:
	alerted=true
	hp=maxf(0.0,hp-amount)
	if hp<=0:
		active=false
		return true
	return false
