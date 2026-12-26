extends CharacterBody3D
const GEO = preload("res://scripts/geometry.gd")
const CONDITIONS = preload("res://scripts/models/conditions.gd")
var conditions=CONDITIONS.new()
var defenses:Dictionary={}
var offense:Dictionary={}
var attack_type:="physical"
var kind := "stalker"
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

func configure(type: String,depth: int) -> void:
	kind=type
	var factor:=1.0+0.20*(depth-1)
	if type=="caster":
		label_name="Hollow Seer"; max_hp=27*factor; attack_damage=14*factor; speed=2.0; reward=11; reach=6.5; attack_radius=1.65; tint=Color("#8f709e")
	elif type=="guardian":
		label_name="The Gatebound"; max_hp=145*factor; attack_damage=22*factor; speed=1.9; reward=35; reach=3.2; attack_radius=2.9; tint=Color("#b98953")
	else:
		label_name="Cinder Stalker"; max_hp=37*factor; attack_damage=10*factor; speed=2.8; reward=8; reach=1.65; attack_radius=1.7; tint=Color("#b75f48")
	hp=max_hp
	defenses={"armor":3.0*factor,"evasion":maxf(0,depth-1)*1.5}
	offense={"accuracy":105.0+depth*2,"crit_chance":0.025,"crit_multiplier":1.4}
	if kind=="caster":
		attack_type="fire"
		defenses={"fire_res":0.24,"frost_res":-0.10,"evasion":maxf(0,depth-1)*2.0}
	elif kind=="guardian":
		attack_type="void"
		defenses={"armor":10.0*factor,"fire_res":0.15,"frost_res":0.15,"storm_res":0.15,"void_res":0.25,"block":0.10,"evasion":maxf(0,depth-1)}

func _ready() -> void:
	collision_layer=2
	collision_mask=1
	var bounds:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	var scale_factor:=1.5 if kind=="guardian" else 1.0
	shape.radius=0.45*scale_factor
	shape.height=1.5*scale_factor
	bounds.shape=shape
	bounds.position.y=0.76*scale_factor
	add_child(bounds)
	visual=Node3D.new()
	visual.scale=Vector3.ONE*scale_factor
	add_child(visual)
	var body:=GEO.material(tint)
	var dark:=GEO.material(Color("#3c3035"))
	var bone:=GEO.material(Color("#c4b6a0"))
	var glow:=GEO.material(Color("#f19c6b"),0.65)
	GEO.cylinder(visual,0.28,0.65,body,Vector3(0,0.92,0),7,0.42)
	GEO.sphere(visual,0.25,bone,Vector3(0,1.48,0))
	GEO.box(visual,Vector3(0.38,0.10,0.10),dark,Vector3(0,1.53,-0.23))
	for side in [-1.0,1.0]:
		GEO.sphere(visual,0.055,glow,Vector3(side*0.12,1.53,-0.275))
		GEO.cylinder(visual,0.12,0.57,dark,Vector3(side*0.19,0.34,0),6,0.16)
		var arm:=GEO.cylinder(visual,0.13,0.61,body,Vector3(side*0.49,0.88,-0.04),6,0.21)
		arm.rotation.z=side*0.33
		GEO.cylinder(visual,0.10,0.45,bone,Vector3(side*0.20,1.79,0),5,0.0).rotation.z=side*0.27
	if kind=="caster":
		GEO.cylinder(visual,0.045,1.73,dark,Vector3(0.63,0.88,0),8)
		GEO.sphere(visual,0.21,GEO.material(Color("#d0a9e9"),0.8),Vector3(0.63,1.82,0))
	if kind=="guardian":
		GEO.box(visual,Vector3(0.32,0.22,1.13),bone,Vector3(0.69,0.87,-0.22))
		GEO.box(visual,Vector3(0.90,0.18,0.5),body,Vector3(0,1.1,0.14))
	var ring:=TorusMesh.new()
	ring.inner_radius=attack_radius-0.12
	ring.outer_radius=attack_radius
	ring.rings=24
	ring.ring_segments=5
	telegraph=GEO.instance(self,ring,GEO.material(Color("#f06b52"),0.80),Vector3(0,0.09,0))
	telegraph.visible=false

func tick(delta: float,target: Vector3,separation: Vector3) -> Dictionary:
	if not active:
		return {}
	var dir:=Vector3(target.x-position.x,0,target.z-position.z)
	var dist:=dir.length()
	velocity.y=-0.5 if is_on_floor() else maxf(-18.0,velocity.y-delta*24.0)
	velocity.x=0; velocity.z=0
	if windup>0:
		windup-=delta*conditions.move_factor()
		telegraph.global_position=Vector3(target_pos.x,0.10,target_pos.z)
		telegraph.visible=true
		if windup<=0:
			telegraph.visible=false
			recovery=1.35 if kind=="caster" else 0.85
			move_and_slide()
			return {"position":target_pos,"radius":attack_radius,"damage":attack_damage,"type":attack_type,"tags":["spell"] if kind=="caster" else ["attack"]}
	elif recovery>0:
		recovery-=delta*conditions.move_factor()
		telegraph.visible=false
	elif dist<reach:
		windup=0.75 if kind=="guardian" else 0.58
		telegraph.visible=true
		target_pos=target if kind=="caster" else position+dir.normalized()*0.85
		telegraph.global_position=Vector3(target_pos.x,0.1,target_pos.z)
	elif dist<trigger_dist:
		var move:= (dir.normalized() + separation*0.65).normalized()
		velocity.x=move.x*speed*conditions.move_factor(); velocity.z=move.z*speed*conditions.move_factor()
		if dist>0.1:
			visual.rotation.y=atan2(-dir.x,-dir.z)
	move_and_slide()
	jiggle+=delta*8
	visual.position.y=sin(jiggle)*0.035 if absf(velocity.x)+absf(velocity.z)>0.2 else 0
	return {}

func damage(amount: float) -> bool:
	hp=maxf(0.0,hp-amount)
	if hp<=0:
		active=false
		return true
	return false
