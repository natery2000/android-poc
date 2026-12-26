extends Node3D
const GEO = preload("res://scripts/geometry.gd")
const WORLD = preload("res://scripts/world.gd")
const HERO = preload("res://scripts/hero.gd")
const ENEMY = preload("res://scripts/enemy.gd")
const HUD = preload("res://scripts/hud.gd")
const CHARACTER = preload("res://scripts/models/character.gd")
const ITEMS = preload("res://scripts/models/items.gd")
const COMBAT = preload("res://scripts/models/combat.gd")
const SAVE_PATH := "user://gravenwake-v1.json" # Same path so schema-1 saves migrate in place.
const CONDITIONS = preload("res://scripts/models/conditions.gd")
signal hit_resolved(event:Dictionary)
var player_conditions=CONDITIONS.new()
var ward:=0.0
var ward_delay:=0.0

var state = CHARACTER.new()
var rng := RandomNumberGenerator.new()
var zone: Node3D
var world
var hero
var hud
var camera: Camera3D
var enemies: Array = []
var drops: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var stats: Dictionary = {}
var cooldowns: Dictionary = {}
var hp := 100.0
var focus := 50.0
var tonics := 3
var kills := 0
var total := 0
var gate_open := false
var transitioning := false
var test_mode := false
var movement_logged := false
var cast_logged := false
var hit_logged := false
var flash_material: StandardMaterial3D
var bolt_material: StandardMaterial3D

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	state.initialize()
	if not test_mode:
		state.load_from(SAVE_PATH)
	_build_lighting()
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=16.5
	camera.current=true
	add_child(camera)
	var layer:=CanvasLayer.new()
	add_child(layer)
	hud=HUD.new()
	hud.state=state
	layer.add_child(hud)
	hud.ability_requested.connect(_cast)
	hud.inventory_action.connect(_inventory_action)
	hud.talent_requested.connect(_allocate)
	hud.restart_requested.connect(_restart)
	flash_material=GEO.material(Color("#d5bd8c"),0.8)
	bolt_material=GEO.material(Color("#ef9d53"),1.5)
	_build_zone()
	if OS.is_debug_build():
		print("GRAVENWAKE_READY")

func _build_lighting() -> void:
	var ambient:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#121b22")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#bec8ce")
	environment.ambient_light_energy=0.78
	ambient.environment=environment
	add_child(ambient)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-58,-32,0)
	light.light_color=Color("#ffe5c3")
	light.light_energy=1.12
	light.shadow_enabled=true
	light.directional_shadow_max_distance=42
	add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-32,146,0)
	fill.light_color=Color("#9fb6d7")
	fill.light_energy=0.38
	add_child(fill)

func _build_zone() -> void:
	if is_instance_valid(zone):
		remove_child(zone)
		zone.queue_free()
	enemies.clear()
	drops.clear()
	projectiles.clear()
	cooldowns.clear()
	gate_open=false
	kills=0
	rng.seed=state.run_seed+state.depth*17027+state.xp
	zone=Node3D.new()
	add_child(zone)
	world=WORLD.new()
	zone.add_child(world)
	world.build(state.run_seed,state.depth)
	hero=HERO.new()
	hero.position=WORLD.START
	zone.add_child(hero)
	for spawn in world.spawn_plan:
		var enemy=ENEMY.new()
		enemy.configure(spawn.kind,state.depth)
		enemy.position=spawn.pos
		zone.add_child(enemy)
		enemies.append(enemy)
	total=enemies.size()
	stats=state.stats()
	hp=stats.max_health
	focus=stats.max_focus
	ward=stats.ward
	ward_delay=0.0
	player_conditions.active.clear()
	hero.move_speed=stats.move_speed
	tonics=3
	hud.modal=""
	hud.steer=Vector2.ZERO
	hud.held.clear()
	hud.messages.clear()
	hud.note("Clear the ruins and open the descent.")
	hud.note("Depth %d — The Broken Court" % state.depth)
	_camera_follow(1.0)
	transitioning=false
	_refresh_hud()

func _camera_follow(weight:float) -> void:
	var target:Vector3=hero.global_position+Vector3(0,0,-1.6)
	camera.position=camera.position.lerp(target+Vector3(0,17,14),weight)
	camera.look_at(Vector3(camera.position.x,camera.position.y-17,camera.position.z-14),Vector3.UP)

func _process(delta:float) -> void:
	if is_instance_valid(hero):
		_camera_follow(1.0-exp(-delta*8.0))
		_refresh_hud()

func _physics_process(delta:float) -> void:
	if not is_instance_valid(hero) or transitioning:
		return
	if hud.modal!="" or hp<=0:
		hero.move_input=Vector2.ZERO
		return
	var direction:=Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): direction.x-=1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): direction.x+=1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): direction.y-=1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): direction.y+=1
	var pads:=Input.get_connected_joypads()
	if not pads.is_empty():
		var pad:=pads[0]
		var stick:=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		if stick.length()>0.17: direction+=stick
	hero.move_input=(direction+hud.steer).limit_length()
	hero.move_speed=stats.move_speed*player_conditions.move_factor()
	if not movement_logged and _distance(hero.position,WORLD.START)>0.75:
		movement_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_MOVED")
	for id in cooldowns:
		cooldowns[id]=maxf(0,float(cooldowns[id])-delta)
	focus=minf(stats.max_focus,focus+delta*float(stats.focus_regen))
	var dot:float=player_conditions.tick(delta)
	if dot>0: _apply_player_damage(dot)
	if hp<=0: return
	hp=minf(stats.max_health,hp+delta*float(stats.life_regen))
	ward_delay=maxf(0,ward_delay-delta)
	if ward_delay<=0: ward=minf(stats.ward,ward+float(stats.ward)*delta*0.32)
	for id in COMBAT.SKILLS:
		var key:int={"arc":KEY_1,"lance":KEY_2,"rime":KEY_3,"storm":KEY_4,"dash":KEY_SPACE,"tonic":KEY_Q}[id]
		if hud.is_held(id) or Input.is_physical_key_pressed(key):
			_cast(id)
	_update_projectiles(delta)
	_update_enemies(delta)
	_update_drops(delta)
	if gate_open and _distance(hero.position,WORLD.GATE)<1.9 and hp>0:
		transitioning=true
		call_deferred("_advance")

func _distance(a:Vector3,b:Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _nearest(radius:float) -> Variant:
	var best:Variant=null
	var limit:=radius
	for enemy in enemies:
		var distance:=_distance(hero.position,enemy.position)
		if enemy.active and distance<limit:
			best=enemy
			limit=distance
	return best

func _flat_dir(a:Vector3,b:Vector3) -> Vector3:
	return Vector3(b.x-a.x,0,b.z-a.z).normalized()

func _cast(id:String) -> void:
	if not COMBAT.SKILLS.has(id) or transitioning or hp<=0 or hud.modal!="":
		return
	var skill:Dictionary=COMBAT.SKILLS[id]
	if float(cooldowns.get(id,0))>0 or focus<float(skill.cost):
		return
	if id=="tonic" and (tonics<=0 or hp>=stats.max_health-0.1):
		return
	focus-=float(skill.cost)
	cooldowns[id]=COMBAT.cooldown(id,stats)
	var direction:Vector3=hero.aim
	var target=_nearest(float(skill.range))
	if target!=null:
		direction=_flat_dir(hero.position,target.position)
	if id=="arc":
		hero.strike(direction)
		_pulse(hero.position,3.1,Color("#e8d3a6"))
		for enemy in enemies.duplicate():
			if _distance(hero.position,enemy.position)<=float(skill.range):
				var heading:=_flat_dir(hero.position,enemy.position)
				if direction.dot(heading)>-0.1:
					_hit(enemy,id)
	elif id=="lance":
		hero.strike(direction)
		var node:=Node3D.new()
		zone.add_child(node)
		node.position=hero.position+Vector3(0,0.85,0)+direction*0.65
		GEO.sphere(node,0.20,bolt_material,Vector3.ZERO)
		var tail:=GEO.box(node,Vector3(0.13,0.13,0.82),bolt_material,Vector3(0,0,0.38))
		node.rotation.y=atan2(-direction.x,-direction.z)
		tail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		projectiles.append({"node":node,"direction":direction,"remaining":1.25,"source":stats.duplicate(true),"packet":COMBAT.packet(id,stats)})
	elif id=="dash":
		if hero.move_input.length()>0.15:
			direction=Vector3(hero.move_input.x,0,hero.move_input.y).normalized()
		hero.begin_dash(direction)
		_pulse(hero.position,1.55,Color("#83d8cd"))
		for enemy in enemies.duplicate():
			if _distance(hero.position,enemy.position)<2.1:
				_hit(enemy,id)
	elif id=="rime":
		hero.strike(direction)
		_pulse(hero.position,float(skill.range),Color("#94d6ef"))
		for enemy in enemies.duplicate():
			if _distance(hero.position,enemy.position)<=float(skill.range):
				_hit(enemy,id)
	elif id=="storm":
		hero.strike(direction)
		var visited:Array=[]
		var origin:Vector3=hero.position
		for i in 3:
			var closest:Variant=null
			var limit:float=float(skill.range) if i==0 else 5.0
			for enemy in enemies:
				var distance:=_distance(origin,enemy.position)
				if enemy not in visited and distance<=limit:
					closest=enemy
					limit=distance
			if closest==null: break
			visited.append(closest)
			_beam(origin,closest.position)
			origin=closest.position
			_hit(closest,id,pow(0.88,i))
	else:
		tonics-=1
		hp=minf(stats.max_health,hp+stats.max_health*0.45)
		_pulse(hero.position,1.8,Color("#83d8cd"))
	if OS.is_debug_build() and id in ["rime","storm"]: print("GRAVENWAKE_SKILL ",id)
	if not cast_logged:
		cast_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_CAST")

func _update_projectiles(delta:float) -> void:
	for i in range(projectiles.size()-1,-1,-1):
		var p:Dictionary=projectiles[i]
		var node:Node3D=p.node
		node.position+=p.direction*17.0*delta
		p.remaining=float(p.remaining)-delta
		var consumed:=false
		for enemy in enemies.duplicate():
			if _distance(node.position,enemy.position)<0.9:
				_hit(enemy,"lance",1.0,p.source,p.packet)
				consumed=true
				break
		if consumed or p.remaining<=0 or absf(node.position.x)>WORLD.HALF_X or absf(node.position.z)>WORLD.HALF_Z:
			node.queue_free()
			projectiles.remove_at(i)

func _update_enemies(delta:float) -> void:
	for enemy in enemies.duplicate():
		if hp<=0: break
		if not enemy.active: continue
		var dot:float=enemy.conditions.tick(delta)
		if dot>0 and enemy.damage(dot):
			_kill(enemy)
			continue
		var separation:=Vector3.ZERO
		for other in enemies:
			if other==enemy: continue
			var dist:=_distance(enemy.position,other.position)
			if dist<1.2 and dist>0.02:
				separation+=_flat_dir(other.position,enemy.position)*(1.2-dist)
		var strike:Dictionary=enemy.tick(delta,hero.position,separation)
		if not strike.is_empty() and hero.dash_time<=0 and _distance(hero.position,strike.position)<float(strike.radius):
			_damage_player(float(strike.damage),str(strike.type),enemy.offense,strike.tags)
			_pulse(strike.position,float(strike.radius),Color("#e47759"))

func _damage_player(amount:float,type:="physical",source:Dictionary={},tags:Array=["attack"])->void:
	var target:=stats.duplicate()
	target.damage_taken_inc=player_conditions.damage_taken()
	var result:=COMBAT.resolve({type:amount},source,target,tags,rng,not source.is_empty())
	hit_resolved.emit({"source":"enemy","target":"player","result":result,"skill":"enemy_attack"})
	if result.missed: return
	if result.amount>0 and not source.is_empty():
		var applied:Array[String]=player_conditions.apply_hit(result,0.18,0.0,rng)
		for id in applied: hud.note(CONDITIONS.LABELS[id]+" inflicted")
	_apply_player_damage(result.amount)

func _apply_player_damage(amount:float)->void:
	if amount<=0 or hp<=0: return
	ward_delay=3.0
	var absorbed:=minf(ward,amount)
	ward-=absorbed
	hp=maxf(0,hp-maxf(0,amount-absorbed))
	hud.hit_flash=0.65
	if hp<=0:
		hero.move_input=Vector2.ZERO
		hud.held.clear()
		hud.modal="death"
		_save()

func _hit(enemy,id:String,factor:=1.0,source:Dictionary={},snapshot:Dictionary={})->void:
	if not is_instance_valid(enemy) or not enemy.active: return
	var attacker:Dictionary=stats if source.is_empty() else source
	var components:Dictionary=COMBAT.packet(id,attacker) if snapshot.is_empty() else snapshot.duplicate()
	for type in components: components[type]*=factor
	var defense:Dictionary=enemy.defenses.duplicate()
	defense.damage_taken_inc=enemy.conditions.damage_taken()
	var result:=COMBAT.resolve(components,attacker,defense,COMBAT.SKILLS[id].tags,rng)
	hit_resolved.emit({"source":"player","target":enemy.label_name,"result":result,"skill":id})
	if result.missed:
		_float_text(enemy.position+Vector3(0,2.1,0),"MISS",Color("#b9b9b9"))
		return
	if result.amount<=0: return
	var dealt:float=minf(float(enemy.hp),result.amount)
	var died:bool=enemy.damage(result.amount)
	hp=minf(stats.max_health,hp+dealt*float(attacker.get("leech",0)))
	var damage_label: String=str(roundi(result.amount))
	if result.blocked: damage_label+=" BLOCK"
	_float_text(enemy.position+Vector3(0,2.1,0),damage_label,Color("#ffd29c") if result.critical else Color("#dddcd4"))
	if not hit_logged:
		hit_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_HIT")
	if died:
		_kill(enemy)
	else:
		var applied:Array[String]=enemy.conditions.apply_hit(result,float(COMBAT.SKILLS[id].ailment)+float(attacker.get("ailment_chance",0)),float(attacker.get("ailment_inc",0)),rng)
		for condition in applied:
			_float_text(enemy.position+Vector3(0,2.7,0),CONDITIONS.LABELS[condition],CONDITIONS.COLORS[condition])

func _kill(enemy)->void:
	if enemy not in enemies: return
	kills+=1
	var position:Vector3=enemy.position
	var boss:bool=enemy.kind=="guardian"
	var levels:int=state.award_xp(enemy.reward+state.depth-1)
	state.dust+=2 if boss else 1
	if boss:
		state.shards+=2
		state.sigils+=1
	elif kills%5==0:
		state.shards+=1
	if levels>0:
		_recalculate(true)
		hud.note("Level %d — talent point earned" % state.level)
	if kills%4==0:
		tonics=mini(3,tonics+1)
	if boss or kills==1 or rng.randf()<0.65:
		var rarity: int=2 if boss else (1 if kills==1 else -1)
		_spawn_drop(ITEMS.roll(rng,mini(500,state.depth+int(state.level/3.0)),rarity),position)
	enemies.erase(enemy)
	enemy.queue_free()
	if enemies.is_empty():
		gate_open=true
		world.unlock_gate()
		hud.note("The gate is open. Descend to the next depth.")
	_save()

func _spawn_drop(item:Dictionary,position:Vector3) -> void:
	var node:=Node3D.new()
	zone.add_child(node)
	node.position=Vector3(position.x,0.20,position.z)
	var color:Color=ITEMS.COLORS[int(item.rarity)]
	var mat:=GEO.material(color,0.78)
	var crystal:=GEO.box(node,Vector3(0.38,0.38,0.38),mat,Vector3(0,0.3,0))
	crystal.rotation_degrees=Vector3(45,45,25)
	GEO.cylinder(node,0.035,1.6,mat,Vector3(0,0.78,0),6)
	drops.append({"node":node,"item":item,"crystal":crystal})

func _update_drops(delta:float) -> void:
	for i in range(drops.size()-1,-1,-1):
		var drop:Dictionary=drops[i]
		drop.crystal.rotation.y+=delta*1.4
		if _distance(hero.position,drop.node.position)<1.85 and state.pickup(drop.item):
			hud.note("Acquired: "+str(drop.item.name))
			drop.node.queue_free()
			drops.remove_at(i)
			_save()
			if OS.is_debug_build(): print("GRAVENWAKE_LOOT")

func _pulse(position:Vector3,radius:float,color:Color) -> void:
	var ring:=TorusMesh.new()
	ring.inner_radius=radius*0.88
	ring.outer_radius=radius
	ring.rings=32
	ring.ring_segments=6
	var fx:=GEO.instance(zone,ring,GEO.material(color,0.9),Vector3(position.x,0.15,position.z))
	fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.scale=Vector3(0.4,1,0.4)
	var tween:=fx.create_tween()
	tween.tween_property(fx,"scale",Vector3.ONE,0.17)
	tween.tween_interval(0.06)
	tween.tween_callback(fx.queue_free)

func _beam(a:Vector3,b:Vector3)->void:
	var start:=a+Vector3(0,1.05,0)
	var end:=b+Vector3(0,1.05,0)
	var length:=start.distance_to(end)
	if length<0.01: return
	var bolt:=GEO.box(zone,Vector3(0.075,0.075,length),GEO.material(Color("#f5da83"),1.8),(start+end)*0.5)
	bolt.look_at(end,Vector3.UP)
	bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween:=bolt.create_tween()
	tween.tween_interval(0.18)
	tween.tween_callback(bolt.queue_free)

func _float_text(position:Vector3,value:String,color:Color) -> void:
	var label:=Label3D.new()
	label.text=value
	label.font_size=48
	label.pixel_size=0.011
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=color
	label.outline_size=8
	label.position=position
	zone.add_child(label)
	var tween:=label.create_tween().set_parallel(true)
	tween.tween_property(label,"position",position+Vector3(0,0.9,0),0.55)
	tween.tween_property(label,"modulate:a",0.0,0.55)
	tween.chain().tween_callback(label.queue_free)

func _recalculate(heal:bool=false) -> void:
	var old_hp:float=stats.get("max_health",100)
	var old_focus:float=stats.get("max_focus",50)
	var old_ward:float=stats.get("ward",0)
	stats=state.stats()
	hero.move_speed=stats.move_speed
	hp=clampf(hp+maxf(0,float(stats.max_health)-old_hp),0,stats.max_health)
	focus=clampf(focus+maxf(0,float(stats.max_focus)-old_focus),0,stats.max_focus)
	ward=clampf(ward+maxf(0,float(stats.ward)-old_ward),0,stats.ward)
	if heal:
		hp=stats.max_health
		focus=stats.max_focus
		ward=stats.ward

func _inventory_action(action:String,index:int) -> void:
	var result:=false
	match action:
		"equip": result=state.equip(index)
		"salvage": result=state.salvage(index)
		"temper","inscribe","refine","ascend": result=state.craft(index,action,rng)
		"unequip":
			if index>=0 and index<ITEMS.SLOTS.size(): result=state.unequip(ITEMS.SLOTS[index])
	if result:
		_recalculate()
		_save()
		hud.note("Equipment updated" if action in ["equip","unequip"] else ("Item salvaged" if action=="salvage" else ITEMS.CRAFTS[action].label+" completed"))
	else:
		hud.note("Action unavailable")

func _allocate(id:String) -> void:
	if state.allocate(id):
		_recalculate()
		_save()
		hud.note("Talent unlocked")

func _advance() -> void:
	state.depth+=1
	_save()
	_build_zone()

func _restart() -> void:
	if hp<=0 and not transitioning:
		transitioning=true
		call_deferred("_build_zone")

func _save() -> void:
	if not test_mode:
		if not state.save_to(SAVE_PATH):
			push_warning("Could not save character")

func _refresh_hud() -> void:
	hud.health=hp
	hud.max_health=stats.max_health
	hud.focus=focus
	hud.max_focus=stats.max_focus
	hud.ward=ward
	hud.max_ward=stats.ward
	hud.player_status=player_conditions.names()
	hud.tonics=tonics
	hud.total=total
	hud.alive=enemies.size()
	hud.cooldowns=cooldowns
	hud.gate_open=gate_open
	hud.minimap_player=Vector2(hero.position.x,hero.position.z)
	hud.minimap_enemies.clear()
	hud.minimap_loot.clear()
	for enemy in enemies:
		hud.minimap_enemies.append(Vector2(enemy.position.x,enemy.position.z))
	for drop in drops:
		hud.minimap_loot.append(Vector2(drop.node.position.x,drop.node.position.z))
	var target=_nearest(8.5)
	hud.target_name="" if target==null else target.label_name
	hud.target_ratio=0.0 if target==null else target.hp/target.max_hp
	hud.target_boss=target!=null and target.kind=="guardian"
	hud.target_status="" if target==null else target.conditions.names()
