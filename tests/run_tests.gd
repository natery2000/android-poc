extends SceneTree
const KILN=preload("res://scripts/models/kiln.gd")
const ITEMS=preload("res://scripts/models/items.gd")
const CHARACTER=preload("res://scripts/models/character.gd")
const TALENTS=preload("res://scripts/models/talents.gd")
const COMBAT=preload("res://scripts/models/combat.gd")
const STATS=preload("res://scripts/models/stats.gd")
const CONDITIONS=preload("res://scripts/models/conditions.gd")
const WORLD=preload("res://scripts/world.gd")
const BOOK=preload("res://scripts/models/skillbook.gd")
const MAPS=preload("res://scripts/models/maps.gd")
const DUNGEONS=preload("res://scripts/models/dungeons.gd")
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
		if base.get("unique_only",false):
			var unique:=ITEMS.roll(a,int(base.min_level),4,base.id)
			check(ITEMS.valid(unique) and unique.rarity==4 and unique.affixes.is_empty(),"fixed unique validates")
			check(ITEMS.roll(a,int(base.min_level)-1,4,base.id).is_empty(),"unique item level gate")
			check(unique.stats==ITEMS.roll(a,40,4,base.id).stats,"unique stats fixed across item levels")
			for action in ["temper","inscribe","refine","ascend"]:
				check(not ITEMS.craft_possible(unique,action) and ITEMS.craft(unique,action,a).is_empty(),"unique cannot be rerolled")
			continue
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

	# All reroll/add/rarity operations use a base's original item level, not
	# character level, selected chart, or route. New endgame affixes unlock
	# exactly at 16/17/18 and remain eligible on legacy high-ilvl gear.
	for ilvl in range(1,19):
		var naked:=ITEMS.roll(a,ilvl,2,"ash_sabre")
		naked.affixes.clear()
		naked=ITEMS.rebuild(naked)
		var pool:=ITEMS.eligible(naked)
		var pool_ids:=pool.map(func(def): return def.id)
		for key in ["rending","salvo","illuminated"]:
			check((key in pool_ids)==(ilvl>=ITEMS.affix_by_id(key).level),"endgame affix ilvl eligibility "+key)
		for action in ["temper","inscribe","ascend"]:
			var crafted:=ITEMS.craft(naked,action,a)
			check(ITEMS.valid(crafted) and crafted.level==ilvl and crafted.base_id==naked.base_id and crafted.implicit==naked.implicit,"craft preserves base level "+action)
		for def in pool:
			var mod:=ITEMS._roll_affix(a,def,ilvl)
			var with_mod:=naked.duplicate(true)
			with_mod.affixes.append(mod)
			with_mod=ITEMS.rebuild(with_mod)
			check(ITEMS.valid(with_mod),"eligible craft produces valid mod")
			if ITEMS.craft_possible(with_mod,"refine"):
				var refined:=ITEMS.craft(with_mod,"refine",a)
				check(ITEMS.valid(refined) and refined.level==ilvl and refined.affixes[0].tier==mod.tier and refined.affixes[0].id==mod.id,"Refine preserves source ilvl and tier")

	# Every forge family obeys same-side replacement and source item gates,
	# preserves untouched lines exactly and never spends on invalid recipes.
	var kiln_char=CHARACTER.new()
	kiln_char.initialize(5601)
	check(kiln_char.begin_map(1,0),"kiln expedition starts")
	check(kiln_char.claim_kiln(0) and not kiln_char.claim_kiln(0) and kiln_char.kiln_marks[0]==[1,0,0],"each retinue banks once")
	check(kiln_char.claim_kiln(1) and kiln_char.claim_kiln(2) and kiln_char.kiln_clears==1,"full three-pack clear recorded")
	var v8:Dictionary=kiln_char.to_dict().duplicate(true)
	v8.version=8
	var migrated_kiln=CHARACTER.new()
	check(migrated_kiln.restore(v8) and migrated_kiln.kiln_marks==KILN.marks() and migrated_kiln.equipment==kiln_char.equipment,"v8 migration initializes kiln, preserves gear")
	var restored_kiln=CHARACTER.new()
	check(restored_kiln.restore(kiln_char.to_dict()) and restored_kiln.kiln_marks==kiln_char.kiln_marks and not restored_kiln.claim_kiln(2),"persisted currency and no duplicate claim")
	for family in 3:
		kiln_char.kiln_marks[family]=[100,0,0]
	for ilvl in [1,7,8,12,13,18]:
		for base in ["rift_staff","sages_lantern","bulwark","blood_band"]:
			var sample:=ITEMS.roll(a,ilvl,3,base)
			for line in range(-2,sample.affixes.size()):
				for family in 3:
					var pool:=ITEMS.kiln_pool(sample,line,family)
					var crafted:=ITEMS.kiln_craft(sample,line,family,a)
					if pool.is_empty():
						check(crafted.is_empty(),"empty kiln pool never destroys item")
						continue
					check(ITEMS.valid(crafted) and crafted.level==sample.level and crafted.base_id==sample.base_id and crafted.id==sample.id and crafted.implicit==sample.implicit,"kiln preserves identity and source level")
					var changed:Dictionary=crafted.affixes[line if line>=0 else -1]
					check(changed.tier<=ITEMS.max_tier(ilvl) and changed.side==(sample.affixes[line].side if line>=0 else ("prefix" if line==-1 else "suffix")),"only eligible side and tier; off-family possible")
					for j in sample.affixes.size():
						if j!=line: check(crafted.affixes[j]==sample.affixes[j],"unselected affixes exactly preserved")
	var kiln_high:=ITEMS.roll(a,18,2,"rift_staff")
	kiln_high.affixes.clear();kiln_high=ITEMS.rebuild(kiln_high)
	check(kiln_char.pickup(kiln_high),"high ilvl craft fixture")
	check(not kiln_char.can_kiln(0,-1,0),"low heat cannot craft endgame")
	var unchanged:Dictionary=kiln_char.to_dict().duplicate(true)
	check(not kiln_char.craft_kiln(0,-1,0,a) and kiln_char.to_dict()==unchanged,"invalid craft leaves wallet and item intact")
	kiln_char.kiln_marks[0][2]=10
	check(kiln_char.craft_kiln(0,-1,0,a) and kiln_char.kiln_marks[0]==[100,0,5] and kiln_char.inventory[0].affixes.size()==1,"exactly five high heat marks, adds one prefix")
	check(KILN.required_heat(7)==0 and KILN.required_heat(8)==1 and KILN.required_heat(12)==1 and KILN.required_heat(13)==2,"heat groups include boss +2 drops")
	var unique_kiln:=ITEMS.roll(a,14,4,"u_codex")
	check(ITEMS.kiln_pool(unique_kiln,-1,0).is_empty(),"unique protected from kiln")
	# Annealing uses existing currencies and costs, not a changed drop table.
	var anneal_rng:=seeded(88007)
	var anneal_char=CHARACTER.new();anneal_char.initialize(88007)
	var anneal_gear:=ITEMS.roll(anneal_rng,15,3,"rift_staff")
	var anneal_affix:Dictionary=anneal_gear.affixes[0]
	while anneal_affix.tier!=1 or anneal_affix.stat in ["skill_rank_bonus","pierce_count","chain_count","projectile_count"]:
		anneal_gear=ITEMS.roll(anneal_rng,15,3,"rift_staff")
		anneal_affix=anneal_gear.affixes[0]
	check(anneal_char.pickup(anneal_gear),"annealing fixture")
	anneal_char.sigils=0;anneal_char.shards=0
	var before_anneal:Dictionary=anneal_char.to_dict().duplicate(true)
	check(not anneal_char.craft_anneal(0,0,anneal_rng) and anneal_char.to_dict()==before_anneal,"cannot anneal without currency")
	anneal_char.sigils=100;anneal_char.shards=100
	var total_sigils:=0;var total_shards:=0
	for step in 4:
		var prior:Dictionary=anneal_char.inventory[0].duplicate(true)
		var cost:=ITEMS.anneal_cost(prior,0)
		total_sigils+=int(cost.sigils);total_shards+=int(cost.shards)
		check(anneal_char.craft_anneal(0,0,anneal_rng),"paid promotion succeeds")
		var improved:Dictionary=anneal_char.inventory[0]
		check(ITEMS.valid(improved) and improved.id==prior.id and improved.affixes[0].id==prior.affixes[0].id and improved.affixes[0].tier==prior.affixes[0].tier+1,"anneal preserves identity and improves one grade")
		check(improved.affixes.slice(1)==prior.affixes.slice(1),"anneal preserves every other modifier")
		check(anneal_char.sigils==100-total_sigils and anneal_char.shards==100-total_shards,"anneal debits exact cost")
	check(anneal_char.inventory[0].affixes[0].tier==5 and not anneal_char.can_anneal(0,0),"T1 is final tier")
	var low_gear:=ITEMS.roll(anneal_rng,1,2)
	check(ITEMS.anneal_cost(low_gear,0).is_empty() and ITEMS.anneal_cost(unique_kiln,0).is_empty(),"item level and unique cap annealing")
	var wallet:=[ [0,0,0],[9,2,5],[0,4,0] ]
	check(KILN.exchange_heat(wallet,1,13)==2 and KILN.exchange_heat(wallet,2,13)==-1,"exchange only usable single heat")
	check(KILN.exchange(wallet,1,0,2) and wallet==[[0,0,1],[9,2,3],[0,4,0]],"two surplus marks convert to same heat")
	var wallet_copy:=wallet.duplicate(true)
	check(not KILN.exchange(wallet,1,1,0) and not KILN.exchange(wallet,2,0,2) and wallet==wallet_copy,"invalid exchanges atomic")
	var kp:=COMBAT.profile("kilnspite",STATS.DEFAULTS)
	var kstats:=STATS.DEFAULTS.duplicate()
	kstats.projectile_count=2;kstats.projectile_speed_inc=0.30;kstats.cast_speed=0.30;kstats.fire_inc=0.5;kstats.spell_inc=0.2;kstats.spell_crit_chance=0.10
	var boosted:=COMBAT.profile("kilnspite",kstats,BOOK.descriptors(["needle","fan","affliction"]))
	check(kp.projectiles==3 and kp.pierce==1 and not kp.roaming and kp.packet.has("fire") and kp.packet.has("physical"),"Kilnspite native fire/physical spell fan with pierce")
	check(boosted.projectiles==7 and boosted.pierce==3 and boosted.velocity>kp.velocity and boosted.cooldown<kp.cooldown and boosted.ailment>kp.ailment and boosted.source.crit_chance>kp.source.crit_chance,"Kilnspite spell scaling vectors and links")

	var mixture:=ITEMS.roll(a,15,3,"rift_staff")
	mixture.affixes.clear(); mixture=ITEMS.rebuild(mixture)
	var off:=0
	for trial in 300:
		var outcome:=ITEMS.kiln_craft(mixture,-1,0,a)
		check(ITEMS.valid(outcome) and outcome.affixes.size()==1,"kiln remains valid with off-family outcome")
		if KILN.family(outcome.affixes[0].stat)!=0: off+=1
	check(off>45 and off<105,"kiln off-family chance approximately 25 percent")
	var sable_char=CHARACTER.new();sable_char.initialize(61402)
	check(sable_char.begin_map(1,0) and sable_char.claim_sable() and not sable_char.claim_sable(),"procession seals once per map")
	sable_char.sable_marks=4;sable_char.map_unlocked=8
	check(sable_char.begin_sable() and sable_char.sable_marks==0 and sable_char.claim_sable_boss() and not sable_char.claim_sable_boss(),"pinnacle entry, spend and one reward transaction")
	var sable_restored=CHARACTER.new()
	check(sable_restored.restore(sable_char.to_dict()) and sable_restored.sable_boss_wins==1 and sable_restored.sable_claimed==sable_char.expedition,"Sable save round trip")
	var old9:Dictionary=sable_char.to_dict().duplicate(true);old9.version=9
	for key in ["sable_marks","sable_claimed","sable_wins","sable_attempts","sable_boss_wins","sable_boss_claim"]: old9.erase(key)
	check(sable_restored.restore(old9) and sable_restored.sable_marks==0 and sable_restored.sable_attempts==0,"version nine migration")
	for id in ["u_sable_crown","u_ashen_heart","u_mourning_chain","u_bonebrace","u_snowblind","u_votive","u_ironpilgrim","u_undertow","u_candlewax","u_glint"]:
		var item:=ITEMS.roll(a,18,4,id)
		check(ITEMS.valid(item) and item.rarity==4 and not item.implicit.is_empty(),"new unique valid with tradeoff and stable identity "+id)
	var hail:=COMBAT.profile("blackhail",STATS.DEFAULTS,BOOK.descriptors(["enduring","lingering","breadth"]))
	check(hail.pulses>=4 and hail.field_radius>3.8 and hail.packet.has("frost") and hail.packet.has("void"),"Blackhail field, damage, duration and area supports")
	var sun:=COMBAT.profile("sunshard",STATS.DEFAULTS,BOOK.descriptors(["relay","conduction"]))
	check(sun.chain==3 and sun.packet.has("fire") and sun.packet.has("storm"),"Sunshard chain and hybrid damage")
	check(TALENTS.can_allocate("nullcraft",["origin"],1) and not TALENTS.can_allocate("duskcrown",["origin"],1),"new occult talent links")

	var c=CHARACTER.new()
	c.initialize(83)
	check(c.stats().power==20,"starter weapon retained")
	check(not c.allocate("steel"),"talent prerequisite")
	check(c.allocate("origin"),"starting talent")
	check(c.points==0 and c.stats().max_health==110,"talent applies")
	check(not c.allocate("origin"),"no duplicate talent")
	check(c.award_xp(223)==2 and c.level==3,"slower level up")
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
	check(migrated.level==8 and migrated.map_tier==4 and migrated.map_unlocked==4 and migrated.chart_count(4)==2 and migrated.dust==23 and migrated.allocated.is_empty() and migrated.points==8 and migrated.refunded_tree and migrated.to_dict().version==10,"legacy progression preserved")
	var bad:=c.to_dict().duplicate(true)
	bad.inventory[0].stats.power=999
	var old_dust:int=loaded.dust
	check(not loaded.restore(bad) and loaded.dust==old_dust,"invalid save fails before state mutation")

	# Bulk salvage is exact rarity, not an affix tier or cumulative threshold.
	var pack=CHARACTER.new()
	pack.initialize(31)
	for rarity in [0,1,0,2,3,1]: check(pack.pickup(ITEMS.roll(a,16,rarity)),"bulk fixture")
	var weapon_id:String=pack.equipment.weapon.id
	var protected_id:String=pack.inventory[0].id
	var retained_ids:Array=[pack.inventory[1].id,pack.inventory[3].id,pack.inventory[4].id,pack.inventory[5].id]
	check(pack.toggle_item_lock(0) and not pack.salvage(0),"locked item protected from individual salvage")
	check(pack.bulk_summary(0)=={"count":1,"dust":1,"shards":0,"sigils":0},"bulk exact count and currency preview")
	check(pack.bulk_salvage(0).count==1 and pack.dust==1 and pack.inventory.size()==5,"bulk commit correct payout")
	check(pack.equipment.weapon.id==weapon_id and pack.inventory[0].id==protected_id,"bulk preserves equipped and locked")
	for item in pack.inventory:
		check(item.id==protected_id or item.id in retained_ids,"bulk preserves all other rarities")
	check(pack.bulk_salvage(-1).count==0 and pack.bulk_salvage(99).count==0,"invalid bulk rarity harmless")
	check(pack.bulk_salvage(1)=={"count":2,"dust":6,"shards":2,"sigils":0},"fine salvage payout across pages")
	check(pack.begin_map(1,2) and pack.complete_map() and pack.begin_map(2,1),"chart progression fixture")
	# Compare a forged replacement against the complete character, not merely the item.
	var candidate:=ITEMS.roll(a,15,3,"sages_lantern")
	var current_snapshot:Dictionary=pack.to_dict().duplicate(true)
	var report:Dictionary=pack.compare_item(candidate)
	check(not report.is_empty() and report.skills.size()==4 and pack.to_dict()==current_snapshot,"comparison is nonmutating and covers each equipped skill")
	var actual=CHARACTER.new()
	check(actual.restore(current_snapshot) and actual.pickup(candidate) and actual.equip(actual.inventory.size()-1),"comparison fixture swaps exact candidate")
	var projected:Dictionary=pack.stats(candidate)
	var actual_stats:Dictionary=actual.stats()
	for key in STATS.DEFAULTS: check(near(projected[key],actual_stats[key]),"projected stat equals actual equip: "+key)
	for row in report.skills:
		var actual_plan:Dictionary=actual.skill_profile(row.id)
		check(near(row.after,COMBAT.estimate_plan(actual_plan)/float(actual_plan.cooldown)),"comparison DPS equals actual equip")
	var prior_bag:Array=pack.inventory.duplicate(true)
	var prior_dust:int=pack.dust
	check(pack.auto_salvage.is_empty() and not pack.toggle_auto_salvage(-1) and pack.toggle_auto_salvage(0),"auto-salvage requires explicit exact rarity opt-in")
	var incoming:=ITEMS.roll(a,12,0)
	check(pack.collect(incoming)=="salvaged" and pack.dust==prior_dust+1 and pack.inventory==prior_bag,"auto-salvage new Common only; existing locked and bag gear preserved")
	var fine_drop:=ITEMS.roll(a,12,1)
	check(pack.collect(fine_drop)=="picked" and pack.inventory[-1].id==fine_drop.id,"other rarity still collected")
	check(pack.collect(fine_drop)=="" and pack.collect(pack.equipment.weapon)=="","duplicate and equipped item reject")
	var auto_copy=CHARACTER.new()
	check(auto_copy.restore(pack.to_dict()) and auto_copy.auto_salvage==[0],"auto-salvage persisted in schema 5")
	while pack.inventory.size()<pack.CAPACITY: pack.pickup(ITEMS.roll(a,2,1))
	check(pack.collect(ITEMS.roll(a,2,0))=="salvaged","auto-salvage works with full inventory")
	check(pack.collect(ITEMS.roll(a,2,1))=="","unselected rarity not destroyed when full")
	check(pack.toggle_auto_salvage(0) and pack.collect(ITEMS.roll(a,2,0))=="","toggle off prevents salvage")
	var saved_route:Dictionary=pack.to_dict().duplicate(true)
	var loaded_route=CHARACTER.new()
	check(loaded_route.restore(saved_route) and loaded_route.route==1 and loaded_route.map_tier==2 and loaded_route.expedition==2 and loaded_route.is_locked(protected_id),"schema 7 persists map route and lock")
	saved_route.version=4
	check(loaded_route.restore(saved_route) and loaded_route.auto_salvage.is_empty(),"v4 defaults auto salvage off")
	saved_route.version=3
	check(loaded_route.restore(saved_route) and loaded_route.route==0 and loaded_route.expedition==0 and loaded_route.locked_items.is_empty(),"schema 3 migration defaults new fields")
	for def in ITEMS.AFFIXES:
		for tier in range(1,6):
			var span:=ITEMS.bounds(def,tier)
			var affix:Dictionary={"id":def.id,"stat":def.stat,"tier":tier,"value":snappedf(span.x,0.001)}
			var low:=ITEMS.roll_info(affix)
			affix.value=snappedf(span.y,0.001)
			var high:=ITEMS.roll_info(affix)
			check(near(low.low,snappedf(span.x,0.001)) and near(high.high,snappedf(span.y,0.001)),"roll display uses authoritative bounds")
			check(near(low.quality,1.0 if low.fixed else 0.0) and near(high.quality,1.0),"roll quality endpoints")
	check(ITEMS.display_tier(5)==1 and ITEMS.display_tier(1)==5,"tier labels strongest first without changing saved grades")
	check(ITEMS.roll_info({"id":"rank","stat":"skill_rank_bonus","tier":5,"value":2}).range=="1–2","Studied T1 precise range")
	# Validate hundreds of seeded connected room/corridor graphs and their path
	# grid, boss gates, spawn positions and route scaling.
	var distinct:Dictionary={}
	var styles:Dictionary={}
	var polygon_count:=0
	var orthogonal_count:=0
	var themes:Dictionary={}
	var castle_count:=0
	for seed_value in range(1,65):
		for route in 3:
			var depth:=1+seed_value%16
			var map:=DUNGEONS.generate(seed_value,depth,seed_value%4,route)
			check(map==DUNGEONS.generate(seed_value,depth,seed_value%4,route),"seeded dungeon deterministic")
			check(map.rooms.size()>=14 and map.rooms.size()<=25 and map.edges.size()==map.rooms.size()-1 and map.boss_room!=DUNGEONS.START_ROOM,"branched finite room graph")
			check(map.rooms[-2]==map.boss_room and map.rooms[-1]==map.exit_room and map.edges[-1]==[map.boss_room,map.exit_room],"guardian immediately precedes exit")
			check(map.edges.filter(func(e): return map.exit_room in e).size()==1 and map.edges.filter(func(e): return map.boss_room in e).size()==2,"exit leaf accessible only through guardian")
			check(map.oath_room not in [map.boss_room,map.exit_room,DUNGEONS.START_ROOM],"bell in ordinary room")
			check(map.has("oath_pos")==map.league_flags.oath and map.has("loom_pos")==map.league_flags.loom and (not map.league_flags.loom or map.tiles.has(DUNGEONS.tile_at(map.loom_pos))),"optional bell and optional reachable loom")
			check(map.hunt_positions.size()==(3 if map.league_flags.hunt else 0),"optional hunt cadence")
			check(map.fault_positions.size()==(3 if map.league_flags.gravefault else 0),"optional gravefault cadence")
			check(map.kiln_rooms.size()==(3 if map.league_flags.kiln else 0) and map.kiln_positions.size()==map.kiln_rooms.size() and map.league_flags.procession and map.tiles.has(DUNGEONS.tile_at(map.procession_pos)),"current league present in every map")
			for family in map.kiln_rooms.size():
				var kiln_pack:Array=map.spawn.filter(func(row): return row.get("kiln_family",-1)==family)
				check(map.kiln_rooms[family] not in [DUNGEONS.START_ROOM,map.boss_room,map.exit_room] and map.tiles.has(DUNGEONS.tile_at(map.kiln_positions[family])),"kiln site ordinary reachable room")
				check(kiln_pack.size()>=4 and kiln_pack.all(func(row): return row.room==map.kiln_rooms[family]) and kiln_pack.filter(func(row): return row.kiln_leader and row.elite).size()==1,"kiln pack marked with one elite foreman")
			check(map.room_shapes.size()==map.rooms.size(),"varied room footprint catalog")
			themes[map.biome.id]=true
			if map.biome.id in ["causeway","ravine"]:
				check(not map.geometry.is_empty() and map.layout_style.begins_with("Linear"),"linear theme never falls back to grid")
				for i in range(map.rooms.size()-1):
					check(map.edges[i]==[map.rooms[i],map.rooms[i+1]],"linear maps have one forward path")
				var mid:Vector2=Vector2(map.exit_lock.x,map.exit_lock.z)
				var normal:Vector2=map.exit_dir.orthogonal()
				check(not Geometry2D.is_point_in_polygon(mid+normal*2.94,map.geometry) and not Geometry2D.is_point_in_polygon(mid-normal*2.94,map.geometry),"linear guardian gate spans contour")
			if map.geometry.is_empty():
				orthogonal_count+=1
				if map.biome.id=="keep":
					castle_count+=1
					check(map.layout_style=="Fortified halls" and map.room_shapes.values().all(func(shape): return shape in [0,5,6]),"keep uses intentional rectangular architecture")
			else:
				polygon_count+=1
				styles[map.layout_style]=true
				check(not Geometry2D.triangulate_polygon(map.geometry).is_empty(),"continuous floor triangulates")
				var angled:=false
				for i in map.geometry.size():
					var d:Vector2=map.geometry[(i+1)%map.geometry.size()]-map.geometry[i]
					if absf(d.x)>0.15 and absf(d.y)>0.15: angled=true
				check(angled,"floor has actual non-orthogonal edges")
			check(map.fault_paths.size()==maxi(0,map.fault_rooms.size()-1),"fault joins consecutive sites")
			for i in map.fault_paths.size():
				var fault_a:Vector2i=map.fault_rooms[i]
				var fault_b:Vector2i=map.fault_rooms[i+1]
				check([fault_a,fault_b] in map.edges or [fault_b,fault_a] in map.edges,"fault advances to real neighboring room")
				var fault_path:PackedVector3Array=map.fault_paths[i]
				check(fault_path[0].distance_to(map.fault_positions[i])<0.12 and fault_path[-1].distance_to(map.fault_positions[i+1])<0.12,"fault vein joins node centers")
				for point in fault_path:
					check(DUNGEONS.line_open(map.tiles,point,point) if map.geometry.is_empty() else Geometry2D.is_point_in_polygon(Vector2(point.x,point.z),map.geometry),"fault channel on real walkable floor")
			for pos in map.fault_positions: check(map.tiles.has(DUNGEONS.tile_at(pos)) and pos!=map.get("loom_pos",Vector3.INF),"fault sites reachable")
			for pos in map.hunt_positions: check(pos!=map.get("oath_pos",Vector3.INF) and map.tiles.has(DUNGEONS.tile_at(pos)),"hunt trail on ordinary floor separate from bell")
			check(map.required==ceili(map.spawn.size()*0.75) and map.spawn.size()<=160,"clear requirement and enemy budget")
			distinct[str(map.rooms)+str(map.edges)]=true
			var start:=DUNGEONS.tile_at(map.start)
			var gate:=DUNGEONS.tile_at(map.gate)
			var grid:=DUNGEONS.navigation(map.tiles)
			var grid_path:=grid.get_id_path(start,gate)
			check(map.tiles.has(start) and map.tiles.has(gate) and not grid_path.is_empty(),"start and exit reachable")
			var exit_direction:Vector2=map.exit_dir
			var landing:Vector3=map.gate-Vector3(exit_direction.x,0,exit_direction.y)*2.7
			for step_index in range(6):
				var point:Vector3=landing.lerp(map.gate,float(step_index)/5.0)
				check(DUNGEONS.line_open(map.tiles,point,point) if map.geometry.is_empty() else Geometry2D.is_point_in_polygon(Vector2(point.x,point.z),map.geometry),"full-clear teleport landing and path to exit on real floor")
			var frontier:Array[Vector2i]=[start]
			var seen:Dictionary={start:true}
			while not frontier.is_empty():
				var cell:Vector2i=frontier.pop_back()
				for step in DUNGEONS.STEP:
					var next:Vector2i=cell+step
					if map.tiles.has(next) and not seen.has(next):
						seen[next]=true
						frontier.append(next)
			check(seen.size()==map.tiles.size(),"all generated floor cells connected")
			var elites:=0
			var bosses:=0
			for spawn in map.spawn:
				check(seen.has(DUNGEONS.tile_at(spawn.pos)),"spawn on reachable walkable tile")
				check(spawn.room!=DUNGEONS.START_ROOM and spawn.room!=map.exit_room,"no enemy spawn in entry or final room")
				if spawn.elite: elites+=1
				if spawn.kind=="guardian": bosses+=1
			check(bosses==1 and elites>=1+int(map.risk.elites),"elite budget and one guardian")
			check(DUNGEONS.line_open(map.tiles,map.start,map.start) and not DUNGEONS.line_open(map.tiles,map.start,Vector3(60,0,60)),"wall LOS blocks outside layout")
	check(distinct.size()>8,"varied room graph")
	check(polygon_count>70 and orthogonal_count>40 and styles.size()==5 and themes.size()==9 and castle_count>0,"organic and architectural map families vary")
	# Holding the expedition identity constant must hold the entire map
	# plan constant, even when selecting a different chart tier or risk.
	for sample in range(1,21):
		var expedition:=sample+1
		var layout_base:=DUNGEONS.generate(79123+sample*53,1,expedition,0)
		var layout_high:=DUNGEONS.generate(79123+sample*53,16,expedition,2)
		for layout_key in ["biome","rooms","edges","room_shapes","room_centers","geometry","tiles","edge_paths","start","gate","boss_room","exit_room","exit_dir","exit_lock","league_flags","kiln_rooms","kiln_positions","loom_pos","hunt_positions","fault_rooms","fault_paths","layout_style"]:
			check(layout_base.get(layout_key)==layout_high.get(layout_key),"layout unchanged by tier and route: "+layout_key)
		check(layout_high.spawn.size()>layout_base.spawn.size() and layout_high.risk.health>layout_base.risk.health,"difficulty and density still scale independently")
	var appearances:Dictionary={"oath":0,"hunt":0,"gravefault":0,"loom":0,"kiln":0}
	for i in 1000:
		var flags:=DUNGEONS.league_flags(71911+i*337,i%16+1,i)
		for key in appearances: appearances[key]+=int(flags[key])
	check(abs(appearances.oath-350)<60 and abs(appearances.hunt-450)<60 and abs(appearances.gravefault-350)<60 and abs(appearances.loom-400)<60 and abs(appearances.kiln-500)<70,"league cadence statistical sanity")
	var spell_stats:=STATS.DEFAULTS.duplicate()
	spell_stats.projectile_speed_inc=0.5;spell_stats.duration_inc=0.5;spell_stats.projectile_count=2;spell_stats.spell_crit_chance=0.12
	var mote:=COMBAT.profile("stormglass",spell_stats,BOOK.descriptors(["fan","momentum","enduring"]))
	check(mote.roaming and mote.projectiles==7 and near(mote.velocity,5.5575) and near(mote.duration,4.095) and near(mote.source.crit_chance,spell_stats.crit_chance+0.12),"roaming spell scales quantity, speed, lifetime and scoped crit")
	check(near(COMBAT.SKILLS.stormglass.velocity,2.85) and near(COMBAT.SKILLS.stormglass.cooldown,1.05) and near(COMBAT.SKILLS.stormglass.multiplier,0.54),"stormglass baseline balanced")
	check(DUNGEONS.route_def(0).loot<DUNGEONS.route_def(1).loot and DUNGEONS.route_def(1).loot<DUNGEONS.route_def(2).loot,"route reward scales with risk")

	# Skill catalog, progression, links, cast plans and graph.
	var pacing=CHARACTER.new()
	pacing.initialize(1)
	check(pacing.xp_needed()==84 and pacing.award_xp(83)==0 and pacing.award_xp(1)==1,"first character level takes three times prior XP")
	for i in 6: pacing.award_mastery("storm")
	check(pacing.skill_rank("storm")==1,"starter mastery no longer levels every few kills")
	var early:=COMBAT.profile("storm",pacing.stats())
	check(early.chain==1 and near(early.hop_factor,0.65) and early.range<7.0 and early.hop_range<4.0,"Brand starts at two short-range hits with meaningful decay")
	var powerbuild:=pacing.stats()
	powerbuild.spell_power=16.0
	powerbuild.power=27.5
	powerbuild.storm_flat=10.0
	var linked_storm:=COMBAT.profile("storm",powerbuild,[BOOK.support_def("weight"),BOOK.support_def("relay"),BOOK.support_def("conduction")],3)
	check(linked_storm.chain==3 and near(linked_storm.hop_factor,0.78),"Brand clear support restores some chain reach without removing falloff")
	check(COMBAT.estimate_plan(linked_storm)*pow(float(linked_storm.hop_factor),3)<27.0*1.2*1.55,"early fourth target cannot one-shot weakest Accursed normal")
	var focused:=COMBAT.profile("storm",powerbuild,[BOOK.support_def("grounding")],3)
	var plain:=COMBAT.profile("storm",powerbuild,[],3)
	check(focused.chain==0 and near(COMBAT.estimate_plan(focused),COMBAT.estimate_plan(plain)*1.4),"Grounding improves first hit in exchange for coverage")
	check(BOOK.eligible("storm","grounding",4) and BOOK.eligible("storm","conduction",3) and not BOOK.eligible("lance","grounding",4),"new supports are specific to chain skills")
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
	for node in TALENTS.NODES:
		for req in node.requires+node.any:
			var parent:=TALENTS.find(req)
			check(parent.group==node.group or parent.id=="origin","coherent discipline dependency")
			check(parent.row<node.row,"prerequisite is earlier in tree")
	check(TALENTS.validate(graph_ids).size()==TALENTS.NODES.size(),"all talent nodes reachable")
	check(TALENTS.validate(["origin","veil","clarity","well","confluence"]).has("confluence"),"alternate route unlocks junction")
	check(not TALENTS.can_refund("origin",["origin","steel"]),"refund cannot strand connected nodes")
	check(TALENTS.can_refund("steel",["origin","steel"]),"leaf refund permitted")
	build.points=1
	build.allocated=[]
	build.dust=1
	check(build.allocate("origin") and build.refund_talent("origin") and build.points==1 and build.dust==0,"refund is transactional")

	# New abilities, link tags and reward transactions.
	var wave:=COMBAT.profile("fault",STATS.DEFAULTS,BOOK.descriptors(["fracture"]))
	var field:=COMBAT.profile("censer",STATS.DEFAULTS,BOOK.descriptors(["lingering"]))
	check(wave.wave_width>1.5 and near(wave.range,9),"fault support widens not lengthens")
	check(field.pulses==4 and near(field.range,8.5) and field.cost>17,"field support extends duration")
	check(not BOOK.eligible("arc","fracture",10) and not BOOK.eligible("storm","lingering",10),"new support compatibility")
	var oath=CHARACTER.new()
	oath.initialize(717)
	check(oath.begin_map(1,0),"entry before oath")
	check(oath.begin_oath() and not oath.begin_oath(),"one oath per expedition")
	check(oath.bank_oath(3) and oath.oath_seals==6 and oath.oath_cache.size()==3 and oath.oath_cache[0].base_id in ["bellchain","oathband"],"maximum vow exclusive cache and seal reward")
	check(not oath.bank_oath(3),"no double bank")
	check(not oath.begin_pinnacle(),"one full Oath is insufficient")
	oath.oath_seals=18
	check(oath.begin_pinnacle() and oath.oath_seals==0 and not oath.begin_pinnacle(),"pinnacle entry consumes eighteen seals")
	check(oath.claim_pinnacle() and not oath.claim_pinnacle() and oath.oath_cache.size()==5 and oath.oath_cache[3].base_id=="bellcrown","pinnacle rewards exactly once")
	var restored_oath=CHARACTER.new()
	check(restored_oath.restore(oath.to_dict()) and restored_oath.oath_cache==oath.oath_cache and restored_oath.oath_seals==oath.oath_seals and restored_oath.oath_attempted==oath.oath_attempted and restored_oath.pinnacle_wins==1,"oath save roundtrip")
	check(not restored_oath.begin_oath() and not restored_oath.claim_pinnacle(),"no replay of persistent rewards on load")
	restored_oath.auto_salvage=[2,3]
	check(restored_oath.claim_cache(3) and restored_oath.inventory[0].base_id=="bellcrown","cache pickup bypasses auto salvage")
	# Claim All is global across pages, preserves rewards when the bag fills,
	# bypasses auto-salvage, and has no effect when repeated on an empty cache.
	var cache_test=CHARACTER.new()
	check(cache_test.restore(oath.to_dict()),"bulk cache claim fixture")
	cache_test.auto_salvage=[0,1,2,3]
	while cache_test.inventory.size()<cache_test.CAPACITY-2:
		check(cache_test.pickup(ITEMS.roll(a,15,2)),"fill bag fixture")
	var cache_before:Array=cache_test.oath_cache.duplicate(true)
	var coins_before:int=cache_test.dust
	check(cache_test.claim_all_cache()==2 and cache_test.inventory.size()==cache_test.CAPACITY,"claim all stops at capacity")
	check(cache_test.oath_cache==cache_before.slice(2) and cache_test.dust==coins_before,"claim all preserves unclaimed rewards and bypasses salvage")
	check(cache_test.claim_all_cache()==0 and cache_test.oath_cache==cache_before.slice(2),"claim all on full bag is safe")
	cache_test.inventory.clear()
	check(cache_test.claim_all_cache()==3 and cache_test.oath_cache.is_empty() and cache_test.claim_all_cache()==0,"claim remaining rewards exactly once")
	var cache_reload=CHARACTER.new()
	check(cache_reload.restore(cache_test.to_dict()) and cache_reload.oath_cache.is_empty() and cache_reload.inventory==cache_test.inventory,"bulk claim persists without loss or duplicate rewards")
	for i in 50:
		check(not ITEMS.base_by_id(ITEMS.roll(a,15,3).base_id).get("league_only",false),"exclusive bases not in ordinary drops")

	# Full capped map economy; every tier gets one guaranteed next chart.
	var charts=CHARACTER.new()
	charts.initialize(15)
	check(not charts.can_begin_map(2,0) and not charts.can_begin_map(17,0),"locked and out-of-range charts refused")
	for tier in range(1,17):
		check(MAPS.area_level(tier)==tier and MAPS.item_level(tier,true)==tier+1 and MAPS.item_level(tier,false,true)==tier+2,"area/elite/guardian item levels")
		check(charts.begin_map(tier,2),"tier entry with guaranteed chart")
		var count:int=charts.chart_count(tier)
		check(charts.complete_map() and not charts.complete_map(),"completion paid only once")
		if tier>1: check(charts.chart_count(tier)>count,"completion sustains same tier")
	check(charts.map_unlocked==16 and charts.completed_tiers.size()==16 and not charts.begin_map(17,0),"fixed sixteen tier endgame cap")
	var mapped=CHARACTER.new()
	check(mapped.restore(charts.to_dict()) and mapped.map_stock==charts.map_stock and mapped.completed_tiers==charts.completed_tiers,"map progression save roundtrip")
	var old6:Dictionary=charts.to_dict().duplicate(true)
	old6.version=6
	old6.erase("map_tier");old6.erase("map_unlocked");old6.depth=96
	check(mapped.restore(old6) and mapped.map_tier==16 and mapped.map_unlocked==16 and mapped.chart_count(16)==2,"infinite old depth migration safely caps at 16")
	var aspirant=CHARACTER.new()
	aspirant.initialize(88)
	aspirant.level=20
	aspirant.mastery["stormglass"]={"rank":8,"xp":0}
	check(not aspirant.can_exalt("stormglass"),"fourth link aspirational gate")
	aspirant.completed_tiers=[16]
	aspirant.map_unlocked=16
	aspirant.threadless_attempts=2;aspirant.threadless_wins=2;aspirant.sigil_pages=2
	check(aspirant.exalt("stormglass") and aspirant.socket_count("stormglass")==4 and not aspirant.exalt("lance") and aspirant.sigil_pages==0,"fourth socket permanently bound to one skill")
	for support in ["fan","momentum","enduring","weight"]: check(aspirant.toggle_support("stormglass",support),"four distinct compatible sockets")
	check(not aspirant.toggle_support("stormglass","needle"),"fifth link disallowed")
	var restored_exalt=CHARACTER.new()
	check(restored_exalt.restore(aspirant.to_dict()) and restored_exalt.exalted_skill=="stormglass" and restored_exalt.skill_links("stormglass").size()==4,"fourth support survives save")
	var pre10:Dictionary=aspirant.to_dict()
	pre10.version=7;pre10.oath_seals=6
	check(restored_exalt.restore(pre10) and restored_exalt.oath_seals==18 and restored_exalt.exalted_skill=="","v7 seals retain previous boss purchasing power")
	var uniques=CHARACTER.new()
	uniques.initialize(19)
	var stars:=ITEMS.roll(a,13,4,"u_stars")
	check(not uniques.toggle_auto_salvage(4) and uniques.collect(stars)=="picked" and uniques.bulk_salvage(4).count==0 and uniques.inventory[0].id==stars.id,"unique protected from both automated salvage methods")
	var hunt=CHARACTER.new()
	hunt.initialize(818)
	for i in 4:
		check(hunt.begin_map(1,0) and hunt.claim_hunt() and not hunt.claim_hunt(),"hunt mark awarded once per map")
	check(hunt.hunt_marks==4 and hunt.hunt_kills==4 and hunt.oath_cache[0].level==2,"quarry reward elite item level")
	check(hunt.begin_hart() and hunt.hunt_marks==0 and not hunt.begin_hart(),"Hart entry spends marks")
	check(hunt.claim_hart() and not hunt.claim_hart() and hunt.oath_cache[-2].base_id=="hartmantle" and hunt.oath_cache[-2].level==12,"Hart reward paid once at arena area+2")
	var persisted_hunt=CHARACTER.new()
	check(persisted_hunt.restore(hunt.to_dict()) and persisted_hunt.hart_wins==1 and persisted_hunt.oath_cache==hunt.oath_cache,"Hunt persistence")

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
	check(scene.in_hideout and scene.world.hideout_mode and scene.enemies.is_empty(),"new login enters a peaceful refuge")
	# The PC layout uses the same actions but has a compact, keyboard-labeled
	# row and no virtual joystick. Test both arrangements on the same scene.
	scene.hud.desktop_controls=true
	scene.hud._layout_controls()
	var first_pc:Vector2=scene.hud.skill_centers["arc"]
	var last_pc:Vector2=scene.hud.skill_centers["tonic"]
	check(first_pc.y==last_pc.y and near(last_pc.x-first_pc.x,400.0) and scene.hud.skill_radii.arc==33.0,"desktop horizontal hotbar")
	var key:=InputEventKey.new();key.pressed=true;key.physical_keycode=KEY_I
	scene.hud._input(key)
	check(scene.hud.modal=="bag","desktop keyboard opens bag")
	key.physical_keycode=KEY_ESCAPE;scene.hud._input(key)
	check(scene.hud.modal=="","escape closes desktop panel")
	scene.hud.held[-10]="arc"
	scene.hud._clear_pointer_input()
	check(scene.hud.held.is_empty() and scene.hud.steer==Vector2.ZERO,"focus loss releases held input")
	scene.hud.desktop_controls=false;scene.hud._layout_controls()
	check(scene.hud.skill_radii.arc==55.0 and scene.hud.skill_centers.arc.y!=scene.hud.skill_centers.rime.y,"Android control layout preserved")
	scene.hud.modal="maps"
	scene._enter_map(1,0)
	await process_frame
	await process_frame
	check(not scene.in_hideout and scene.state.map_tier==1 and scene.enemies.size()>25,"real hideout portal to large T1 map")
	for family in 3:
		var foreman=scene.enemies.filter(func(e): return e.kiln_family==family and e.kiln_leader)[0]
		foreman._prepare_attack(scene.hero.position,Vector3.FORWARD)
		foreman._prepare_attack(scene.hero.position,Vector3.FORWARD)
		check(foreman.strike_type==["fire","physical","storm"][family] and foreman.strike_hazard==(family==0),"retinue foremen implement distinct telegraphed patterns")
		foreman.windup=0;foreman.recovery=0;foreman.telegraph.visible=false

	for e in scene.enemies: check(scene._distance(e.position,scene.world.start_pos)>=10.0,"map safe spawn radius")
	var enemy=scene.enemies[0]
	enemy.position=scene.hero.position+Vector3(0,0,-2)
	enemy.defenses.evasion=0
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
		check(scene.state.inventory[-1].level==1 or scene.state.inventory[-1].level==2,"live map loot level ignores character level")
	scene.hero.position=scene.world.start_pos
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
	scene._sync_projectile_batches()
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	var test_target=scene.enemies[0]
	test_target.position=scene.hero.position+Vector3(0,0,-3)
	test_target.hp=1000
	test_target.defenses.evasion=0
	var second=scene.enemies[1]
	second.position=scene.hero.position+Vector3(0,0,-6)
	second.hp=1000
	second.defenses.evasion=0
	for i in range(2,scene.enemies.size()):
		scene.enemies[i].position=scene.hero.position+Vector3(12,0,float(i)*0.5)
	scene._cast("lance")
	check(scene.projectiles.size()==3,"live support spawns three projectiles")
	check(scene.projectiles[0].seen==scene.projectiles[1].seen,"volley shares hit group")
	for i in 35: scene._update_projectiles(1.0/60.0)
	check(test_target.hp<1000 and second.hp<1000,"live projectile pierces into second target")
	check(test_target.hp>850,"projectile target doesn't take all three hits")
	# Chain support redirects after impact. Use a separate cast with no pierce.
	scene.projectiles.clear()
	scene._sync_projectile_batches()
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
	# Both skills run their live mechanics, including repeat field pulses.
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	test_target.position=scene.hero.position+Vector3(0,0,-3)
	second.position=scene.hero.position+Vector3(0,0,-6)
	test_target.hp=1000;second.hp=1000
	scene.state.bind_skill(0,"fault")
	scene._cast("arc")
	check(test_target.hp<1000 and second.hp<1000,"faultline hits two aligned targets")
	scene.state.bind_skill(1,"censer")
	scene.state.links["censer"]=["lingering"]
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	scene._cast("lance")
	check(scene.fields.size()==1,"censer creates persistent field")
	var pre_pulse:float=test_target.hp
	scene._update_fields(0.01)
	var post_pulse:float=test_target.hp
	scene._update_fields(0.65)
	check(post_pulse<pre_pulse and test_target.hp<post_pulse,"field damage repeats on interval")
	scene._update_fields(0.65)
	scene._update_fields(0.65)
	check(scene.fields.is_empty(),"four-pulse field expires")

	# A real roaming cast reflects from a wall, carries its snapshot and expires.
	scene.projectiles.clear()
	scene._sync_projectile_batches()
	scene.state.bind_skill(2,"stormglass")
	scene.state.links["stormglass"]=["fan","momentum"]
	scene.cooldowns.clear()
	scene.focus=scene.stats.max_focus
	scene._cast("rime")
	check(scene.projectiles.size()==5 and scene.projectiles[0].roaming,"live stormglass volley spawns five motes")
	if not scene.projectiles.is_empty():
		var mote_live:Dictionary=scene.projectiles[0]
		var edge_tile:=DUNGEONS.tile_at(scene.world.start_pos)+Vector2i(0,1)
		mote_live.position=DUNGEONS.world_pos(edge_tile)+Vector3(0,0.45,0.9)
		mote_live.direction=Vector3(0,0,1)
		mote_live.phase=0.0
		scene._update_projectiles(0.1)
		check(mote_live in scene.projectiles and mote_live.direction.z<0,"stormglass reflects at a real wall")
	# All motes share a target ledger across their entire lifetime.
	test_target.position=scene.hero.position+Vector3(0,0,-2)
	test_target.hp=1000
	for live_mote in scene.projectiles:
		live_mote.position=test_target.position+Vector3(0,0.45,0.2)
		live_mote.direction=Vector3.FORWARD
		live_mote.phase=0.0
	scene._update_projectiles(0.02)
	var once:float=test_target.hp
	check(once<1000 and scene.projectiles[0].seen.has(test_target.get_instance_id()),"stormglass hits once and shares the hit ledger")
	scene.combat_clock+=1.0
	for live_mote in scene.projectiles:
		live_mote.position=test_target.position+Vector3(0,0.45,0.2)
		live_mote.direction=Vector3.FORWARD
	scene._update_projectiles(0.02)
	check(near(test_target.hp,once),"bounces and simultaneous motes cannot re-hit enemy in same cast")
	for projectile in scene.projectiles: projectile.remaining=0.001
	scene._update_projectiles(0.01)
	check(scene.projectiles.is_empty(),"stormglass expires after lifetime")
	check(scene.projectile_batches["stormglass"].multimesh.visible_instance_count==0,"expired projectiles disappear from batch")
	var stress:=COMBAT.profile("stormglass",scene.stats)
	stress.projectiles=12
	for i in 8: scene._spawn_volley(stress,Vector3.FORWARD)
	check(scene.projectiles.size()==scene.MAX_PROJECTILES and scene.projectile_batches["stormglass"].multimesh.visible_instance_count==scene.MAX_PROJECTILES,"96 projectiles share one mesh batch")
	for i in 12: scene._update_projectiles(1.0/60.0)
	check(scene.projectile_batches["stormglass"].multimesh.visible_instance_count==scene.projectiles.size(),"batch tracks live projectiles during update")
	scene.projectiles.clear()
	scene._sync_projectile_batches()
	scene.state.bind_skill(2,"kilnspite")
	scene.state.links["kilnspite"]=[]
	scene.cooldowns.clear();scene.focus=scene.stats.max_focus
	test_target.hp=1000;second.hp=1000
	test_target.position=scene.hero.position+Vector3(0,0,-2)
	second.position=scene.hero.position+Vector3(0,0,-4)
	scene._cast("rime")
	check(scene.projectiles.size()==3 and scene.projectiles[0].pierce==1 and scene.projectiles[0].plan.id=="kilnspite","live Kilnspite three splinters")
	for i in 50: scene._update_projectiles(1.0/60.0)
	check(test_target.hp<1000 and second.hp<1000 and test_target.hp>850,"live splinters hit two enemies but do not shotgun one target")
	scene.projectiles.clear()
	scene._sync_projectile_batches()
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
	for e in scene.enemies.duplicate():
		e.hp=0.1
		scene._hit(e,"lance")
	check(scene.gate_open and scene.enemies.is_empty(),"map gate opens")
	check(scene.kiln_remaining==[0,0,0] and scene.state.kiln_claimed==7 and scene.state.kiln_clears==1,"live full clear automatically finishes retinues")
	for family in 3: check(scene.state.kiln_marks[family][0]==1 and not scene.world.event_markers["kiln%d" % family].visible,"kiln currency and marker updated without click")
	check(scene._can_teleport_end(),"full clear unlocks teleport")
	var full_clear_drops:int=scene.drops.size()
	scene._teleport_end()
	check(not scene.in_hideout and scene._distance(scene.hero.position,scene.world.gate_pos)>1.65 and scene._distance(scene.hero.position,scene.world.gate_pos)<3.2 and scene.world.point_open(scene.hero.position),"teleport lands inside safe exit chamber without immediately leaving")
	check(scene.drops.size()==full_clear_drops and scene.hero.velocity==Vector3.ZERO,"teleport preserves loot and clears movement")
	check(scene.state.sigils>=1 and scene.state.map_unlocked==2 and scene.state.chart_count(2)>=1,"guardian and completion pay currency and next chart")
	scene.hero.position=scene.world.gate_pos
	scene._physics_process(0.01)
	await process_frame
	await process_frame
	check(scene.in_hideout and scene.enemies.is_empty(),"automatic final room portal returns to refuge")
	scene.hud.modal="maps"
	while true:
		var flags:=DUNGEONS.league_flags(scene.state.run_seed,2,2)
		if flags.oath and flags.hunt and flags.gravefault and flags.loom and DUNGEONS.map_theme(scene.state.run_seed,2).style>=0: break
		scene.state.run_seed+=1
	scene._enter_map(2,2)
	check(scene.hud.modal=="loading" and scene.transitioning,"map entry acknowledges loading")
	await process_frame
	await process_frame
	check(not scene.in_hideout and scene.state.map_tier==2 and scene.state.route==2 and scene.state.expedition==2 and not scene.gate_open,"T2 route entered through hideout")
	check(scene.world.risk.health==DUNGEONS.ROUTES[2].health and scene.world.layout.rooms.size()>=10,"larger procedural map and route modifier")
	check(scene.hero.position.distance_to(scene.world.start_pos)<0.01,"map entry uses generated spawn")
	check(scene.world.exit_barrier.collision_layer!=0 and scene.world.exit_barrier.visible,"exit chamber physically sealed")
	var boss_enemy
	for e in scene.enemies:
		if e.kind=="guardian": boss_enemy=e
	check(boss_enemy!=null and boss_enemy.boss_style!="","distinct guardian")
	if boss_enemy!=null:
		boss_enemy._prepare_attack(scene.hero.position,Vector3.FORWARD)
		var first_radius:float=boss_enemy.strike_radius
		boss_enemy.hp=boss_enemy.max_hp*0.4
		boss_enemy._prepare_attack(scene.hero.position,Vector3.FORWARD)
		check(boss_enemy.strike_radius!=first_radius and boss_enemy.strike_damage>boss_enemy.attack_damage,"guardian alternate and enraged attacks")
	scene._kill(boss_enemy)
	check(scene.boss_defeated and not scene.gate_open,"guardian alone does not complete map")
	while scene.kills<scene.world.required_kills: scene._kill(scene.enemies[0])
	check(scene.gate_open and not scene.enemies.is_empty(),"75 percent quota and guardian open gate")
	var partial_position:Vector3=scene.hero.position
	scene._teleport_end()
	check(not scene._can_teleport_end() and scene.hero.position==partial_position,"no teleport at partial clear")
	check(scene.world.exit_barrier.collision_layer==0 and not scene.world.exit_barrier.visible,"gate barrier removed with objectives")
	check(scene.state.map_unlocked==3 and scene.state.chart_count(3)>=1,"completion unlocks next tier")

	# Direct mobile bell action, delayed directional spawning, and auto-bank.
	scene.hero.position=scene.world.layout.oath_pos
	for e in scene.enemies.duplicate():
		if scene._distance(e.position,scene.world.layout.oath_pos)<7.0: scene._kill(e)
	var regular_kills:int=scene.kills
	var prior_foes:int=scene.enemies.size()
	scene.hud.modal=""
	scene._oath_action("start",-1)
	check(scene.oath_stage==1 and scene.oath_remaining==3 and scene.oath_countdown==1.0 and scene.enemies.size()==prior_foes and scene.hud.modal=="","bell starts visible countdown, no menu or instant ambush")
	for stage in range(1,4):
		scene._update_oath(0.45)
		check(scene.oath_countdown>0 and scene.enemies.size()==prior_foes,"warning precedes every wave")
		scene._update_oath(0.56)
		check(scene.oath_countdown==0 and scene.enemies.size()==prior_foes+stage+2,"wave spawns after warning")
		for e in scene.enemies.duplicate():
			if e.encounter=="oath":
				check(scene._distance(e.position,scene.world.layout.oath_pos)>=2.7 and scene.world.point_open(e.position),"foe spawns at far side within real floor, not at bell")
				scene._kill(e)
		check(scene.oath_remaining==0 and scene.kills==regular_kills,"Oath kills don't alter map quota")
		if stage<3: scene._oath_action("escalate",-1)
	check(scene.oath_banked and scene.state.oath_seals==6 and scene.state.oath_cache.size()==3,"final Vow auto-banks seals and gear without further input")
	scene._oath_action("bank",-1)
	check(scene.state.oath_seals==6,"cannot duplicate automatic bank")
	scene._refresh_hud()
	check(not scene.world.oath_marker.visible and not is_finite(scene.hud.map_oath.x) and not scene._near_bell(),"completed bell disappears from world, minimap and interaction")

	for at in scene.world.layout.hunt_positions:
		for e in scene.enemies.duplicate():
			if e.encounter=="normal" and scene._distance(e.position,at)<6.5: scene._kill(e)
		scene.hero.position=at
		scene._update_hunt()
	check(scene.hunt_traces.size()==3 and is_instance_valid(scene.hunt_quarry) and scene._distance(scene.hero.position,scene.hunt_quarry.position)>8,"three signs reveal distant quarry without menu")
	for e in scene.enemies.duplicate():
		if e.encounter=="normal": scene._kill(e)
	check(not scene._can_teleport_end(),"living quarry blocks shortcut even after full normal clear")
	var quota:int=scene.kills
	scene._kill(scene.hunt_quarry)
	check(scene.hunt_done and scene.state.hunt_marks==1 and scene.kills==quota and scene.state.oath_cache.size()==4,"quarry rewards independent of map clear quota")

	scene.hero.position=scene.world.layout.loom_pos
	for e in scene.enemies.duplicate():
		if e.encounter=="normal" and scene._distance(e.position,scene.hero.position)<6.5: scene._kill(e)
	# The cache needs just one free slot, not a hidden five-slot threshold.
	var cached_rewards:Array=scene.state.oath_cache.duplicate(true)
	while scene.state.oath_cache.size()<scene.state.CACHE_CAPACITY-1:
		scene.state.oath_cache.append(cached_rewards[0].duplicate(true))
	check(scene._loom_ready(),"Loom remains interactable with one free cache slot")
	scene.state.oath_cache.append(cached_rewards[0].duplicate(true))
	check(not scene._loom_ready() and scene._loom_block_reason().contains("cache full"),"full cache blocks with a specific explanation")
	scene.state.oath_cache.assign(cached_rewards)
	scene.hero.position=scene.world.layout.loom_pos+Vector3(3.9,0,0)
	check(scene._loom_ready(),"wider approach radius is interactable")
	scene.hero.position=scene.world.layout.loom_pos
	scene._oath_action("loom_risk",-1)
	check(scene.loom_active and not scene._can_teleport_end(),"Loom starts after local clear and blocks shortcut")
	scene._update_loom(1.1)
	for e in scene.enemies.duplicate():
		if e.encounter=="loom": scene._kill(e)
	scene._update_loom(4.0)
	check(scene.loom_wave==2 and near(scene.loom_progress,0.45) and scene.loom_remaining==5,"final weave starts at 45 percent")
	scene.hero.position=scene.world.start_pos
	for e in scene.enemies.duplicate():
		if e.encounter=="loom":
			var loom_before:float=scene.loom_progress
			scene._kill(e)
			scene._update_loom(0.01)
			check(scene.loom_progress>loom_before,"final weave bar advances with each kill even outside charge radius")
	scene._update_loom(0.01)
	check(scene.loom_done and scene.state.loom_threads==2 and scene.state.oath_cache.size()==5,"overcharged loom auto-banks two threads")
	check(scene.world.fault_channels.size()==2 and not scene.world.fault_channels[0].visible,"fault trails initially dormant")
	var site_index:=0
	for at in scene.world.layout.fault_positions:
		for e in scene.enemies.duplicate():
			if e.encounter=="normal" and scene._distance(e.position,at)<6.5: scene._kill(e)
		scene.hero.position=at
		scene._update_fault(0.01)
		scene._update_fault(1.01)
		for e in scene.enemies.duplicate():
			if e.encounter=="fault":
				check(e.is_creature() and scene.world.point_open(e.position),"gravefault spawns creatures on walkable ground")
				if e.kind=="guardian": check(e.boss_style=="gravefault" and e.label_name=="The Rootburrow Wyrm","nonhuman final boss")
				scene._kill(e)
		if site_index<2: check(scene.world.fault_channels[site_index].visible and scene.world.fault_markers[site_index+1].visible,"wave clear exposes contiguous trail and next marker")
		site_index+=1
	check(scene.fault_done and scene.state.fault_wins==1 and scene.state.oath_cache.size()==6,"three gravefault sites seal and reward once")
	check(scene._can_teleport_end(),"clearing all active encounters unlocks shortcut")
	scene._teleport_end()
	check(scene.world.point_open(scene.hero.position) and scene._distance(scene.hero.position,scene.world.gate_pos)>1.65 and scene._distance(scene.hero.position,scene.world.gate_pos)<3.2,"angled exit teleport is safe")
	var exp:int=scene.state.expedition
	scene.hero.position=scene.world.gate_pos
	scene._request_home(false)
	await process_frame
	await process_frame
	check(scene.in_hideout,"map return before pinnacle")
	scene.state.oath_seals=18
	scene.hud.modal="oath"
	scene._oath_action("enter",-1)
	await process_frame
	await process_frame
	check(scene.in_arena and not scene.in_hideout and scene.world.arena_mode and scene.state.oath_seals==0 and scene.state.expedition==exp,"Belfry enters directly from refuge")
	var pinnacle=scene.arena_boss
	check(pinnacle!=null and pinnacle.boss_style=="bellkeeper" and near(pinnacle.max_hp,145.0*(1.0+0.20*(scene.arena_level-1))*63.0),"pinnacle boss distinct stats")
	if pinnacle!=null:
		pinnacle._prepare_attack(scene.hero.position,Vector3.FORWARD)
		var radius1:float=pinnacle.strike_radius
		pinnacle._prepare_attack(scene.hero.position,Vector3.FORWARD)
		check(pinnacle.strike_radius!=radius1,"pinnacle patterns alternate")
		for phase in range(1,3):
			check(not scene._deal_enemy_damage(pinnacle,999999) and pinnacle.shielded and scene.arena_phase==phase and scene.arena_shield==2,"massive hit stops at phase threshold")
			var sealed_hp:float=pinnacle.hp
			scene._deal_enemy_damage(pinnacle,999999)
			check(near(pinnacle.hp,sealed_hp),"sealed boss immune including damage over time")
			for e in scene.enemies.duplicate():
				if e.encounter=="seal": scene._kill(e)
			check(not pinnacle.shielded and scene.arena_shield==0,"attendant deaths unseal boss")
		check(scene._deal_enemy_damage(pinnacle,999999),"final phase can be defeated")
		scene._kill(pinnacle)
		check(scene.arena_done and scene.gate_open and scene.state.pinnacle_wins==1 and scene.state.oath_cache.size()==8,"pinnacle victory pays cache and return gate")
	scene.hero.position=scene.world.gate_pos
	scene._request_home(false)
	await process_frame
	await process_frame
	check(scene.in_hideout and scene.state.expedition==exp and scene.state.map_tier==2,"boss return preserves map progress")

	# Actual second arena mechanics (legal test fixture supplies remaining marks).
	scene.state.hunt_marks=4
	scene.hud.modal="oath"
	scene._oath_action("hart",-1)
	await process_frame
	await process_frame
	check(scene.in_arena and scene.arena_kind=="hart" and scene.state.hunt_marks==0 and scene.arena_level==10,"Winter Court portal consumes marks")
	var hart=scene.arena_boss
	check(hart!=null and hart.boss_style=="hart" and near(hart.max_hp,145.0*(1.0+0.20*(scene.arena_level-1))*58.5),"Hart 15x life")
	if hart!=null:
		hart._prepare_attack(Vector3(0,0,-2),Vector3.FORWARD)
		hart._prepare_attack(Vector3(0,0,-2),Vector3.FORWARD)
		check(hart.strike_hazard,"Hart second pattern creates lingering frost")
		hart.alerted=true
		hart.windup=0.01
		scene._update_enemies(0.05)
		check(scene.hazards.size()==1,"actual Hart strike leaves a frost patch")
		scene.hero.position=Vector3(0,0,-2)
		scene.ward=0
		var before_hart:float=scene.hp
		scene._update_hazards(0.6)
		check(scene.hp<before_hart,"standing in frost damages player")
		scene._update_hazards(3.5)
		check(scene.hazards.is_empty(),"frost expires")
		check(scene._deal_enemy_damage(hart,999999) and scene.arena_phase==0,"Hart does not inherit Bellkeeper seals")
		scene._kill(hart)
		check(scene.state.hart_wins==1 and scene.state.oath_cache.size()==10 and scene.gate_open,"Hart victory pays two mythics")
	scene.hero.position=scene.world.gate_pos
	scene._request_home(false)
	await process_frame
	await process_frame
	scene.state.loom_threads=6
	scene.hud.modal="oath"
	scene._oath_action("threadless",-1)
	await process_frame
	await process_frame
	check(scene.in_arena and scene.arena_kind=="threadless" and scene.state.loom_threads==0,"Vault portal consumes six threads")
	var threadless=scene.arena_boss
	check(threadless!=null and near(threadless.max_hp,145.0*(1.0+0.20*(scene.arena_level-1))*69.0),"Threadless 15x life")
	for phase in range(1,3):
		check(not scene._deal_enemy_damage(threadless,999999) and threadless.shielded and scene.arena_phase==phase,"Threadless tethers block phase skip")
		for e in scene.enemies.duplicate():
			if e.encounter=="seal": scene._kill(e)
	check(scene._deal_enemy_damage(threadless,999999),"Threadless final phase vulnerable")
	scene._kill(threadless)
	check(scene.state.sigil_pages==1 and scene.state.threadless_wins==1 and scene.state.oath_cache.size()==12 and scene.gate_open,"Vault awards Binding Page and two items")
	scene.hero.position=scene.world.gate_pos
	scene._request_home(false)
	await process_frame
	await process_frame
	scene.hud.modal="maps"
	scene._enter_map(2,0)
	await process_frame
	await process_frame
	scene._apply_player_damage(99999)
	check(scene.hp==0 and scene.hud.modal=="death","death recovery")
	scene._restart()
	await process_frame
	await process_frame
	check(scene.hp>0 and scene.in_hideout and scene.hud.modal=="" and scene.state.map_unlocked==3,"death returns to refuge and preserves map unlock")
	scene.state.inventory.clear()
	scene.hud.modal="oath"
	scene._oath_action("claim_all",-1)
	check(scene.state.oath_cache.is_empty() and scene.state.inventory.size()==12,"live claim all action collects cache across both pages")
	var craft_item:=ITEMS.roll(a,8,2,"rift_staff")
	craft_item.affixes.clear();craft_item=ITEMS.rebuild(craft_item)
	check(scene.state.pickup(craft_item),"kiln UI item fixture")
	var item_idx:int=scene.state.inventory.size()-1
	scene.state.kiln_marks[0]=[0,10,0]
	scene.hud.modal="kiln"
	scene.hud.selection=item_idx
	scene.hud.kiln_item_id=craft_item.id
	scene._craft_kiln(item_idx,-1,0,"wrong")
	check(scene.state.inventory[item_idx].affixes.is_empty() and scene.state.kiln_marks[0][1]==10,"stale kiln selection rejected")
	scene._craft_kiln(item_idx,-1,0,craft_item.id)
	check(scene.state.inventory[item_idx].affixes.size()==1 and scene.state.kiln_marks[0][1]==7,"live hideout recast executes transaction")

	if is_instance_valid(scene):
		scene.in_hideout=false
		scene.in_arena=false
		scene.state.expedition+=1
		scene._build_zone()
		var shrine:Vector3=scene.world.layout.procession_pos
		for e in scene.enemies.duplicate():
			if scene._distance(e.position,shrine)<7.0:
				scene.enemies.erase(e);e.queue_free()
		scene.hero.position=shrine
		scene._update_sable(1.2)
		check(scene.sable_active and scene.sable_stage==1 and scene.sable_remaining==1,"live automatic procession wake")
		for stage in 3:
			var trials:Array=scene.enemies.filter(func(e):return e.encounter=="sable_trial")
			if not trials.is_empty():
				scene._kill(trials[0])
			if stage<2: scene._update_sable(1.2)
		check(scene.sable_done and scene.state.sable_claimed==scene.state.expedition,"live three sequential champions auto-award seal")

	scene.queue_free()
	await process_frame
	print("GRAVENWAKE TESTS: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
