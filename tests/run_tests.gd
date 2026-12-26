extends SceneTree
const ITEMS=preload("res://scripts/models/items.gd")
const CHARACTER=preload("res://scripts/models/character.gd")
const TALENTS=preload("res://scripts/models/talents.gd")
const COMBAT=preload("res://scripts/models/combat.gd")
const STATS=preload("res://scripts/models/stats.gd")
const CONDITIONS=preload("res://scripts/models/conditions.gd")
const WORLD=preload("res://scripts/world.gd")
const BOOK=preload("res://scripts/models/skillbook.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+label)

func near(a:float,b:float)->bool:
	return absf(a-b)<0.0001

func seeded(value:int)->RandomNumberGenerator:
	var r:=RandomNumberGenerator.new()
	r.seed=value
	return r

func _run()->void:
	var a:=seeded(42)
	var b:=seeded(42)
	check(ITEMS.roll(a,4,3)==ITEMS.roll(b,4,3),"deterministic item")
	var base_ids:Dictionary={}
	var top_tiers:Dictionary={}
	for base in ITEMS.BASES:
		check(not base_ids.has(base.id),"unique base ID")
		base_ids[base.id]=true
		check(base.slot in ITEMS.SLOTS and STATS.valid_values(base.stats) and STATS.valid_values(base.implicit),"valid base data")
		for rarity in 4:
			for level in [1,4,7,15,40]:
				for i in 6:
					var item:=ITEMS.roll(a,level,rarity,base.id)
					check(ITEMS.valid(item),"valid generated item: "+str(base.id))
					var sides:=ITEMS.counts(item)
					check(sides.prefix<=ITEMS.LIMITS[rarity] and sides.suffix<=ITEMS.LIMITS[rarity],"prefix/suffix caps")
					check(item.affixes.size()==0 if rarity==0 else item.affixes.size()>0,"rarity count")
					var seen:Dictionary={}
					for affix in item.affixes:
						var def:=ITEMS.affix_by_id(affix.id)
						check(not seen.has(affix.group),"exclusive modifier group")
						seen[affix.group]=true
						check(affix.tier<=ITEMS.max_tier(level) and int(def.level)<=level,"item level gates affix and tier")
						check("*" in def.slots or base.slot in def.slots,"slot eligibility")
						if level>=15: top_tiers[affix.tier]=true
	check(top_tiers.size()==5,"all five weighted tiers reachable")
	var weights:Dictionary={}
	for def in ITEMS.AFFIXES:
		check(STATS.DEFAULTS.has(def.stat) and def.weight>0 and float(def.max)>=float(def.min),"affix catalog valid")
		check(not weights.has(def.id),"unique affix ID")
		weights[def.id]=true
	var forged:=ITEMS.roll(a,7,2,"ash_sabre")
	forged.stats.power=50000
	check(not ITEMS.valid(forged),"cached stat tampering rejected")
	forged=ITEMS.roll(a,7,2,"ash_sabre")
	forged.affixes.append(forged.affixes[0].duplicate(true))
	check(not ITEMS.valid(forged),"duplicate modifier rejected")
	forged=ITEMS.roll(a,1,2,"ash_sabre")
	forged.affixes[0].tier=5
	check(not ITEMS.valid(forged),"locked tier rejected")

	var c=CHARACTER.new()
	c.initialize(83)
	check(c.stats().power==20,"starter weapon retained")
	check(not c.allocate("steel"),"talent prerequisite")
	check(c.allocate("origin"),"starting talent")
	check(c.points==0 and c.stats().max_health==110,"talent applies")
	check(not c.allocate("origin"),"no duplicate talent")
	check(c.award_xp(100)==2 and c.level==3,"level up")
	check(c.allocate("steel") and c.stats().power==27,"connected talent")
	var armor:=ITEMS.roll(a,3,2,"bulwark")
	check(c.pickup(armor),"pickup")
	check(not c.pickup(armor),"reject duplicate ID")
	check(c.equip(0) and c.equipment.armor.id==armor.id,"equip empty slot")
	check(c.stats().armor>3,"equipment armor")
	var replacement:=ITEMS.roll(a,4,3,"veilcoat")
	check(c.pickup(replacement) and c.equip(0) and c.inventory[0].id==armor.id,"equipment swap")
	check(c.salvage(0) and c.dust==5 and c.shards==1 and c.sigils==1,"salvage currencies")
	check(c.pickup(ITEMS.roll(a,4,2,"amber_seal")),"pickup for crafting")
	var original:Dictionary=c.inventory[0].duplicate(true)
	check(c.temper(0,a) and c.dust==0 and c.inventory[0].id==original.id and c.inventory[0].rarity==2,"temper preserves identity/base/rarity")
	check(not c.temper(0,a),"reject insufficient currency")
	var before:Dictionary=c.inventory[0].duplicate(true)
	check(c.craft(0,"refine",a) and c.shards==0,"refine spends shard")
	var after:Dictionary=c.inventory[0]
	for i in after.affixes.size():
		check(after.affixes[i].id==before.affixes[i].id and after.affixes[i].tier==before.affixes[i].tier,"refine preserves affix and tier")
	before=after.duplicate(true)
	check(c.craft(0,"ascend",a) and c.sigils==0 and c.inventory[0].rarity==3,"ascension preserves old mods upgrades rarity")
	for i in before.affixes.size():
		check(c.inventory[0].affixes[i]==before.affixes[i],"ascend retains exact existing affix")
	check(not c.craft(0,"ascend",a),"reject top rarity")
	var common:=ITEMS.roll(a,3,0,"rime_rod")
	check(c.pickup(common),"common pickup")
	c.dust=3
	check(not c.craft(1,"inscribe",a) and c.dust==3,"failed craft never consumes currency")
	var fine:=ITEMS.roll(a,3,1,"rime_rod")
	while fine.affixes.size()!=1: fine=ITEMS.roll(a,3,1,"rime_rod")
	check(c.pickup(fine),"fine pickup")
	check(c.craft(2,"inscribe",a) and c.dust==0 and c.inventory[2].affixes.size()==2,"inscription adds one modifier")
	check(c.inventory[2].affixes[0]==fine.affixes[0],"inscribe keeps existing affix")
	check(not ITEMS.craft_possible(c.inventory[2],"inscribe"),"full fine cannot add")
	check(not c.equip(99) and not c.salvage(-1),"invalid index")
	check(c.unequip("armor") and not c.equipment.has("armor"),"unequip retains gear")
	check(not c.unequip("weapon"),"starter weapon slot stays equipped")
	check(c.equip(c.inventory.size()-1),"reequip")
	for slot in ITEMS.SLOTS:
		if slot in c.equipment: continue
		for base in ITEMS.BASES:
			if base.slot==slot:
				check(c.pickup(ITEMS.roll(a,4,1,base.id)) and c.equip(c.inventory.size()-1),"expanded equipment "+slot)
				break
	check(c.equipment.size()==8,"eight equipped slots")
	while c.inventory.size()<c.CAPACITY: c.pickup(ITEMS.roll(a,1))
	check(not c.pickup(ITEMS.roll(a,1)),"capacity")
	var path:="user://gravenwake-test-v2.json"
	check(c.save_to(path),"atomic save")
	var loaded=CHARACTER.new()
	check(loaded.load_from(path) and loaded.level==c.level and loaded.inventory.size()==c.CAPACITY,"save round trip")
	var roundtrip_ok:=true
	for key in c.stats():
		if not near(float(c.stats()[key]),float(loaded.stats()[key])):
			print("DIFFERENT STAT ",key,": ",c.stats()[key]," vs ",loaded.stats()[key])
			roundtrip_ok=false
	check(roundtrip_ok and loaded.shards==c.shards and loaded.sigils==c.sigils,"derived stats and currency survive")
	c.dust=17
	check(c.save_to(path) and loaded.load_from(path) and loaded.dust==17,"atomic replace")
	DirAccess.remove_absolute(path)
	# An actual v1-style record: no derived metadata, one affix, same instance ID.
	var legacy:Dictionary={"id":"old-weapon","base_id":"iron_edge","name":"Keen Iron Edge","slot":"weapon","rarity":1,"level":4,"stats":{"power":19.1,"attack_speed":0.052},"affixes":[{"id":"force","name":"Keen","stat":"power","tier":2,"value":3.5}]}
	var old_save:Dictionary={"version":1,"level":8,"xp":22,"points":5,"depth":4,"dust":23,"seed":743127,"inventory":[],"equipment":{"weapon":legacy},"allocated":["origin","steel","edge"]}
	var migrated=CHARACTER.new()
	check(migrated.restore(old_save),"v1 legacy save migrates")
	check(migrated.equipment.weapon.id=="old-weapon" and near(migrated.equipment.weapon.stats.power,19.1),"legacy roll preserved")
	check(migrated.level==8 and migrated.depth==4 and migrated.dust==23 and migrated.allocated.size()==3 and migrated.to_dict().version==3,"legacy progression preserved")
	var bad:=c.to_dict().duplicate(true)
	bad.inventory[0].stats.power=999
	var old_dust:int=loaded.dust
	check(not loaded.restore(bad) and loaded.dust==old_dust,"invalid save fails before state mutation")

	# Skill catalog, progression, links, cast plans and graph.
	var build=CHARACTER.new()
	build.initialize(114)
	check(build.loadout==BOOK.ACTIONS,"four starter action slots retained")
	check(not build.bind_skill(0,"barbs"),"locked skill cannot be bound")
	check(not build.toggle_support("arc","fan"),"incompatible support rejected")
	check(build.toggle_support("lance","fan"),"link compatible projectile support")
	check(not build.toggle_support("lance","weight"),"link socket capacity enforced")
	var fan:Dictionary=build.skill_profile("lance")
	check(fan.projectiles==3 and fan.cost>COMBAT.SKILLS.lance.cost,"fan changes actual cast plan")
	check(COMBAT.sum_damage(fan.packet)<COMBAT.sum_damage(COMBAT.packet("lance",build.stats())),"fan tradeoff scales per-projectile damage")
	check(build.toggle_support("lance","fan") and build.skill_links("lance").is_empty(),"unlink support")
	build.level=6
	check(build.bind_skill(0,"barbs") and build.action_skill("arc")=="barbs","new skill binds to attack button")
	check(build.bind_skill(1,"barbs") and build.action_skill("arc")=="lance" and build.action_skill("lance")=="barbs","binding duplicate swaps slots")
	check(build.toggle_support("barbs","needle") and build.toggle_support("barbs","relay"),"two sockets at level six")
	check(not build.toggle_support("barbs","fan"),"reject third support until unlocked")
	for i in 25: build.award_mastery("barbs")
	check(build.skill_rank("barbs")>build.skill_rank("lance"),"kill mastery bonus rewards killing skill")
	check(build.skill_rank("lance")>1,"equipped skills earn shared mastery")
	var plan:Dictionary=build.skill_profile("barbs")
	check(plan.pierce==2 and plan.chain==2 and plan.rank==build.skill_rank("barbs"),"pierce chain rank plan")
	check(BOOK.clean_links("lance",["fan","fan","needle","breadth","relay"],6,1)==["fan","needle"],"invalid or duplicate links removed and cap enforced")
	var base_packet:=COMBAT.packet("arc",STATS.DEFAULTS)
	var converted:=COMBAT.packet("arc",STATS.DEFAULTS,[BOOK.support_def("embers")])
	check(near(COMBAT.sum_damage(base_packet),COMBAT.sum_damage(converted)) and near(converted.fire,base_packet.physical*0.6),"raw conversion preserves total with neutral increases")
	var converted_stats:=STATS.DEFAULTS.duplicate()
	converted_stats.fire_inc=0.5
	converted_stats.physical_inc=0.8
	var converted_damage:=COMBAT.packet("arc",converted_stats,[BOOK.support_def("embers")])
	check(near(converted_damage.fire,base_packet.physical*0.6*1.5) and near(converted_damage.physical,base_packet.physical*0.4*1.8),"conversion scales destination once")
	var bounds:=STATS.DEFAULTS.duplicate()
	bounds.projectile_count=100
	bounds.pierce_count=50
	bounds.chain_count=50
	var bounded:=COMBAT.profile("lance",bounds,[BOOK.support_def("fan")],100)
	check(bounded.projectiles==7 and bounded.pierce==5 and bounded.chain==6 and bounded.rank==15,"bounded mechanics protect mobile performance")
	check(COMBAT.profile("arc",bounds).projectiles==0,"projectile stats do not apply to melee")
	var wide:=COMBAT.profile("rime",STATS.DEFAULTS,[BOOK.support_def("breadth")])
	check(wide.range>COMBAT.SKILLS.rime.range and near(pow(wide.range/COMBAT.SKILLS.rime.range,2),1.35),"area scales radius by square root")
	var saved_build:Dictionary=build.to_dict().duplicate(true)
	var restored=CHARACTER.new()
	check(restored.restore(saved_build) and restored.loadout==build.loadout and restored.skill_links("barbs")==build.skill_links("barbs") and restored.skill_rank("barbs")==build.skill_rank("barbs"),"skill build save roundtrip")
	saved_build.version=2
	saved_build.erase("loadout")
	saved_build.erase("mastery")
	saved_build.erase("links")
	check(restored.restore(saved_build) and restored.loadout==BOOK.ACTIONS and restored.skill_links("barbs").is_empty(),"schema 2 migration gets starter loadout")
	var graph_ids:Array=[]
	var cells:Dictionary={}
	for node in TALENTS.NODES:
		check(node.id not in graph_ids,"unique talent ID")
		graph_ids.append(node.id)
		var cell:=Vector2i(node.col,node.row)
		check(not cells.has(cell),"talent graph cell unoccupied")
		cells[cell]=true
		for key in node.stats: check(STATS.DEFAULTS.has(key),"talent stat registered")
	check(TALENTS.validate(graph_ids).size()==TALENTS.NODES.size(),"all talent nodes reachable")
	check(TALENTS.validate(["origin","veil","clarity","hastecast","archivist","confluence"]).has("confluence"),"alternate route unlocks junction")
	check(not TALENTS.can_refund("origin",["origin","steel"]),"refund cannot strand connected nodes")
	check(TALENTS.can_refund("steel",["origin","steel"]),"leaf refund permitted")
	build.points=1
	build.allocated=[]
	build.dust=1
	check(build.allocate("origin") and build.refund_talent("origin") and build.points==1 and build.dust==0,"refund is transactional")

	# Combat math: deterministic comparable packets/resolution.
	var stats:=STATS.DEFAULTS.duplicate(true)
	stats.power=20
	stats.spell_power=10
	stats.damage_inc=0.2
	stats.attack_inc=0.3
	stats.spell_inc=0.5
	stats.physical_inc=0.1
	var p:=COMBAT.packet("arc",stats,[{"requires":["attack"],"increased":0.1,"more":0.5},{"requires":["spell"],"more":9.0},{"requires":["melee"],"more":0.2}])
	check(near(p.physical,20*1.18*1.7*1.5*1.2),"additive increases and independent tagged multipliers")
	check(COMBAT.packet("lance",stats).has("fire") and not COMBAT.packet("lance",stats).has("physical"),"typed fire packet")
	check(COMBAT.packet("dash",stats).size()==2,"mixed damage packet")
	stats.fire_flat=4
	check(COMBAT.packet("arc",stats).has("fire"),"added damage component")
	check(COMBAT.cooldown("arc",{"attack_speed":0.5})<COMBAT.SKILLS.arc.cooldown,"attack speed")
	check(COMBAT.cooldown("lance",{"attack_speed":0.5})==COMBAT.SKILLS.lance.cooldown,"attack speed cannot scale spells")
	check(COMBAT.cooldown("lance",{"cast_speed":0.5})<COMBAT.SKILLS.lance.cooldown,"cast speed")
	check(COMBAT.hit_chance(100,100)==0.5 and COMBAT.hit_chance(100,0)==1.0,"accuracy vs evasion formula")
	check(COMBAT.mitigate(20,40)<20 and COMBAT.mitigate(200,40)/200>COMBAT.mitigate(20,40)/20,"armor less effective against large hits")
	var src:Dictionary={"crit_chance":0,"accuracy":100,"penetration":0}
	var raw:Dictionary={"fire":100,"physical":100}
	var naked:=COMBAT.resolve(raw,src,{},["spell"],seeded(90))
	var resisted:=COMBAT.resolve(raw,src,{"fire_res":0.75,"armor":50},["spell"],seeded(90))
	check(near(resisted.components.fire,naked.components.fire*0.25) and resisted.components.physical<naked.components.physical,"per-component mitigation")
	var pen:=COMBAT.resolve(raw,{"crit_chance":0,"penetration":0.20},{"fire_res":0.75,"armor":50},["spell"],seeded(90))
	check(near(pen.components.fire,naked.components.fire*0.45) and near(pen.components.physical,resisted.components.physical),"penetration affects resisted type only")
	var weak:=COMBAT.resolve({"frost":100},src,{"frost_res":-1},["spell"],seeded(9))
	var zero:=COMBAT.resolve({"frost":100},src,{},["spell"],seeded(9))
	check(near(weak.amount,zero.amount*1.5),"negative resistance capped")
	var miss_count:=0
	var block_count:=0
	var crit_count:=0
	for i in 400:
		var result:=COMBAT.resolve({"physical":20},{"accuracy":100,"crit_chance":0.5,"crit_multiplier":2.0},{"evasion":100,"block":0.5},["attack"],a)
		if result.missed:
			miss_count+=1
			check(result.amount==0 and not result.critical,"miss produces no damage")
		else:
			if result.blocked: block_count+=1
			if result.critical: crit_count+=1
	check(miss_count>150 and miss_count<250 and block_count>55 and crit_count>55,"seeded accuracy/block/crit rates")
	var cond=CONDITIONS.new()
	check(cond.apply("burn",10.0,2.5),"apply burn")
	check(not cond.apply("burn",5.0,10.0),"weaker burn cannot extend stronger")
	check(near(cond.tick(1.0),10.0) and near(cond.tick(9.0),15.0) and cond.active.is_empty(),"DoT exact expiration and no extra damage")
	check(cond.apply("chill",0.30,1.0) and near(cond.move_factor(),0.70),"chill reduces movement")
	check(cond.apply("shock",0.2,1.0) and near(cond.damage_taken(),0.2),"shock increases taken damage")
	cond.tick(1.0)
	check(cond.active.is_empty(),"status expiration")

	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.enemies.size()==18,"seeded zone")
	var enemy=scene.enemies[0]
	enemy.position=scene.hero.position+Vector3(0,0,-2)
	var hp_before:float=enemy.hp
	scene._cast("arc")
	check(enemy.hp<hp_before,"live attack damages")
	var hp_after:float=enemy.hp
	scene._cast("arc")
	check(enemy.hp==hp_after,"cooldown prevents spam")
	scene.cooldowns.clear()
	enemy.position=scene.hero.position+Vector3(0,0,-4)
	var focus_before:float=scene.focus
	scene._cast("lance")
	check(scene.focus<focus_before and scene.projectiles.size()==1,"projectile spends focus")
	for i in 30: scene._update_projectiles(1.0/60.0)
	check(not is_instance_valid(enemy) or not enemy.active or enemy.hp<hp_after,"projectile actual hit")
	if enemy in scene.enemies:
		enemy.hp=0.5
		scene._hit(enemy,"lance")
	check(scene.drops.size()>0,"guaranteed first loot")
	if not scene.drops.is_empty():
		scene.hero.position=scene.drops[0].node.position
		scene._update_drops(0.1)
		check(scene.state.inventory.size()>0,"proximity loot")
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	var next_enemy=scene.enemies[0]
	next_enemy.position=scene.hero.position+Vector3(0,0,-2)
	next_enemy.hp=next_enemy.max_hp+100.0
	scene._cast("rime")
	check(next_enemy.conditions.active.has("chill"),"rime applies actual chill")
	var prev_hp:float=next_enemy.hp
	scene._cast("storm")
	check(next_enemy.hp<prev_hp,"storm deals damage to nearby enemy")
	# Real volley: linked skill emits three projectiles; shared cast hit ledger
	# prevents multiple projectiles from hitting a single target.
	scene.state.level=6
	scene.stats=scene.state.stats()
	scene.state.links["lance"]=["fan","needle"]
	scene.projectiles.clear()
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	var test_target=scene.enemies[0]
	test_target.position=scene.hero.position+Vector3(0,0,-3)
	test_target.hp=1000
	var second=scene.enemies[1]
	second.position=scene.hero.position+Vector3(0,0,-6)
	second.hp=1000
	for i in range(2,scene.enemies.size()):
		scene.enemies[i].position=scene.hero.position+Vector3(12,0,float(i)*0.5)
	scene._cast("lance")
	check(scene.projectiles.size()==3,"live support spawns three projectiles")
	check(scene.projectiles[0].seen==scene.projectiles[1].seen,"volley shares hit group")
	for i in 35: scene._update_projectiles(1.0/60.0)
	check(test_target.hp<1000 and second.hp<1000,"live projectile pierces into second target")
	check(test_target.hp>850,"projectile target doesn't take all three hits")
	# Chain support redirects after impact. Use a separate cast with no pierce.
	for projectile in scene.projectiles: projectile.node.queue_free()
	scene.projectiles.clear()
	scene.state.links["lance"]=["relay"]
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	test_target.position=scene.hero.position+Vector3(0,0,-3)
	second.position=scene.hero.position+Vector3(3,0,-3)
	test_target.hp=1000;second.hp=1000
	scene._cast("lance")
	for i in 50: scene._update_projectiles(1.0/60.0)
	check(test_target.hp<1000 and second.hp<1000,"live projectile redirects with chain support")
	scene.state.links["lance"]=[]

	scene.stats.ward=25.0
	scene.ward=25.0
	var health:float=scene.hp
	scene._apply_player_damage(15.0)
	check(near(scene.ward,10) and near(scene.hp,health),"ward absorbs before health")
	scene._apply_player_damage(20.0)
	check(near(scene.ward,0) and near(scene.hp,health-10),"ward overflow reaches health")
	scene.cooldowns.clear()
	scene._cast("tonic")
	check(scene.hp>health-10 and scene.tonics==2,"tonic")
	next_enemy.hp=0.1
	next_enemy.conditions.apply("burn",5.0,1.0)
	var n:int=scene.enemies.size()
	scene._update_enemies(0.1)
	check(scene.enemies.size()==n-1,"DoT deaths use encounter progression")
	var old_depth:int=scene.state.depth
	for e in scene.enemies.duplicate():
		e.hp=0.1
		scene._hit(e,"lance")
	check(scene.gate_open and scene.enemies.is_empty(),"gate opens")
	check(scene.state.sigils>=1,"guardian pays crafting currency")
	scene._advance()
	check(scene.state.depth==old_depth+1 and not scene.gate_open,"new depth")
	scene._apply_player_damage(99999)
	check(scene.hp==0 and scene.hud.modal=="death","death recovery")
	scene._restart()
	await process_frame
	await process_frame
	check(scene.hp>0 and scene.hud.modal=="" and scene.state.depth==old_depth+1,"restart preserves progress")
	scene.queue_free()
	await process_frame
	print("GRAVENWAKE TESTS: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
