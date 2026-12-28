extends Node3D
const SOUND=preload("res://scripts/soundscape.gd")
var sound:Node
const FX=preload("res://scripts/effects.gd")
var effects:Array[MeshInstance3D]=[]
var last_impact:=-1.0
const MAX_EFFECTS:=42
const GEO = preload("res://scripts/geometry.gd")
const WORLD = preload("res://scripts/world.gd")
const MAPS=preload("res://scripts/models/maps.gd")
const DUNGEONS=preload("res://scripts/models/dungeons.gd")
const HERO = preload("res://scripts/hero.gd")
const ENEMY = preload("res://scripts/enemy.gd")
const HUD = preload("res://scripts/hud.gd")
const CHARACTER = preload("res://scripts/models/character.gd")
const ITEMS = preload("res://scripts/models/items.gd")
const COMBAT = preload("res://scripts/models/combat.gd")
const PROFILES=preload("res://scripts/models/profiles.gd")
var active_slot:=0
var save_blocked:=false
const CONDITIONS = preload("res://scripts/models/conditions.gd")
const KILN=preload("res://scripts/models/kiln.gd")
var kiln_remaining:Array=[0,0,0]
var sable_stage:=0
var sable_active:=false
var sable_timer:=0.0
var sable_remaining:=0
var sable_done:=false
const BOOK=preload("res://scripts/models/skillbook.gd")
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
const MAX_PROJECTILES:=96
const PROJECTILE_CELL:=4.0
var projectile_batches:Dictionary={}
var combat_clock:=0.0
var repeated_logged:Dictionary={}
var loom_active:=false
var loom_done:=false
var loom_risk:=false
var loom_progress:=0.0
var loom_wave:=0
var loom_remaining:=0
var loom_timer:=0.0
var fault_stage:=0
var fault_remaining:=0
var fault_done:=false
var fault_timer:=0.0
var cast_counts:Dictionary={}

var fields:Array[Dictionary]=[]
var oath_stage:=0
var oath_remaining:=0
var oath_banked:=false
var in_hideout:=true
var in_arena:=false
var arena_kind:="bellkeeper"
var arena_level:=6
var oath_countdown:=0.0
var oath_spawns:Array[Vector3]=[]
var oath_warnings:Array[Node3D]=[]
var hunt_traces:Array[int]=[]
var hunt_quarry:Variant=null
var hunt_done:=false
var hazards:Array[Dictionary]=[]
var arena_boss:Variant=null
var arena_phase:=0
var arena_shield:=0
var arena_done:=false
var stats: Dictionary = {}
var cooldowns: Dictionary = {}
var hp := 100.0
var focus := 50.0
var tonics := 3
var kills := 0
var total := 0
var gate_open := false
var boss_defeated:=false
var gate_prompted:=false
var seen_tiles:Dictionary={}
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
		active_slot=PROFILES.active_slot()
		var path:=PROFILES.path(active_slot)
		if FileAccess.file_exists(path): save_blocked=not state.load_from(path)
		else: state.save_to(path)
	sound=SOUND.new(); add_child(sound)
	_build_lighting()
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=40.0
	camera.near=0.3
	camera.far=90.0
	camera.current=true
	add_child(camera)
	var layer:=CanvasLayer.new()
	add_child(layer)
	hud=HUD.new()
	hud.state=state
	hud.map_selection=state.map_tier
	layer.add_child(hud)
	hud.ability_requested.connect(_cast)
	hud.inventory_action.connect(_inventory_action)
	hud.talent_requested.connect(_allocate)
	hud.talent_refund_requested.connect(_refund)
	hud.skill_bind_requested.connect(_bind_skill)
	hud.support_requested.connect(_toggle_support)
	hud.restart_requested.connect(_restart)
	hud.map_requested.connect(_enter_map)
	hud.home_requested.connect(_request_home)
	hud.teleport_end_requested.connect(_teleport_end)
	hud.menu_requested.connect(_open_menu)
	hud.profile_requested.connect(_switch_profile)
	hud.oath_requested.connect(_oath_action)
	hud.exalt_requested.connect(_exalt_skill)
	hud.kiln_requested.connect(_craft_kiln)
	hud.anneal_requested.connect(_craft_anneal)
	hud.exchange_requested.connect(_exchange_kiln)
	hud.audio_requested.connect(sound.toggle)
	flash_material=GEO.material(Color("#d5bd8c"),0.8)
	bolt_material=GEO.material(Color("#ef9d53"),1.5)
	_build_zone()
	if OS.is_debug_build() or test_mode:
		print("GRAVENWAKE_READY")

func _build_lighting() -> void:
	var ambient:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color.BLACK
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#b8c4cb")
	environment.ambient_light_energy=0.64
	ambient.environment=environment
	add_child(ambient)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-58,-32,0)
	light.light_color=Color("#e6d7c4")
	light.light_energy=1.45
	light.shadow_enabled=true
	light.directional_shadow_max_distance=42
	add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-32,146,0)
	fill.light_color=Color("#9eafc4")
	fill.light_energy=0.32
	add_child(fill)

func _build_zone() -> void:
	if is_instance_valid(zone):
		remove_child(zone)
		zone.queue_free()
	enemies.clear()
	kiln_remaining=[0,0,0]
	sable_stage=0; sable_active=false; sable_timer=0.0; sable_remaining=0; sable_done=false
	drops.clear()
	projectiles.clear()
	projectile_batches.clear()
	effects.clear()
	combat_clock=0.0
	last_impact=-1.0
	cast_counts.clear()
	repeated_logged.clear()
	loom_active=false; loom_done=false; loom_risk=false; loom_progress=0.0; loom_wave=0; loom_remaining=0; loom_timer=0.0
	fault_stage=0; fault_remaining=0; fault_done=false; fault_timer=0.0
	fields.clear()
	hazards.clear()
	hunt_traces.clear()
	hunt_quarry=null
	hunt_done=false
	oath_countdown=0.0
	oath_spawns.clear()
	oath_warnings.clear()
	oath_stage=0
	oath_remaining=0
	oath_banked=false
	arena_boss=null
	arena_phase=0
	arena_shield=0
	arena_done=false
	cooldowns.clear()
	gate_open=false
	boss_defeated=false
	gate_prompted=false
	seen_tiles.clear()
	kills=0
	rng.seed=state.run_seed+state.map_tier*17027+state.expedition*65537+state.xp
	zone=Node3D.new()
	add_child(zone)
	world=WORLD.new()
	zone.add_child(world)
	if in_hideout:
		world.build_hideout(state.run_seed)
	elif in_arena:
		arena_level=MAPS.boss_level(state.map_unlocked,arena_kind)
		world.build_arena(state.run_seed,state.sable_attempts if arena_kind=="sable" else (state.hart_attempts if arena_kind=="hart" else (state.threadless_attempts if arena_kind=="threadless" else state.pinnacle_attempts)),arena_level,arena_kind)
	else:
		world.build(state.run_seed,state.map_tier,state.route,state.expedition)
	hero=HERO.new()
	hero.position=world.start_pos
	hero.respawn_pos=world.start_pos
	zone.add_child(hero)
	for spawn in world.spawn_plan:
		var enemy=ENEMY.new()
		enemy.configure(spawn.kind,arena_level if in_arena else MAPS.area_level(state.map_tier),world.risk,spawn.get("elite",false),spawn.get("boss_style",""))
		if spawn.has("kiln_family"):
			enemy.mark_kiln(int(spawn.kiln_family),bool(spawn.kiln_leader))
			kiln_remaining[int(spawn.kiln_family)]+=1
		enemy.position=spawn.pos
		zone.add_child(enemy)
		enemies.append(enemy)
		if in_arena: arena_boss=enemy; enemy.encounter="pinnacle"
	total=enemies.size()
	stats=state.stats()
	hp=stats.max_health
	focus=stats.max_focus
	ward=stats.ward
	ward_delay=0.0
	player_conditions.active.clear()
	hero.move_speed=stats.move_speed
	_update_weapon_visual()
	tonics=3
	hud.modal=""
	hud.steer=Vector2.ZERO
	hud.held.clear()
	hud.messages.clear()
	if in_hideout:
		pass
		if OS.is_debug_build(): print("GRAVENWAKE_HIDEOUT")
	elif in_arena:
		hud.note(world.zone_name)
		if OS.is_debug_build(): print("GRAVENWAKE_SABLE " if arena_kind=="sable" else ("GRAVENWAKE_THREADLESS " if arena_kind=="threadless" else ("GRAVENWAKE_HART " if arena_kind=="hart" else "GRAVENWAKE_PINNACLE ")),state.sable_attempts if arena_kind=="sable" else (state.hart_attempts if arena_kind=="hart" else (state.threadless_attempts if arena_kind=="threadless" else state.pinnacle_attempts)))
	else:
		hud.note(world.zone_name)
		if OS.is_debug_build(): print("GRAVENWAKE_MAP ",state.map_tier," ",state.route)
	if state.refunded_tree:
		hud.note("Disciplines rebuilt — all talent points refunded.")
		state.refunded_tree=false
		_save()
	if state.maps_migrated:
		hud.note("Your former depth became map tier %d." % state.map_unlocked)
		state.maps_migrated=false
		_save()
	hud.map_tiles=world.tiles
	hud.map_outline=world.geometry
	hud.map_gate=Vector2(world.gate_pos.x,world.gate_pos.z)
	hud.zone_name=world.zone_name
	hud.required=world.required_kills
	hud.route_name=world.risk.name
	_camera_follow(1.0)
	transitioning=false
	_refresh_hud()
	if save_blocked: hud.note("Save unavailable. Use MENU to choose another slot.")

func _camera_follow(weight:float) -> void:
	# Perspective rather than parallel projection: nearby silhouettes have
	# physical depth, distant corridors recede. No yaw keeps touch axes aligned.
	var target:Vector3=hero.global_position+Vector3(0,0,-1.8)
	var offset:=Vector3(0,17.8,14.6)
	camera.position=camera.position.lerp(target+offset,weight)
	camera.look_at(camera.position-offset,Vector3.UP)

func _process(delta:float) -> void:
	if is_instance_valid(hero) and not transitioning:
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
	sound.footsteps(delta,hero.move_input.length()>0.15)
	hero.move_speed=stats.move_speed*player_conditions.move_factor()
	if not movement_logged and _distance(hero.position,world.start_pos)>0.75:
		movement_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_MOVED")
	combat_clock+=delta
	for id in cooldowns:
		cooldowns[id]=maxf(0,float(cooldowns[id])-delta)
	focus=minf(stats.max_focus,focus+delta*float(stats.focus_regen))
	var dot:float=player_conditions.tick(delta)
	if dot>0: _apply_player_damage(dot)
	if hp<=0: return
	hp=minf(stats.max_health,hp+delta*float(stats.life_regen))
	ward_delay=maxf(0,ward_delay-delta)
	if ward_delay<=0: ward=minf(stats.ward,ward+float(stats.ward)*delta*0.32)
	for id in ["arc","lance","rime","storm","dash","tonic"]:
		var key:int={"arc":KEY_1,"lance":KEY_2,"rime":KEY_3,"storm":KEY_4,"dash":KEY_SPACE,"tonic":KEY_Q}[id]
		if hud.is_held(id) or Input.is_physical_key_pressed(key):
			_cast(id)
	if in_hideout: return
	_update_projectiles(delta)
	_update_fields(delta)
	_update_oath(delta)
	_update_enemies(delta)
	if hp<=0: return
	_update_hazards(delta)
	_update_drops(delta)
	if not in_arena:
		_update_hunt()
		_update_loom(delta)
		_update_fault(delta)
		_update_sable(delta)
	if gate_open and hp>0 and _distance(hero.position,world.gate_pos)<1.65:
		if OS.is_debug_build(): print("GRAVENWAKE_AUTO_EXIT")
		_go_home()

func _distance(a:Vector3,b:Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _nearest(radius:float) -> Variant:
	var best:Variant=null
	var limit:=radius
	for enemy in enemies:
		var distance:=_distance(hero.position,enemy.position)
		if enemy.active and distance<limit and world.line_open(hero.position,enemy.position):
			best=enemy
			limit=distance
	return best

func _flat_dir(a:Vector3,b:Vector3) -> Vector3:
	return Vector3(b.x-a.x,0,b.z-a.z).normalized()

func _cast(action:String)->void:
	var id:String=state.action_skill(action)
	if not COMBAT.SKILLS.has(id) or transitioning or hp<=0 or hud.modal!="" or (in_hideout and id!="dash"): return
	if id not in ["tonic","dash"] and id not in state.loadout: return
	var skill:Dictionary=COMBAT.SKILLS[id]
	if float(cooldowns.get(id,0))>0: return
	var plan:Dictionary=state.skill_profile(id,stats)
	if focus<float(plan.cost): return
	if id=="tonic" and (tonics<=0 or hp>=stats.max_health-0.1): return
	focus-=float(plan.cost)
	cooldowns[id]=plan.cooldown
	sound.cast(id)
	cast_counts[id]=int(cast_counts.get(id,0))+1
	if hud.is_held(action) and cast_counts[id]>=2 and not repeated_logged.has(id):
		repeated_logged[id]=true
		if OS.is_debug_build(): print("GRAVENWAKE_HOLD_REPEAT ",id)
	var direction:Vector3=hero.aim
	var target=_nearest(float(plan.range))
	if target!=null:
		var aimed:=_flat_dir(hero.position,target.position)
		if aimed.length_squared()>0.001: direction=aimed
	if id=="tonic":
		tonics-=1
		hp=minf(stats.max_health,hp+stats.max_health*0.45)
		_pulse(hero.position,1.8,Color("#83d8cd"))
	elif id=="dash":
		if hero.move_input.length()>0.15:
			direction=Vector3(hero.move_input.x,0,hero.move_input.y).normalized()
		hero.begin_dash(direction)
		_pulse(hero.position,1.55,Color("#83d8cd"))
		for enemy in enemies.duplicate():
			if _distance(hero.position,enemy.position)<2.1*_area_scale(plan,skill) and world.line_open(hero.position,enemy.position):
				_hit_plan(enemy,plan)
	elif "wave" in skill.tags:
		hero.strike(direction)
		_cast_fault(plan,direction)
	elif "field" in skill.tags:
		hero.strike(direction)
		var at:Vector3=target.position if target!=null else hero.position+direction*minf(4.0,float(plan.range))
		if not world.line_open(hero.position,at): at=hero.position
		_cast_field(plan,at)
	elif "projectile" in skill.tags:
		hero.strike(direction)
		_spawn_volley(plan,direction)
	elif "chain" in skill.tags:
		hero.strike(direction)
		var seen:Dictionary={}
		var origin:Vector3=hero.position
		for i in int(plan.chain)+1:
			var closest=_chain_target(origin,float(plan.range) if i==0 else float(plan.hop_range),seen)
			if closest==null: break
			seen[closest.get_instance_id()]=true
			_track_fx(FX.beam(zone,origin,closest.position,id))
			origin=closest.position
			_hit_plan(closest,plan,float(plan.first_factor) if i==0 else pow(float(plan.hop_factor),i))
	else:
		hero.strike(direction)
		_track_fx(FX.area(zone,hero.position,id,float(plan.range),direction))
		for enemy in enemies.duplicate():
			if _distance(hero.position,enemy.position)>float(plan.range) or not world.line_open(hero.position,enemy.position): continue
			if id=="arc" and direction.dot(_flat_dir(hero.position,enemy.position))<=-0.1: continue
			_hit_plan(enemy,plan)
	if OS.is_debug_build() and id in ["rime","storm","barbs","gloam","maul","cinder","fault","censer","stormglass","kilnspite"]: print("GRAVENWAKE_SKILL ",id)
	if not cast_logged:
		cast_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_CAST")

func _cast_fault(plan:Dictionary,direction:Vector3)->void:
	var origin:Vector3=hero.position
	var finish:=origin
	# Stop the damaging fissure and its effect at the first closed tile.
	for i in range(1,ceili(float(plan.range)/0.4)+1):
		var at:=origin+direction*minf(float(plan.range),i*0.4)
		if not world.line_open(origin,at): break
		finish=at
	if _distance(origin,finish)<0.05: return
	var a:=Vector2(origin.x,origin.z)
	var b:=Vector2(finish.x,finish.z)
	_track_fx(FX.fissure(zone,origin,finish,float(plan.wave_width)))
	var candidates:Array=[]
	for enemy in enemies:
		var point:=Vector2(enemy.position.x,enemy.position.z)
		if (point-a).dot(b-a)<0 or point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))>float(plan.wave_width): continue
		if world.line_open(origin,enemy.position): candidates.append(enemy)
	candidates.sort_custom(func(left,right): return _distance(origin,left.position)<_distance(origin,right.position))
	for i in mini(candidates.size(),8): _hit_plan(candidates[i],plan)

func _cast_field(plan:Dictionary,at:Vector3)->void:
	if fields.size()>=2:
		fields[0].node.queue_free()
		fields.pop_front()
	var node:=Node3D.new()
	zone.add_child(node)
	node.position=Vector3(at.x,0.08,at.z)
	FX.field(node,float(plan.field_radius),plan.id)
	GEO.profile_mesh(node,[Vector2(0.30,0),Vector2(0.21,0.15),Vector2(0.27,0.32),Vector2(0.09,0.48)],GEO.material(Color("#8e6640"),0.2,0.35),Vector3.ZERO,10)
	GEO.sphere(node,0.15,GEO.material(Color("#ff9e54"),1.0),Vector3(0,0.6,0))
	fields.append({"node":node,"plan":plan,"remaining":plan.pulses,"timer":0.0})

func _update_fields(delta:float)->void:
	for i in range(fields.size()-1,-1,-1):
		var field:Dictionary=fields[i]
		field.timer-=delta
		if field.timer>0: continue
		var at:Vector3=field.node.position
		var plan:Dictionary=field.plan
		_track_fx(FX.area(zone,at,plan.id,float(plan.field_radius),Vector3.FORWARD))
		for enemy in enemies.duplicate():
			if _distance(at,enemy.position)<=float(plan.field_radius) and world.line_open(at,enemy.position): _hit_plan(enemy,plan)
		field.remaining-=1
		if field.remaining<=0:
			field.node.queue_free()
			fields.remove_at(i)
		else: field.timer+=float(plan.pulse_interval)

func _area_scale(plan:Dictionary,skill:Dictionary)->float:
	return float(plan.range)/maxf(0.01,float(skill.range))

func _chain_target(origin:Vector3,radius:float,seen:Dictionary):
	var closest:Variant=null
	var limit:=radius
	for enemy in enemies:
		var distance:=_distance(origin,enemy.position)
		if enemy.active and not seen.has(enemy.get_instance_id()) and distance<limit and world.line_open(origin,enemy.position):
			closest=enemy
			limit=distance
	return closest

func _spawn_volley(plan:Dictionary,direction:Vector3)->void:
	var seen:Dictionary={}
	var roaming:bool=plan.roaming
	var count:int=mini(int(plan.projectiles),MAX_PROJECTILES)
	for i in count:
		while projectiles.size()>=MAX_PROJECTILES:
			projectiles.pop_front()
		var heading:=direction.rotated(Vector3.UP,(float(i)-float(count-1)*0.5)*(0.58 if roaming else (0.23 if plan.id=="kilnspite" else 0.18))).normalized()
		if roaming: heading=heading.rotated(Vector3.UP,rng.randf_range(-0.13,0.13))
		var position:Vector3=hero.position+Vector3(0,0.45 if roaming else 0.85,0)+heading*0.50
		projectiles.append({"position":position,"direction":heading,"remaining":float(plan.duration) if roaming else float(plan.range)/float(plan.velocity),"plan":plan,"seen":seen,"pierce":int(plan.pierce)+(1 if roaming else 0),"chain":plan.chain,"factor":1.0,"phase":rng.randf_range(0,TAU),"roaming":roaming})
	_sync_projectile_batches()

# One draw batch per active skill instead of two scene nodes per projectile.
# Additive meshes retain their original geometry and material.
func _sync_projectile_batches()->void:
	var counts:Dictionary={}
	for p in projectiles:
		var id:String=p.plan.id
		if not projectile_batches.has(id):
			var asset:=FX.projectile_asset(id)
			var batch:=MultiMeshInstance3D.new()
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.mesh=asset.mesh
			multi.instance_count=MAX_PROJECTILES
			multi.visible_instance_count=0
			multi.custom_aabb=AABB(Vector3(-48,-2,-48),Vector3(96,8,96))
			batch.multimesh=multi
			batch.material_override=asset.material
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone.add_child(batch)
			projectile_batches[id]=batch
		var count:int=counts.get(id,0)
		var direction:Vector3=p.direction
		var rotation:=Basis(Vector3.UP,atan2(-direction.x,-direction.z))
		projectile_batches[id].multimesh.set_instance_transform(count,Transform3D(rotation,p.position))
		counts[id]=count+1
	for id in projectile_batches:
		projectile_batches[id].multimesh.visible_instance_count=int(counts.get(id,0))

func _projectile_cell(at:Vector3)->Vector2i:
	return Vector2i(floori(at.x/PROJECTILE_CELL),floori(at.z/PROJECTILE_CELL))

func _update_projectiles(delta:float)->void:
	if projectiles.is_empty(): return
	# Build once per physics tick, query only the cells intersecting the
	# swept projectile segment; retain exact segment-distance and wall tests.
	var buckets:Dictionary={}
	for enemy in enemies:
		if not enemy.active: continue
		var cell:=_projectile_cell(enemy.position)
		if not buckets.has(cell): buckets[cell]=[]
		buckets[cell].append(enemy)
	for i in range(projectiles.size()-1,-1,-1):
		var p:Dictionary=projectiles[i]
		var before:Vector3=p.position
		if p.roaming:
			# Smooth, seeded wavering and reflect on map edges, rather than
			# recreating straight shots. Shared, permanent per-cast hit ledger.
			p.phase+=delta*4.0
			p.direction=Vector3(p.direction).rotated(Vector3.UP,sin(float(p.phase))*delta*1.7).normalized()
		var motion:Vector3=p.direction*float(p.plan.velocity)*delta
		var next:=before+motion
		var blocked:bool=not world.line_open(before,next)
		if blocked and p.roaming:
			p.direction=world.projectile_reflect(before,motion)
			next=before+Vector3(p.direction)*float(p.plan.velocity)*delta
			if not world.line_open(before,next): next=before
			blocked=false
		p.position=next
		p.remaining=float(p.remaining)-delta
		var consumed:=blocked
		if not consumed:
			var first:Variant=null
			var first_distance:=INF
			var a:=Vector2(before.x,before.z)
			var b:=Vector2(next.x,next.z)
			var low:=_projectile_cell(Vector3(minf(a.x,b.x)-0.86,0,minf(a.y,b.y)-0.86))
			var high:=_projectile_cell(Vector3(maxf(a.x,b.x)+0.86,0,maxf(a.y,b.y)+0.86))
			var radius_sq:float=pow(motion.length()+1.0,2)
			for cx in range(low.x,high.x+1):
				for cz in range(low.y,high.y+1):
					for enemy in buckets.get(Vector2i(cx,cz),[]):
						if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy.active: continue
						var eid:int=enemy.get_instance_id()
						if p.seen.has(eid): continue
						var point:=Vector2(enemy.position.x,enemy.position.z)
						var distance:=point.distance_squared_to(a)
						if distance>radius_sq or distance>=first_distance: continue
						if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,a,b))<0.7396 and world.line_open(before,enemy.position):
							first=enemy; first_distance=distance
			if first!=null:
				var at:Vector3=first.position
				p.seen[first.get_instance_id()]=true
				_hit_plan(first,p.plan,float(p.factor))
				if int(p.pierce)>0:
					p.pierce-=1
				elif int(p.chain)>0:
					var target=_chain_target(at,5.5,p.seen)
					if target==null: consumed=true
					else:
						p.chain-=1
						p.factor=float(p.factor)*0.88
						p.direction=_flat_dir(at,target.position)
						p.position=at+Vector3(0,0.45 if p.roaming else 0.8,0)+p.direction*0.35
						if not p.roaming: p.remaining=maxf(float(p.remaining),0.38)
				else: consumed=true
		if consumed or p.remaining<=0 or (world.tiles.is_empty() and (absf(p.position.x)>WORLD.HALF_X or absf(p.position.z)>WORLD.HALF_Z)):
			projectiles.remove_at(i)
	_sync_projectile_batches()

func _hit_plan(enemy,plan:Dictionary,factor:=1.0)->void:
	_hit(enemy,plan.id,factor,plan.source,plan.packet,float(plan.ailment))

func _update_enemies(delta:float) -> void:
	var nearby:Array=[]
	for enemy in enemies:
		if _distance(enemy.position,hero.position)<26.0: nearby.append(enemy)
	for enemy in enemies.duplicate():
		if hp<=0: break
		if not enemy.active: continue
		var dot:float=enemy.conditions.tick(delta)
		if dot>0 and _deal_enemy_damage(enemy,dot):
			_kill(enemy)
			continue
		if enemy not in nearby or (not enemy.alerted and _distance(enemy.position,hero.position)>enemy.trigger_dist): continue
		var separation:=Vector3.ZERO
		for other in nearby:
			if other==enemy or not other.active: continue
			var dist:=_distance(enemy.position,other.position)
			if dist<1.2 and dist>0.02:
				separation+=_flat_dir(other.position,enemy.position)*(1.2-dist)
		var strike:Dictionary=enemy.tick(delta,hero.position,separation,world)
		if strike.is_empty(): continue
		if strike.get("hazard",false): _spawn_hazard(strike.position,float(strike.radius),float(strike.damage)*0.20,str(strike.type))
		if hero.dash_time<=0 and _distance(hero.position,strike.position)<float(strike.radius) and world.line_open(strike.position,hero.position):
			_damage_player(float(strike.damage),str(strike.type),enemy.offense,strike.tags)
			_pulse(strike.position,float(strike.radius),Color("#e47759"))

func _spawn_hazard(at:Vector3,radius:float,damage:float,type:="frost")->void:
	if hazards.size()>=4:
		hazards[0].node.queue_free()
		hazards.pop_front()
	var ring:=TorusMesh.new()
	ring.inner_radius=radius*0.83
	ring.outer_radius=radius
	ring.rings=36
	ring.ring_segments=5
	var node:=GEO.instance(zone,ring,GEO.material(Color("#b393dc") if type=="void" else (Color("#f1a151") if type=="fire" else Color("#91cff4")),0.65),Vector3(at.x,0.10,at.z))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hazards.append({"node":node,"radius":radius,"damage":damage,"type":type,"life":3.3,"timer":0.55})

func _update_hazards(delta:float)->void:
	for i in range(hazards.size()-1,-1,-1):
		var patch:Dictionary=hazards[i]
		patch.life-=delta
		patch.timer-=delta
		if patch.life<=0:
			patch.node.queue_free()
			hazards.remove_at(i)
			continue
		if patch.timer<=0:
			patch.timer+=0.55
			if _distance(hero.position,patch.node.position)<float(patch.radius):
				_damage_player(float(patch.damage),str(patch.type),{},["spell"])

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
	sound.hit(combat_clock,true)
	if hp<=0:
		hero.move_input=Vector2.ZERO
		hud.held.clear()
		hud.modal="death"
		_save()

func _hit(enemy,id:String,factor:=1.0,source:Dictionary={},snapshot:Dictionary={},ailment_override:=-1.0)->void:
	if not is_instance_valid(enemy) or not enemy.active: return
	if enemy.shielded:
		_float_text(enemy.position+Vector3(0,2.1,0),"SEALED",Color("#e7bf7b"))
		return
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
	enemy.last_skill=id
	var before:float=enemy.hp
	var died:bool=_deal_enemy_damage(enemy,result.amount)
	var dealt:float=maxf(0,before-float(enemy.hp))
	hp=minf(stats.max_health,hp+dealt*float(attacker.get("leech",0)))
	if dealt>0 and (result.critical or id in ["lance","gloam","kilnspite"] or combat_clock-float(last_impact)<0.0 or combat_clock-float(last_impact)>0.065):
		last_impact=combat_clock
		sound.hit(combat_clock,result.critical)
		_track_fx(FX.impact(zone,enemy.position,id))
	var damage_label: String=str(roundi(dealt))
	if result.blocked: damage_label+=" BLOCK"
	_float_text(enemy.position+Vector3(0,2.1,0),damage_label,Color("#ffd29c") if result.critical else Color("#dddcd4"))
	if not hit_logged:
		hit_logged=true
		if OS.is_debug_build(): print("GRAVENWAKE_HIT")
	if died:
		_kill(enemy)
	elif not enemy.shielded:
		var applied:Array[String]=enemy.conditions.apply_hit(result,ailment_override if ailment_override>=0 else float(COMBAT.SKILLS[id].ailment)+float(attacker.get("ailment_chance",0)),float(attacker.get("ailment_inc",0)),rng)
		for condition in applied:
			_float_text(enemy.position+Vector3(0,2.7,0),CONDITIONS.LABELS[condition],CONDITIONS.COLORS[condition])

func _kill(enemy)->void:
	if enemy not in enemies: return
	if enemy.encounter!="normal":
		_kill_encounter(enemy)
		return
	kills+=1
	if enemy.kiln_family>=0:
		var family:int=enemy.kiln_family
		kiln_remaining[family]=maxi(0,int(kiln_remaining[family])-1)
		if kiln_remaining[family]==0 and state.claim_kiln(family):
			world.finish_event("kiln%d" % family)
			hud.note("Kiln retinue defeated: +%d %s %s marks." % [KILN.yield_for(state.map_tier,state.route),KILN.HEATS[KILN.heat(state.map_tier)],KILN.FAMILIES[family]])
			if OS.is_debug_build(): print("GRAVENWAKE_KILN_CLEAR ",family)
	var position:Vector3=enemy.position
	var boss:bool=enemy.kind=="guardian"
	if boss: boss_defeated=true
	var levels:int=state.award_xp(roundi((enemy.reward+state.map_tier-1)*float(world.risk.xp)*0.72))
	for id in state.award_mastery(enemy.last_skill):
		hud.note(COMBAT.SKILLS[id].name+" mastery "+str(state.skill_rank(id)))
	state.dust+=roundi((2 if boss else (2 if enemy.elite else 1))*float(world.risk.loot))
	if boss:
		state.shards+=2
		state.sigils+=1+(1 if state.route==2 else 0)
	elif enemy.elite or kills%5==0:
		state.shards+=1
	if levels>0:
		sound.play("unique",-16.0)
		_recalculate(true)
		hud.note("Level %d — talent point earned" % state.level)
		for def in BOOK.ACTIVE:
			if int(def.level)>state.level-levels and int(def.level)<=state.level:
				hud.note("Learned "+COMBAT.SKILLS[def.id].name)
	if kills%5==0:
		tonics=mini(3,tonics+1)
	var expected:float=0.60*float(world.risk.loot)
	var guarantee:bool=boss or enemy.elite or kills==1
	var count:=floori(expected)+(1 if rng.randf()<fmod(expected,1.0) else 0)
	if guarantee: count=maxi(1,count)
	if boss and state.route>0: count+=state.route
	var item_level:=MAPS.item_level(MAPS.area_level(state.map_tier),enemy.elite,boss)
	for i in count:
		var rarity:int=ITEMS.rarity_for(rng,item_level)
		if i==0:
			if boss: rarity=maxi(2,rarity)
			elif enemy.elite or kills==1: rarity=maxi(1,rarity)
		var offset:=Vector3(0.4*(i%2),0,0.4*floori(i/2.0))
		var rolled_unique:=ITEMS.unique_drop(rng,item_level,"global")
		_spawn_drop(rolled_unique if not rolled_unique.is_empty() else ITEMS.roll(rng,item_level,rarity),position+offset)
	if enemy.elite and rng.randf()<0.22:
		var chart_tier:int=state.map_tier if state.map_tier>1 else 2
		if state.grant_chart(chart_tier): hud.note("Tier %d chart recovered." % chart_tier)
	enemies.erase(enemy)
	enemy.queue_free()
	if not gate_open and boss_defeated and kills>=world.required_kills:
		gate_open=true
		world.unlock_gate("RETURN HOME")
		if state.complete_map():
			hud.note("Chart completed — next tier and replacement chart secured.")
			if OS.is_debug_build(): print("GRAVENWAKE_MAP_COMPLETE ",state.map_tier)
		hud.note("Return portal open.")
		if OS.is_debug_build(): print("GRAVENWAKE_GATE")
	_save()

func _near_bell()->bool:
	return not in_hideout and not in_arena and not oath_banked and is_instance_valid(world) and world.layout.has("oath_pos") and _distance(hero.position,world.layout.oath_pos)<4.0

func _bell_safe()->bool:
	if not _near_bell() or loom_active or fault_remaining>0 or fault_timer>0: return false
	for enemy in enemies:
		if enemy.active and enemy.encounter=="normal" and _distance(world.layout.oath_pos,enemy.position)<7.0: return false
	return true

func _oath_action(action:String,index:int)->void:
	if transitioning or hp<=0 or save_blocked: return
	match action:
		"start":
			if hud.modal!="" or oath_stage!=0 or not _bell_safe() or not state.begin_oath(): return
			_save()
			_start_oath_wave(1)
		"escalate":
			if hud.modal!="" or oath_stage<1 or oath_stage>=3 or oath_remaining>0 or oath_banked or not _bell_safe(): return
			_start_oath_wave(oath_stage+1)
		"bank":
			if hud.modal!="" or oath_stage<1 or oath_remaining>0 or oath_banked or not state.bank_oath(oath_stage): return
			oath_banked=true
			world.finish_event("oath")
			hud.note("Oath banked — rewards in cache.")
			_save()
		"claim":
			if hud.modal=="oath" and state.claim_cache(index):
				hud.note("League reward acquired.")
				_save()
		"claim_all":
			if hud.modal!="oath": return
			var claimed:int=state.claim_all_cache()
			if claimed>0:
				hud.note("Claimed %d league rewards. %d left in cache." % [claimed,state.oath_cache.size()])
				_save()
				if OS.is_debug_build(): print("GRAVENWAKE_CACHE_CLAIM_ALL ",claimed)
		"loom_normal","loom_risk":
			if hud.modal=="" and _loom_ready(): _start_loom(action=="loom_risk")
		"enter","hart","threadless","sable":
			if not in_hideout or hud.modal!="oath": return
			if action=="sable":
				if not state.begin_sable(): return
				arena_kind="sable"
			elif action=="hart":
				if not state.begin_hart(): return
				arena_kind="hart"
			elif action=="threadless":
				if not state.begin_threadless(): return
				arena_kind="threadless"
			else:
				if not state.begin_pinnacle(): return
				arena_kind="bellkeeper"
			_save()
			in_hideout=false
			in_arena=true
			_loading("Entering the Black Reliquary…" if arena_kind=="sable" else ("Entering the Winter Court…" if arena_kind=="hart" else ("Entering the Unwoven Vault…" if arena_kind=="threadless" else "Entering the Hollow Belfry…")))
			await get_tree().process_frame
			await get_tree().process_frame
			_build_zone()

func _room_clear(at:Vector3)->bool:
	for enemy in enemies:
		if enemy.active and enemy.encounter=="normal" and _distance(enemy.position,at)<6.5: return false
	return true

func _near_loom()->bool:
	return not in_hideout and not in_arena and is_instance_valid(world) and world.layout.has("loom_pos") and _distance(hero.position,world.layout.loom_pos)<=4.5

# A pending bell payout and a living quarry can consume cache space while
# traveling between events. Reserve only the actual outstanding rewards.
func _loom_cache_space()->bool:
	var pending:=0
	if oath_stage>0 and not oath_banked: pending+=3
	if is_instance_valid(hunt_quarry): pending+=1
	return state.oath_cache.size()+pending<state.CACHE_CAPACITY

func _loom_block_reason()->String:
	if state.loom_claimed==state.expedition or loom_done: return "Loom secured"
	if save_blocked: return "Save unavailable"
	if state.expedition<=0: return "Enter a map"
	if oath_remaining>0 or fault_remaining>0 or fault_timer>0: return "Finish the active encounter"
	if not _loom_cache_space(): return "League cache full — claim rewards"
	if not _room_clear(world.layout.loom_pos): return "Clear nearby enemies"
	return ""

func _loom_ready()->bool:
	return _near_loom() and not loom_active and not loom_done and _loom_block_reason().is_empty()

func _start_loom(risky:bool)->void:
	loom_active=true; loom_risk=risky; loom_timer=1.0; loom_progress=0.0; loom_wave=0; loom_remaining=0
	hud.note("Charge the loom nearby, then defeat two waves.")
	_pulse(world.layout.loom_pos,3.4,Color("#c29ada"))
	if OS.is_debug_build(): print("GRAVENWAKE_LOOM_START ",int(risky))

func _event_pack(at:Vector3,count:int,kind:String,stage:int,risky:=false)->void:
	var away:=_flat_dir(hero.position,at)
	if away.length_squared()<0.01: away=hero.aim
	if absf(away.x)>absf(away.z): away=Vector3(signf(away.x),0,0)
	else: away=Vector3(0,0,signf(away.z) if absf(away.z)>0.01 else -1)
	var lateral:=Vector3(-away.z,0,away.x)
	var risk:Dictionary=world.risk.duplicate()
	risk.health*=1.12+0.12*stage+(0.30 if risky else 0.0)
	risk.damage*=1.03+(0.12 if risky else 0.0)
	for i in count:
		var p:=at+away*3.55+lateral*(float(i)-float(count-1)*0.5)*1.05
		var typ:String=["stalker","warden","caster","brute"][i%4]
		if kind=="fault":
			typ=["burrowling","shellback","spitter","burrowling"][i%4]
			if stage==3 and i==0: typ="guardian"
		p=world.safe_spawn(p,at)
		_spawn_encounter(typ,p,risk,i==0 and typ!="guardian",kind,state.map_tier,"gravefault" if typ=="guardian" else "")

func _update_loom(delta:float)->void:
	if not loom_active or loom_done: return
	var at:Vector3=world.layout.loom_pos
	# Charge the first portion nearby, then tie remaining progress to the
	# second pack. No idle tail or forced return to the loom after final kill.
	var charge:=4.05 if loom_risk else 2.7
	if loom_wave<2:
		if _near_loom():
			loom_progress=minf(0.45,loom_progress+delta*0.45/charge)
		loom_timer=maxf(0.0,loom_timer-delta)
		if loom_timer<=0 and (loom_wave==0 or (loom_remaining==0 and loom_progress>=0.45)):
			loom_wave+=1
			loom_timer=1.0
			var amount:=5 if loom_risk else (3 if loom_wave==1 else 4)
			loom_remaining=amount
			_event_pack(at,amount,"loom",loom_wave,loom_risk)
			if loom_wave==2: hud.note("Final weave — defeat the guardians to finish.")
	if loom_wave==2:
		var amount:=5 if loom_risk else 4
		loom_progress=0.45+0.55*(1.0-clampf(float(loom_remaining)/amount,0.0,1.0))
		if loom_remaining==0:
			loom_active=false; loom_done=true
			world.finish_event("loom")
			if state.claim_loom(loom_risk):
				hud.note("Loom secured — %d threads and gear banked." % (2 if loom_risk else 1))
				_save()
				if OS.is_debug_build(): print("GRAVENWAKE_LOOM_VICTORY")

func _update_fault(delta:float)->void:
	var positions:Array=world.layout.get("fault_positions",[])
	if positions.is_empty() or fault_done: return
	if fault_timer>0:
		fault_timer=maxf(0,fault_timer-delta)
		if fault_timer==0:
			fault_remaining=3+fault_stage
			_event_pack(positions[fault_stage-1],fault_remaining,"fault",fault_stage)
		return
	if fault_remaining>0 or fault_stage>=positions.size(): return
	var at:Vector3=positions[fault_stage]
	if not loom_active and oath_remaining==0 and _distance(hero.position,at)<2.6 and _room_clear(at) and state.oath_cache.size()<state.CACHE_CAPACITY-4:
		fault_stage+=1
		fault_timer=1.0
		world.show_fault(fault_stage-1)
		_pulse(at,3.0,Color("#8fc278"))
		hud.note("Gravefault %d/3 — the burrow opens." % fault_stage)
		if OS.is_debug_build(): print("GRAVENWAKE_GRAVEFAULT ",fault_stage)

func _update_sable(delta:float)->void:
	if sable_done or not world.layout.has("procession_pos"): return
	var at:Vector3=world.layout.procession_pos
	if not sable_active:
		if _distance(hero.position,at)>3.2 or not _room_clear(at) or loom_active or oath_remaining>0 or fault_remaining>0: return
		sable_active=true; sable_timer=1.1
		_pulse(at,3.2,Color("#b97c41"))
	if sable_remaining>0 or _distance(hero.position,at)>8.0: return
	sable_timer-=delta
	if sable_timer>0: return
	sable_stage+=1
	var style:String=["sable_ember","sable_frost","sable_void"][sable_stage-1]
	var at_spawn:Vector3=world.safe_spawn(at+Vector3(0,0,-2.5),at)
	_spawn_encounter("guardian",at_spawn,{"health":1.15+0.12*sable_stage,"damage":0.8,"speed":1.0},false,"sable_trial",MAPS.area_level(state.map_tier),style)
	sable_remaining=1
	_pulse(at_spawn,2.2,Color("#e8b572"))

func _exalt_skill(id:String)->void:
	if in_hideout and hud.modal=="exalt_confirm" and state.exalt(id):
		_save()
		hud.note(COMBAT.SKILLS[id].name+" now has a fourth support socket.")
		if OS.is_debug_build(): print("GRAVENWAKE_EXALTED ",id)
	hud.modal="skills"

func _spawn_encounter(kind:String,at:Vector3,risk:Dictionary,elite:bool,encounter:String,depth:int,style:="")->Node3D:
	var enemy=ENEMY.new()
	enemy.configure(kind,depth,risk,elite,style)
	enemy.encounter=encounter
	enemy.position=at
	enemy.alerted=true
	zone.add_child(enemy)
	enemies.append(enemy)
	return enemy

func _start_oath_wave(stage:int)->void:
	oath_stage=stage
	oath_remaining=stage+2
	oath_countdown=1.0
	var center:Vector3=world.layout.oath_pos
	var away:=_flat_dir(hero.position,center)
	# At the bell's center, use the hero's aim. Line up all foes on one
	# far side, not around the hero. Visible marks precede actual spawns.
	if away.length_squared()<0.05: away=hero.aim
	if absf(away.x)>absf(away.z): away=Vector3(signf(away.x),0,0)
	else: away=Vector3(0,0,signf(away.z) if absf(away.z)>0.01 else -1)
	var lateral:=Vector3(-away.z,0,away.x)
	oath_spawns.clear()
	oath_warnings.clear()
	var warning_mat:=GEO.material(Color("#d98152"),0.6)
	for i in oath_remaining:
		var at:=center+away*3.7+lateral*(float(i)-float(oath_remaining-1)*0.5)*1.25
		at=world.safe_spawn(at,center)
		at.y=0.10
		oath_spawns.append(at)
		var ring:=TorusMesh.new()
		ring.inner_radius=0.42
		ring.outer_radius=0.64
		ring.rings=16
		ring.ring_segments=4
		var node:=GEO.instance(zone,ring,warning_mat,at)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		oath_warnings.append(node)
	hud.note("Vowed approaching — reposition before the wave.")
	if OS.is_debug_build(): print("GRAVENWAKE_OATH_WARNING ",stage)

func _update_oath(delta:float)->void:
	if oath_countdown<=0: return
	oath_countdown=maxf(0,oath_countdown-delta)
	if oath_countdown>0: return
	for node in oath_warnings: node.queue_free()
	oath_warnings.clear()
	var kinds:Array=["stalker","warden","caster","marksman","brute"]
	var risk:Dictionary=world.risk.duplicate()
	risk.health*=1.0+0.28*(oath_stage-1)
	risk.damage*=1.0+0.15*(oath_stage-1)
	for i in oath_spawns.size():
		_spawn_encounter(kinds[(i+oath_stage-1)%kinds.size()],oath_spawns[i],risk,oath_stage>=2 and i==0 or oath_stage==3 and i==1,"oath",state.map_tier)
	hud.note("Oath %d / 3 — survive the Vowed." % oath_stage)
	if OS.is_debug_build(): print("GRAVENWAKE_OATH_WAVE ",oath_stage)

# A trail is recorded automatically after its room is cleared. Quarry only
# appears after all three, at the most distant tracked site.
func _update_hunt()->void:
	if hunt_done or is_instance_valid(hunt_quarry) or world.layout.get("hunt_positions",[]).is_empty() or not state.can_hunt(): return
	if state.oath_cache.size()+int(loom_active)+(3 if oath_stage>0 and not oath_banked else 0)>=state.CACHE_CAPACITY: return
	var positions:Array=world.layout.hunt_positions
	for i in positions.size():
		if i in hunt_traces or _distance(hero.position,positions[i])>2.25: continue
		var safe:=true
		for enemy in enemies:
			if enemy.active and enemy.encounter=="normal" and _distance(enemy.position,positions[i])<6.5: safe=false; break
		if not safe: continue
		hunt_traces.append(i)
		world.mark_hunt(i)
		hud.note("Pale trace %d / 3 discovered." % hunt_traces.size())
		if OS.is_debug_build(): print("GRAVENWAKE_HUNT_TRACE ",hunt_traces.size())
	if hunt_traces.size()==3:
		var farthest:Vector3=positions[0]
		for at in positions:
			if _distance(hero.position,at)>_distance(hero.position,farthest): farthest=at
		var risk:Dictionary=world.risk.duplicate()
		risk.damage*=0.84
		hunt_quarry=_spawn_encounter("guardian",farthest,risk,false,"quarry",state.map_tier,"quarry")
		hunt_quarry.alerted=false
		hud.note("Quarry revealed — follow the blue marker.")
		if OS.is_debug_build(): print("GRAVENWAKE_HUNT_QUARRY")

func _deal_enemy_damage(enemy,amount:float)->bool:
	if enemy.shielded: return false
	if in_arena and arena_kind in ["bellkeeper","threadless","sable"] and enemy==arena_boss and arena_phase<2:
		var threshold:float=enemy.max_hp*(0.70 if arena_phase==0 else 0.35)
		if float(enemy.hp)-amount<=threshold:
			enemy.damage(maxf(0,float(enemy.hp)-threshold))
			arena_phase+=1
			arena_shield=2
			enemy.set_sealed(true)
			enemy.conditions.active.clear()
			enemy.windup=0
			enemy.recovery=0.5
			var risk:Dictionary={"health":1.0+0.2*arena_phase,"damage":0.85,"speed":1.0}
			for side in [-1,1]:
				_spawn_encounter("shellback" if arena_kind=="sable" and arena_phase==1 else ("spitter" if arena_kind=="sable" else ("warden" if arena_phase==1 else "caster")),Vector3(side*5,0.08,-4 if arena_phase==1 else 3),risk,true,"seal",arena_level)
			hud.note("The Threadless is tethered — sever both keepers." if arena_kind=="threadless" else "The Bellkeeper is sealed — slay both attendants.")
			if OS.is_debug_build(): print("GRAVENWAKE_PINNACLE_PHASE ",arena_phase)
			return false
	return enemy.damage(amount)

func _kill_encounter(enemy)->void:
	var type:String=enemy.encounter
	enemies.erase(enemy)
	enemy.queue_free()
	match type:
		"sable_trial":
			sable_remaining=0
			if sable_stage>=3:
				sable_done=true; world.finish_event("procession")
				if state.claim_sable():
					hud.note("+1 Procession seal"); _save()
					if OS.is_debug_build(): print("GRAVENWAKE_SABLE_CLEAR")
			else:
				sable_timer=1.1
		"loom":
			loom_remaining=maxi(0,loom_remaining-1)
		"fault":
			fault_remaining=maxi(0,fault_remaining-1)
			if fault_remaining==0:
				if fault_stage>=3:
					fault_done=true
					world.finish_event("fault")
					if state.claim_fault():
						hud.note("Gravefault sealed — guardian-level gear cached.")
						_save()
						if OS.is_debug_build(): print("GRAVENWAKE_GRAVEFAULT_VICTORY")
				else:
					world.show_fault(fault_stage)
					hud.note("Follow the opening crack to the adjacent nest.")
		"oath":
			oath_remaining=maxi(0,oath_remaining-1)
			if oath_remaining==0:
				tonics=mini(3,tonics+1)
				if oath_stage==3 and state.bank_oath(3):
					oath_banked=true
					world.finish_event("oath")
					hud.note("Final Vow cleared — six seals and gear banked!")
					_save()
					if OS.is_debug_build(): print("GRAVENWAKE_OATH_AUTO_BANK")
				else: hud.note("Oath cleared — bank or continue.")
		"quarry":
			hunt_quarry=null
			hunt_done=true
			if state.claim_hunt():
				hud.note("Pale Quarry slain — mark and gear cached.")
				_save()
				if OS.is_debug_build(): print("GRAVENWAKE_HUNT_VICTORY")
		"seal":
			arena_shield=maxi(0,arena_shield-1)
			if arena_shield==0 and is_instance_valid(arena_boss):
				arena_boss.set_sealed(false)
				hud.note("Tethers severed — strike the Threadless." if arena_kind=="threadless" else "Seal broken — strike the Bellkeeper.")
		"pinnacle":
			arena_boss=null
			arena_done=true
			boss_defeated=true
			gate_open=true
			world.unlock_gate("RETURN")
			for patch in hazards: patch.node.queue_free()
			hazards.clear()
			if arena_kind=="hart":
				if state.claim_hart():
					hud.note("Hart defeated — two Mythic rewards cached.")
					_save()
					if OS.is_debug_build(): print("GRAVENWAKE_HART_VICTORY")
			elif arena_kind=="threadless":
				if state.claim_threadless():
					hud.note("Threadless defeated — Binding Page and gear cached.")
					_save()
					if OS.is_debug_build(): print("GRAVENWAKE_THREADLESS_VICTORY")
			elif arena_kind=="sable":
				if state.claim_sable_boss():
					hud.note("Sable Regent slain"); _save()
					if OS.is_debug_build(): print("GRAVENWAKE_SABLE_VICTORY")
			elif state.claim_pinnacle():
				hud.note("Bellkeeper defeated — two rewards cached.")
				_save()
				if OS.is_debug_build(): print("GRAVENWAKE_PINNACLE_VICTORY")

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
		if _distance(hero.position,drop.node.position)>=1.85: continue
		var collected:String=state.collect(drop.item)
		if collected!="":
			sound.loot(combat_clock,int(drop.item.rarity))
			hud.note(("Auto-salvaged: " if collected=="salvaged" else "Acquired: ")+str(drop.item.name))
			drop.node.queue_free()
			drops.remove_at(i)
			_save()
			if OS.is_debug_build(): print("GRAVENWAKE_LOOT")

func _track_fx(fx:MeshInstance3D)->void:
	for i in range(effects.size()-1,-1,-1):
		if not is_instance_valid(effects[i]) or effects[i].is_queued_for_deletion(): effects.remove_at(i)
	while effects.size()>=MAX_EFFECTS:
		var oldest:MeshInstance3D=effects.pop_front()
		if is_instance_valid(oldest): oldest.queue_free()
	effects.append(fx)

func _pulse(position:Vector3,radius:float,color:Color) -> void:
	_track_fx(FX.pulse(zone,position,radius,color))

func _beam(a:Vector3,b:Vector3)->void:
	if a.distance_to(b)<0.01: return
	_track_fx(FX.beam(zone,a,b))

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

func _update_weapon_visual()->void:
	if is_instance_valid(hero): hero.set_caster_weapon(str(state.equipment.get("weapon",{}).get("base_id","")) in ["rift_staff","rime_rod","storm_wand","copper_sceptre","u_glassweather"])

func _recalculate(heal:bool=false) -> void:
	_update_weapon_visual()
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

func _craft_kiln(index:int,line:int,family:int,item_id:String)->void:
	if not in_hideout or transitioning or hp<=0 or save_blocked or hud.modal!="kiln" or index<0 or index>=state.inventory.size() or state.inventory[index].id!=item_id: return
	if state.craft_kiln(index,line,family,rng):
		sound.play("craft",-10.0)
		hud.note("Recast complete. Other affixes preserved.")
		hud.compare_report.clear()
		_save()
		if OS.is_debug_build(): print("GRAVENWAKE_KILN_CRAFT ",family," ",line)
	else: hud.note("Recast unavailable.")

func _craft_anneal(index:int,line:int,item_id:String)->void:
	if not in_hideout or transitioning or hp<=0 or save_blocked or hud.modal!="kiln" or index<0 or index>=state.inventory.size() or state.inventory[index].id!=item_id: return
	if state.craft_anneal(index,line,rng):
		sound.play("craft",-10.0)
		hud.note("Affix annealed.")
		hud.compare_report.clear()
		_save()
	else: hud.note("Anneal unavailable.")

func _exchange_kiln(index:int,source:int,target:int,grade:int,item_id:String)->void:
	if not in_hideout or transitioning or hp<=0 or save_blocked or hud.modal!="kiln" or index<0 or index>=state.inventory.size() or state.inventory[index].id!=item_id: return
	if grade<KILN.required_heat(state.inventory[index].level): return
	if KILN.exchange(state.kiln_marks,source,target,grade):
		sound.play("craft",-12.0)
		hud.note("Mark exchanged.")
		_save()

func _inventory_action(action:String,index:int) -> void:
	var result:=false
	if action=="auto":
		if state.toggle_auto_salvage(index):
			_save()
			if OS.is_debug_build(): print("GRAVENWAKE_AUTO ",index," ",index in state.auto_salvage)
		return
	if action=="bulk":
		var report:Dictionary=state.bulk_salvage(index)
		if int(report.count)>0:
			_save()
			hud.note("Salvaged %d %s items" % [report.count,ITEMS.LABELS[index]])
			if OS.is_debug_build(): print("GRAVENWAKE_BULK ",index," ",report.count)
		return
	if action=="lock":
		if state.toggle_item_lock(index):
			_save()
			if OS.is_debug_build(): print("GRAVENWAKE_LOCK ",index)
		return
	match action:
		"equip": result=state.equip(index)
		"salvage": result=state.salvage(index)
		"temper","inscribe","refine","ascend": result=state.craft(index,action,rng)
		"unequip":
			if index>=0 and index<ITEMS.SLOTS.size(): result=state.unequip(ITEMS.SLOTS[index])
	if result:
		if OS.is_debug_build() and action=="refine": print("GRAVENWAKE_REFINE")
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
		if OS.is_debug_build(): print("GRAVENWAKE_TALENT ",id)

func _refund(id:String)->void:
	if state.refund_talent(id):
		_recalculate()
		_save()
		hud.note("Talent refunded")

func _bind_skill(index:int,id:String)->void:
	if state.bind_skill(index,id):
		_save()
		hud.note(COMBAT.SKILLS[id].name+" assigned")
		if OS.is_debug_build(): print("GRAVENWAKE_BIND ",id)

func _toggle_support(skill:String,support:String)->void:
	if state.toggle_support(skill,support):
		_save()
		hud.note("Support links updated")
		if OS.is_debug_build(): print("GRAVENWAKE_LINK ",skill," ",support)

func _enter_map(tier:int,chosen_route:int)->void:
	if not in_hideout or transitioning or hp<=0 or hud.modal!="maps" or save_blocked: return
	if not state.begin_map(tier,chosen_route): return
	_save()
	in_hideout=false
	in_arena=false
	_loading("Opening T%d — %s…" % [tier,DUNGEONS.map_theme(state.run_seed,state.expedition).biome.name])
	await get_tree().process_frame
	await get_tree().process_frame
	_build_zone()

# The shortcut is a convenience after combat, not a way to bypass the
# guardian, a pending wave, the revealed quarry, or the full-clear requirement.
func _can_teleport_end()->bool:
	if in_hideout or in_arena or transitioning or hp<=0 or not gate_open or not boss_defeated or total<=0 or kills<total: return false
	if oath_countdown>0 or oath_remaining>0 or fault_timer>0 or fault_remaining>0 or loom_active or is_instance_valid(hunt_quarry): return false
	for enemy in enemies:
		if enemy.active: return false
	return true

func _teleport_end()->void:
	if hud.modal!="" or not _can_teleport_end(): return
	# Land just before the portal, outside the automatic exit trigger. Loot
	# and optional league interactions remain available if the player turns back.
	var direction:Vector2=world.layout.exit_dir
	var landing:Vector3=world.gate_pos-Vector3(direction.x,0,direction.y)*2.7
	if not world.point_open(landing) or not world.line_open(landing,world.gate_pos): return
	hero.position=landing
	hero.velocity=Vector3.ZERO
	hero.move_input=Vector2.ZERO
	hud.steer=Vector2.ZERO
	hud.held.clear()
	hud.finger=-100
	_camera_follow(1.0)
	_refresh_hud()
	hud.note("At the return portal. Walk into it when ready.")
	if OS.is_debug_build(): print("GRAVENWAKE_TELEPORT_END")

func _request_home(confirm:bool=false)->void:
	if in_hideout or transitioning or hp<=0: return
	if not confirm and not (gate_open and _distance(hero.position,world.gate_pos)<3.2):
		hud.modal="return_confirm"
		hud.steer=Vector2.ZERO
		hud.held.clear()
		hud.finger=-100
		return
	await _go_home()

func _go_home()->void:
	in_hideout=true
	in_arena=false
	_loading("Returning to Hearthstone Refuge…")
	await get_tree().process_frame
	await get_tree().process_frame
	_build_zone()

func _restart() -> void:
	if hp<=0 and not transitioning:
		await _go_home()

func _loading(message:String)->void:
	sound.play("portal",-16.0)
	transitioning=true
	hero.move_input=Vector2.ZERO
	hud.modal="loading"
	hud.loading_message=message
	hud.steer=Vector2.ZERO
	hud.finger=-100
	hud.held.clear()
	hud.ui_targets.clear()
	hud.queue_redraw()
	if OS.is_debug_build(): print("GRAVENWAKE_LOADING")

func _open_menu()->void:
	if transitioning: return
	hud.profile_rows.clear()
	for slot in PROFILES.COUNT:
		hud.profile_rows.append({"status":"saved","level":state.level,"map_tier":state.map_tier,"map_unlocked":state.map_unlocked,"route":state.route} if slot==active_slot and not save_blocked else PROFILES.describe(slot))
	hud.active_slot=active_slot
	hud.menu_return="death" if hp<=0 else ""
	hud.modal="menu"
	hud.confirm_slot=-1
	hud.steer=Vector2.ZERO
	hud.finger=-100
	hud.held.clear()
	if OS.is_debug_build(): print("GRAVENWAKE_MENU")

func _switch_profile(slot:int,reset:bool)->void:
	if transitioning or slot<0 or slot>=PROFILES.COUNT or hud.modal not in ["menu","reset_slot"]: return
	if slot==active_slot and not reset and not save_blocked:
		hud.modal="death" if hp<=0 else ""
		return
	# Validate destination before saving/switching, and never overwrite a
	# malformed existing save unless the user explicitly confirmed reset.
	var next=CHARACTER.new()
	var path:=PROFILES.path(slot)
	if not reset and FileAccess.file_exists(path):
		if not next.load_from(path):
			hud.note("Cannot read this save; choose a new slot.")
			return
	else: next.initialize(randi_range(100000,999999999))
	if not test_mode:
		if not save_blocked and not state.save_to(PROFILES.path(active_slot)):
			hud.note("Could not save current character.")
			return
		if not next.save_to(path):
			hud.note("Could not save destination.")
			return
		if not PROFILES.select(slot):
			hud.note("Could not select slot.")
			return
	active_slot=slot
	save_blocked=false
	state=next
	in_hideout=true
	in_arena=false
	hud.state=state
	hud.selection=-1
	hud.page=0
	hud.skill_slot=0
	hud.talent_sel="origin"
	hud.map_selection=state.map_tier
	hud.compare_mode=false
	_loading("Entering character %d…" % (slot+1))
	await get_tree().process_frame
	await get_tree().process_frame
	_build_zone()
	if OS.is_debug_build(): print("GRAVENWAKE_PROFILE ",slot+1)

func _save() -> void:
	if not test_mode and not save_blocked:
		if not state.save_to(PROFILES.path(active_slot)):
			push_warning("Could not save character")

func _refresh_hud() -> void:
	hud.audio_enabled=sound.enabled
	hud.health=hp
	hud.max_health=stats.max_health
	hud.focus=focus
	hud.max_focus=stats.max_focus
	hud.ward=ward
	hud.max_ward=stats.ward
	hud.player_status=player_conditions.names()
	hud.tonics=tonics
	hud.total=total
	hud.alive=total-kills
	if in_arena: hud.alive=0 if arena_done else 1
	hud.cooldowns.clear()
	for action in ["arc","lance","rime","storm","dash","tonic"]: hud.cooldowns[action]=cooldowns.get(state.action_skill(action),0.0)
	hud.gate_open=gate_open
	hud.can_teleport_end=_can_teleport_end()
	hud.boss_defeated=boss_defeated
	var cell:=DUNGEONS.tile_at(hero.position)
	for x in range(-4,5):
		for y in range(-4,5):
			var tile:=cell+Vector2i(x,y)
			if world.tiles.has(tile) and Vector2(x,y).length()<=4.3: seen_tiles[tile]=true
	hud.seen_tiles=seen_tiles
	hud.minimap_player=Vector2(hero.position.x,hero.position.z)
	hud.minimap_enemies.clear()
	hud.minimap_loot.clear()
	for enemy in enemies:
		if world.tiles.is_empty() or seen_tiles.has(DUNGEONS.tile_at(enemy.position)): hud.minimap_enemies.append(Vector2(enemy.position.x,enemy.position.z))
	for drop in drops:
		hud.minimap_loot.append(Vector2(drop.node.position.x,drop.node.position.z))
	hud.in_hideout=in_hideout
	hud.in_arena=in_arena
	hud.arena_kind=arena_kind
	hud.area_level=0 if in_hideout else (arena_level if in_arena else MAPS.area_level(state.map_tier))
	hud.near_portal=_distance(hero.position,world.gate_pos)<3.2
	hud.oath_info={"stage":oath_stage,"remaining":oath_remaining,"banked":oath_banked,"near":_near_bell(),"safe":_bell_safe(),"countdown":oath_countdown,"done":arena_done,"phase":arena_phase,"seal":arena_shield,"save_ok":not save_blocked}
	hud.sable_info={"present":world.layout.has("procession_pos"),"stage":sable_stage,"active":sable_active,"done":sable_done}
	hud.kiln_remaining=kiln_remaining.duplicate()
	hud.kiln_present=not world.layout.get("kiln_positions",[]).is_empty()
	var sable_pos:Vector3=world.layout.get("procession_pos",Vector3.INF)
	hud.map_sable=Vector2(sable_pos.x,sable_pos.z) if not sable_done else Vector2.INF
	hud.map_kiln.clear()
	for family in world.layout.get("kiln_positions",[]).size():
		var at:Vector3=world.layout.kiln_positions[family]
		if kiln_remaining[family]>0: hud.map_kiln[family]=Vector2(at.x,at.z)
	hud.hunt_info={"present":not world.layout.get("hunt_positions",[]).is_empty(),"traces":hunt_traces.size(),"quarry":is_instance_valid(hunt_quarry),"done":hunt_done}
	hud.loom_info={"ready":_loom_ready(),"active":loom_active,"done":loom_done,"progress":loom_progress,"remaining":loom_remaining,"wave":loom_wave,"near":_near_loom(),"blocked":_loom_block_reason() if _near_loom() and not loom_active else ""}
	hud.fault_info={"present":not world.layout.get("fault_positions",[]).is_empty(),"stage":fault_stage,"remaining":fault_remaining,"done":fault_done}
	hud.map_loom=Vector2(world.layout.loom_pos.x,world.layout.loom_pos.z) if world.layout.has("loom_pos") and not loom_done else Vector2(INF,INF)
	var fault_positions:Array=world.layout.get("fault_positions",[])
	hud.map_fault=Vector2(INF,INF)
	hud.map_fault_paths.clear()
	for i in world.fault_channels.size():
		if world.fault_channels[i].visible: hud.map_fault_paths.append(world.layout.fault_paths[i])
	if not fault_positions.is_empty() and not fault_done:
		var at:Vector3=fault_positions[clampi(fault_stage-int(fault_remaining>0 or fault_timer>0),0,fault_positions.size()-1)]
		hud.map_fault=Vector2(at.x,at.z)
	hud.map_hunt.clear()
	if world.layout.has("hunt_positions"):
		for i in world.layout.hunt_positions.size():
			if i not in hunt_traces:
				var at:Vector3=world.layout.hunt_positions[i]
				hud.map_hunt.append(Vector2(at.x,at.z))
	hud.quarry_pos=Vector2(hunt_quarry.position.x,hunt_quarry.position.z) if is_instance_valid(hunt_quarry) else Vector2(INF,INF)
	hud.map_oath=Vector2(world.layout.oath_pos.x,world.layout.oath_pos.z) if world.layout.has("oath_pos") and not oath_banked else Vector2(INF,INF)
	var target=arena_boss if in_arena and is_instance_valid(arena_boss) else _nearest(8.5)
	hud.target_name="" if target==null else target.label_name
	hud.target_ratio=0.0 if target==null else target.hp/target.max_hp
	hud.target_boss=target!=null and (target.kind=="guardian" or target.elite)
	hud.target_status="" if target==null else ("SEALED • %d attendants" % arena_shield if target.shielded else target.conditions.names())
