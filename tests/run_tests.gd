extends SceneTree
const ITEMS=preload("res://scripts/models/items.gd")
const CHARACTER=preload("res://scripts/models/character.gd")
const TALENTS=preload("res://scripts/models/talents.gd")
const COMBAT=preload("res://scripts/models/combat.gd")
const WORLD=preload("res://scripts/world.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+label)

func _run()->void:
	var a:=RandomNumberGenerator.new()
	var b:=RandomNumberGenerator.new()
	a.seed=42
	b.seed=42
	check(ITEMS.roll(a,4,3)==ITEMS.roll(b,4,3),"seed reproduces full item")
	for rarity in 4:
		for i in 50:
			var item:=ITEMS.roll(a,7,rarity)
			check(ITEMS.valid(item),"valid generated item")
			check(item.affixes.size()==rarity,"affix count matches rarity")
			var seen:={}
			for affix in item.affixes:
				check(not seen.has(affix.id),"no duplicate affix")
				seen[affix.id]=true
				check(affix.tier==3,"depth drives affix tier")
	var c=CHARACTER.new()
	c.initialize(83)
	check(c.stats().power==20,"starter weapon adds to stats")
	check(not c.allocate("steel"),"talent prerequisite")
	check(c.allocate("origin"),"starting talent")
	check(c.points==0 and c.stats().max_health==110,"talent consumes point and applies")
	check(not c.allocate("origin"),"no duplicate talent")
	check(c.award_xp(100)==2 and c.level==3,"level up across multiple thresholds")
	check(c.allocate("steel") and c.stats().power==27,"connected talent plus level scaling")
	var armor:=ITEMS.roll(a,3,2,"bulwark")
	check(c.pickup(armor),"pick up loot")
	check(c.equip(0) and c.equipment.armor.id==armor.id,"equip empty slot")
	check(c.stats().armor>3,"equipment applies armor")
	var replacement:=ITEMS.roll(a,4,3,"veilcoat")
	check(c.pickup(replacement) and c.equip(0) and c.inventory[0].id==armor.id,"equipment swap retains previous gear")
	check(c.salvage(0) and c.dust==5,"salvage grants dust")
	check(c.pickup(ITEMS.roll(a,2,2,"amber_seal")),"pickup for crafting")
	var old_id:String=c.inventory[0].id
	check(c.temper(0,a) and c.dust==0 and c.inventory[0].id!=old_id and c.inventory[0].rarity==2,"temper spends dust and preserves rarity")
	check(not c.temper(0,a),"reject insufficient currency")
	check(not c.equip(99) and not c.salvage(-1),"reject invalid indices")
	while c.inventory.size()<c.CAPACITY:
		c.pickup(ITEMS.roll(a,1))
	check(not c.pickup(ITEMS.roll(a,1)),"capacity enforced")
	var path:="user://gravenwake-test.json"
	check(c.save_to(path),"write character atomically")
	var loaded=CHARACTER.new()
	check(loaded.load_from(path) and loaded.level==c.level and loaded.equipment.armor.id==replacement.id and loaded.inventory.size()==c.CAPACITY,"save round trip")
	check(loaded.stats()==c.stats(),"stats survive save")
	c.dust=17
	check(c.save_to(path) and loaded.load_from(path) and loaded.dust==17,"atomic save replaces old save")
	DirAccess.remove_absolute(path)
	check(TALENTS.validate(["hunter","origin","steel","edge"])==["origin","steel","edge"],"invalid talent chain removed")
	check(COMBAT.mitigate(20,30)<COMBAT.mitigate(20,0),"armor mitigates attacks")
	check(COMBAT.cooldown("arc",c.stats())<COMBAT.SKILLS.arc.cooldown,"attack speed modifies cooldown")
	check(COMBAT.outgoing("lance",c.stats(),a).amount>0,"ability damage")
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.enemies.size()==18,"seeded zone spawn count")
	check(scene.hero.position.distance_to(WORLD.START)<1.0,"hero starts in zone")
	var enemy=scene.enemies[0]
	enemy.position=scene.hero.position+Vector3(0,0,-2)
	var before:float=enemy.hp
	scene._cast("arc")
	check(enemy.hp<before,"actual arc hits enemy")
	var after:float=enemy.hp
	scene._cast("arc")
	check(enemy.hp==after,"cooldown prevents spam")
	scene.cooldowns.clear()
	enemy.position=scene.hero.position+Vector3(0,0,-4)
	var focus:float=scene.focus
	scene._cast("lance")
	check(scene.focus<focus and scene.projectiles.size()==1,"projectile skill spends focus")
	for i in 30:
		scene._update_projectiles(1.0/60.0)
	check(not is_instance_valid(enemy) or not enemy.active or enemy.hp<after,"projectile hits")
	check(scene.drops.size()>0,"first kill guaranteed loot")
	if not scene.drops.is_empty():
		scene.hero.position=scene.drops[0].node.position
		scene._update_drops(0.1)
		check(scene.state.inventory.size()>0,"proximity collects real loot")
	var health:float=scene.hp
	scene._damage_player(20)
	check(scene.hp<health,"player receives mitigated damage")
	scene._cast("tonic")
	check(scene.hp>health-20 and scene.tonics==2,"restorative spends charge")
	var old_depth:int=scene.state.depth
	for e in scene.enemies.duplicate():
		e.hp=0.5
		scene._hit(e,"arc")
	check(scene.gate_open and scene.enemies.is_empty(),"clearing encounters opens descent")
	scene._advance()
	check(scene.state.depth==old_depth+1 and not scene.gate_open and scene.enemies.size()==18,"advance creates new depth")
	scene._damage_player(99999)
	check(scene.hp==0 and scene.hud.modal=="death","death opens recovery screen")
	scene._restart()
	await process_frame
	await process_frame
	check(scene.hp>0 and scene.hud.modal=="" and scene.state.depth==old_depth+1,"restart preserves character and depth")
	scene.queue_free()
	await process_frame
	print("GRAVENWAKE TESTS: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
