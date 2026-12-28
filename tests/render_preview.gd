extends SceneTree
const KILN=preload("res://scripts/models/kiln.gd")
const ITEMS=preload("res://scripts/models/items.gd")
const DUNGEONS=preload("res://scripts/models/dungeons.gd")
func _initialize() -> void:
	call_deferred("_render")

func _capture(path:String)->bool:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty(): return false
	return image.save_png(path)==OK

func _render() -> void:
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	if not await _capture("res://build/preview.png"):
		printerr("Game render failed")
		quit(1)
		return
	var waygate_buttons:Array=scene.hud.ui_targets.filter(func(t):return t.action=="maps")
	if waygate_buttons.size()!=1:
		printerr("Hideout must expose exactly one Waygate button")
		quit(1);return
	# Seeded representative example for the desktop UI layout, not player loot.
	var rng:=RandomNumberGenerator.new()
	rng.seed=61071
	scene.state.pickup(ITEMS.roll(rng,13,3,"void_blade"))
	for i in 3: scene.state.pickup(ITEMS.roll(rng,5,0))
	scene.state.pickup(ITEMS.roll(rng,8,1))
	scene.state.toggle_item_lock(1)
	scene.hud.modal="bag"
	scene.hud.selection=0
	if not await _capture("res://build/preview-item.png"):
		quit(1)
		return
	# Actual touch flow to choose and recast an existing modifier.
	var original:Dictionary=scene.state.inventory[0].duplicate(true)
	for family in 3: scene.state.kiln_marks[family]=[5,10,10]
	var pressed:=false
	for target in scene.hud.ui_targets.duplicate():
		if target.action=="kiln_open":
			scene.hud._press(target.rect.get_center(),0)
			pressed=true
			break
	if not pressed or scene.hud.modal!="kiln":
		printerr("Kiln crafting button unavailable")
		quit(1);return
	scene.hud.kiln_family=KILN.family(original.affixes[0].stat)
	var wallet_before:int=scene.state.kiln_marks[scene.hud.kiln_family][2]
	if not await _capture("res://build/preview-kiln.png"): quit(1);return
	pressed=false
	for target in scene.hud.ui_targets.duplicate():
		if target.action=="kiln_craft":
			scene.hud._press(target.rect.get_center(),0)
			pressed=true
			break
	if not pressed or scene.state.kiln_marks[scene.hud.kiln_family][2]!=wallet_before-KILN.cost(original.level) or scene.state.inventory[0].affixes.slice(1)!=original.affixes.slice(1):
		printerr("Kiln touch craft transaction failed")
		quit(1);return
	scene.hud._close_modal()
	scene.hud.compare_mode=true
	if not await _capture("res://build/preview-compare.png"):
		quit(1)
		return
	scene.hud.compare_mode=false
	scene.state.pickup(ITEMS.roll(rng,13,4,"u_stars"))
	scene.hud.selection=scene.state.inventory.size()-1
	if not await _capture("res://build/preview-unique.png"):
		quit(1)
		return
	scene.hud.modal="auto"
	if not await _capture("res://build/preview-auto.png"):
		quit(1)
		return
	scene.hud.modal="bulk"
	scene.hud.bulk_rarity=0
	if not await _capture("res://build/preview-salvage.png"):
		quit(1)
		return
	scene.hud.modal="bag"
	scene.hud.selection=-1
	scene.hud.stat_view=true
	if not await _capture("res://build/preview-stats.png"):
		quit(1)
		return
	scene.hud.modal="skills"
	scene.hud.skill_slot=1
	scene.state.level=6
	scene.state.bind_skill(1,"stormglass")
	scene.state.links["stormglass"]=["fan","momentum"]
	if not await _capture("res://build/preview-skills.png"):
		quit(1)
		return
	scene.hud.modal="talents"
	scene.state.allocated=["origin","steel","veil","stride","clarity","well","confluence","archivist"]
	scene.state.points=3
	scene.hud.talent_sel="archivist"
	if not await _capture("res://build/preview-talents.png"):
		quit(1)
		return
	var tree_tapped:=false
	for target in scene.hud.ui_targets.duplicate():
		if target.action=="talent_focus" and target.value=="windborne":
			scene.hud._press(target.rect.get_center(),0)
			tree_tapped=true;break
	if not tree_tapped or scene.hud.talent_group!="weave" or scene.hud.talent_sel!="windborne":
		printerr("Overview failed to focus actual talent")
		quit(1);return
	if not await _capture("res://build/preview-talent-branch.png"):
		quit(1)
		return
	scene._open_menu()
	if not await _capture("res://build/preview-menu.png"):
		quit(1)
		return

	scene.state.map_unlocked=6
	scene.state.completed_tiers=[1,2,3,4,5]
	scene.state.grant_chart(6,2)
	scene.hud.map_selection=6
	scene.hud.modal="maps"
	scene.hud.route_selection=1
	scene._refresh_hud()
	if not await _capture("res://build/preview-maps.png"):
		quit(1)
		return
	scene.state.expedition=1
	while true:
		var flags:=DUNGEONS.league_flags(scene.state.run_seed,6,2)
		if flags.oath and flags.gravefault and flags.kiln and DUNGEONS.map_theme(scene.state.run_seed,2).style>=0: break
		scene.state.run_seed+=1
	scene._enter_map(6,1)
	for i in 3: await process_frame
	if scene.in_hideout or scene.in_arena:
		printerr("Preview failed to enter map")
		quit(1)
		return
	if not await _capture("res://build/preview-dungeon.png"):
		quit(1)
		return
	# Exercise the distinct PC hotbar visually without changing the mobile
	# screenshots used for the Play listing.
	scene.hud.desktop_controls=true
	scene.hud._layout_controls()
	if not await _capture("res://build/preview-desktop.png"):
		quit(1);return
	scene.hud.desktop_controls=false
	scene.hud._layout_controls()
	# Fight preview: captured from the actual cast and a marked retinue.
	scene.set_physics_process(false)
	scene.state.bind_skill(0,"kilnspite")
	scene.state.bind_skill(2,"rime")
	scene.state.bind_skill(3,"storm")
	scene.hero.position=scene.world.safe_spawn(scene.world.layout.kiln_positions[0]+Vector3(0,0,3.1),scene.world.layout.kiln_positions[0])
	scene.focus=scene.stats.max_focus
	scene.cooldowns.clear()
	scene._camera_follow(1.0)
	Engine.time_scale=0.015
	scene._cast("arc")
	scene._update_projectiles(0.065)
	scene._refresh_hud()
	if scene.projectiles.is_empty() or not await _capture("res://build/preview-kiln-combat.png"): quit(1);return
	scene.focus=scene.stats.max_focus
	scene._cast("rime")
	scene.focus=scene.stats.max_focus
	scene._cast("storm")
	scene._refresh_hud()
	if scene.effects.is_empty() or not await _capture("res://build/preview-spells.png"): quit(1);return
	Engine.time_scale=1.0
	scene.projectiles.clear()
	scene._sync_projectile_batches()
	# A real Gravefault clear reveals the next linked nest, not a random marker.
	scene.set_physics_process(false)
	for enemy in scene.enemies:
		enemy.active=false
		enemy.hide()
	scene.hero.position=scene.world.layout.fault_positions[0]
	scene._update_fault(0.01)
	scene._update_fault(1.01)
	for enemy in scene.enemies.duplicate():
		if enemy.encounter=="fault": scene._kill(enemy)
	var path:PackedVector3Array=scene.world.layout.fault_paths[0]
	scene.hero.position=path[path.size()/2]+Vector3(0,0.15,0)
	scene._camera_follow(1.0)
	scene._refresh_hud()
	if not await _capture("res://build/preview-gravefault-trail.png"):
		quit(1)
		return
	scene.hero.position=scene.world.layout.fault_positions[1]
	scene._update_fault(0.01)
	scene._update_fault(1.01)
	scene._camera_follow(1.0)
	scene._refresh_hud()
	if not await _capture("res://build/preview-gravefault.png"):
		quit(1)
		return
	for enemy in scene.enemies.duplicate():
		if enemy.encounter=="fault": scene._kill(enemy)
	scene.set_physics_process(true)
	# Cleared bell room example; no game save or production test override.
	scene.hero.position=scene.world.layout.oath_pos
	for enemy in scene.enemies:
		if scene._distance(enemy.position,scene.hero.position)<9:
			enemy.active=false
			enemy.hide()
	scene._camera_follow(1.0)
	scene._refresh_hud()
	if not await _capture("res://build/preview-bell.png"):
		quit(1)
		return
	scene._oath_action("start",-1)
	if scene.oath_countdown<=0:
		printerr("Preview failed to start warning")
		quit(1)
		return
	scene.set_physics_process(false)
	if not await _capture("res://build/preview-warning.png"):
		quit(1)
		return
	scene.set_physics_process(true)
	await scene._go_home()
	scene.hud.modal="oath"
	scene.state.oath_seals=18
	scene.state.loom_threads=6
	scene.state.hunt_marks=4
	for i in 10: scene.state.oath_cache.append(ITEMS.roll(rng,15,2))
	scene._refresh_hud()
	if not await _capture("res://build/preview-oath.png"):
		quit(1)
		return
	scene._oath_action("enter",-1)
	for i in 3: await process_frame
	if not scene.in_arena or not scene.world.arena_mode:
		printerr("Preview did not enter Belfry")
		quit(1)
		return
	scene.hero.position=Vector3(0,0.15,1)
	scene._camera_follow(1.0)
	if not await _capture("res://build/preview-belfry.png"):
		quit(1)
		return
	await scene._go_home()
	scene.hud.modal="oath"
	scene._oath_action("hart",-1)
	for i in 3: await process_frame
	if not scene.in_arena or scene.arena_kind!="hart":
		printerr("Preview did not enter Winter Court")
		quit(1)
		return
	scene.hero.position=Vector3(0,0.15,1)
	scene._camera_follow(1.0)
	if not await _capture("res://build/preview-hart.png"):
		quit(1)
		return
	await scene._go_home()
	scene.hud.modal="oath"
	scene._oath_action("threadless",-1)
	for i in 3: await process_frame
	if not scene.in_arena or scene.arena_kind!="threadless":
		quit(1)
		return
	scene.hero.position=Vector3(0,0.15,1)
	scene._camera_follow(1.0)
	if not await _capture("res://build/preview-threadless.png"):
		quit(1)
		return
	await scene._go_home()
	scene.state.sable_marks=4
	scene.state.map_unlocked=maxi(8,scene.state.map_unlocked)
	scene.hud.modal="oath"
	scene._oath_action("sable",-1)
	for i in 3: await process_frame
	if not scene.in_arena or scene.arena_kind!="sable" or not await _capture("res://build/preview-sable.png"):
		quit(1);return
	scene.set_physics_process(false)
	scene.state.bind_skill(0,"blackhail")
	scene.state.bind_skill(3,"sunshard")
	scene.hero.position=Vector3(0,0.15,0)
	scene._camera_follow(1.0)
	scene.focus=scene.stats.max_focus
	scene.cooldowns.clear()
	Engine.time_scale=0.015
	scene._cast("arc")
	scene._update_fields(0.02)
	scene.focus=scene.stats.max_focus
	scene._cast("storm")
	scene._refresh_hud()
	if not await _capture("res://build/preview-new-spells.png"): quit(1);return
	Engine.time_scale=1.0
	await scene._go_home()
	scene.hud.modal="maps"
	scene.state.grant_chart(4,1)
	while DUNGEONS.map_theme(scene.state.run_seed,scene.state.expedition+1).biome.id!="keep" or not DUNGEONS.league_flags(scene.state.run_seed,4,scene.state.expedition+1).loom: scene.state.run_seed+=1
	scene._enter_map(4,0)
	for i in 3: await process_frame
	if not await _capture("res://build/preview-keep.png"):
		quit(1)
		return
	scene.hero.position=scene.world.layout.loom_pos
	for enemy in scene.enemies:
		enemy.active=false
		enemy.hide()
	scene._camera_follow(1.0)
	scene._refresh_hud()
	if not await _capture("res://build/preview-loom.png"):
		quit(1)
		return
	scene.set_physics_process(false)
	# Exercise the real rendered touch target; direct model calls would miss
	# the original invisible interaction bug.
	var loom_tapped:=false
	for target in scene.hud.ui_targets.duplicate():
		if target.action=="oath_action" and target.value=="loom_normal":
			scene.hud._press(target.rect.get_center(),0)
			loom_tapped=true
			break
	if not loom_tapped or not scene.loom_active:
		printerr("Loom's rendered mobile interaction is missing")

		quit(1)
		return
	scene._update_loom(1.01)
	for enemy in scene.enemies.duplicate():
		if enemy.encounter=="loom": scene._kill(enemy)
	scene._update_loom(3.0)
	var defeated:=0
	for enemy in scene.enemies.duplicate():
		if enemy.encounter=="loom" and defeated<2:
			scene._kill(enemy)
			defeated+=1
	scene._update_loom(0.01)
	scene._refresh_hud()
	if not await _capture("res://build/preview-loom-combat.png"):
		quit(1)
		return
	for enemy in scene.enemies.duplicate():
		scene._kill(enemy)
	scene._update_loom(0.01)
	scene.hero.position=scene.world.start_pos
	scene._camera_follow(1.0)
	scene._refresh_hud()
	if not scene._can_teleport_end() or not await _capture("res://build/preview-teleport.png"):
		quit(1)
		return
	var tapped:=false
	for target in scene.hud.ui_targets.duplicate():
		if target.action=="teleport_end":
			scene.hud._press(target.rect.get_center(),0)
			tapped=true
			break
	if not tapped or scene._distance(scene.hero.position,scene.world.gate_pos)>=3.2 or scene.in_hideout:
		printerr("Teleport button failed to land near map exit")
		quit(1)
		return
	print("All release UI, terrain and three pinnacle arenas captured")
	quit(0)
