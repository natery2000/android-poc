extends RefCounted
const KILN=preload("res://scripts/models/kiln.gd")
const SABLE_COST:=4
var sable_marks:=0
var sable_claimed:=-1
var sable_wins:=0
var sable_attempts:=0
var sable_boss_wins:=0
var sable_boss_claim:=0
var kiln_marks:Array=KILN.marks()
var kiln_expedition:=-1
var kiln_claimed:=0
var kiln_clears:=0
const ITEMS = preload("res://scripts/models/items.gd")
const TALENTS = preload("res://scripts/models/talents.gd")
const STATS = preload("res://scripts/models/stats.gd")
const BOOK = preload("res://scripts/models/skillbook.gd")
const COMBAT = preload("res://scripts/models/combat.gd")
const MAPS=preload("res://scripts/models/maps.gd")
const CAPACITY := 36
const BASE_STATS = STATS.DEFAULTS
var level := 1
var xp := 0
var points := 1
var map_tier:=1
var map_unlocked:=1
var map_stock:Array=MAPS.stock()
var completed_tiers:Array=[]
var map_rewarded:=-1
var maps_migrated:=false
const HUNT_COST:=4
var hunt_marks:=0
var hunt_claimed:=-1
var hunt_kills:=0
var hart_attempts:=0
var hart_wins:=0
var hart_claim_attempt:=0
var dust := 0
var shards := 0
var sigils := 0
var run_seed := 743127
var expedition := 0
var route := 0
const OATH_COST:=18
const LOOM_COST:=6
const EXALT_COST:=2
var loom_threads:=0
var loom_claimed:=-1
var loom_wins:=0
var threadless_attempts:=0
var threadless_wins:=0
var threadless_claim_attempt:=0
var sigil_pages:=0
var exalted_skill:=""
var fault_claimed:=-1
var fault_wins:=0
const OATH_SEALS:=[1,3,6]
const CACHE_CAPACITY:=40
var oath_seals:=0
var oath_attempted:=-1
var oath_claimed:=-1
var oath_attempts:=0
var oath_wins:=0
var pinnacle_attempts:=0
var pinnacle_wins:=0
var pinnacle_claim_attempt:=0
var oath_cache:Array=[]
var refunded_tree:=false
var locked_items: Array = []
var auto_salvage: Array = []
var inventory: Array = []
var equipment: Dictionary = {}
var allocated: Array = []
var loadout:Array=BOOK.ACTIONS.duplicate()
var mastery:Dictionary={}
var links:Dictionary={}

func initialize(seed_value := 743127) -> void:
	sable_marks=0; sable_claimed=-1; sable_wins=0; sable_attempts=0; sable_boss_wins=0; sable_boss_claim=0
	kiln_marks=KILN.marks(); kiln_expedition=-1; kiln_claimed=0; kiln_clears=0
	level = 1
	xp = 0
	points = 1
	map_tier=1
	map_unlocked=1
	map_stock=MAPS.stock()
	completed_tiers=[]
	map_rewarded=-1
	maps_migrated=false
	hunt_marks=0
	hunt_claimed=-1
	hunt_kills=0
	hart_attempts=0
	hart_wins=0
	hart_claim_attempt=0
	dust = 0
	shards = 0
	sigils = 0
	run_seed = seed_value
	expedition = 0
	route = 0
	oath_seals=0
	loom_threads=0
	loom_claimed=-1
	loom_wins=0
	threadless_attempts=0
	threadless_wins=0
	threadless_claim_attempt=0
	sigil_pages=0
	exalted_skill=""
	fault_claimed=-1
	fault_wins=0
	oath_attempted=-1
	oath_claimed=-1
	oath_attempts=0
	oath_wins=0
	pinnacle_attempts=0
	pinnacle_wins=0
	pinnacle_claim_attempt=0
	oath_cache.clear()
	refunded_tree=false
	locked_items.clear()
	auto_salvage.clear()
	allocated.clear()
	loadout=BOOK.ACTIONS.duplicate()
	mastery.clear()
	links.clear()
	inventory.clear()
	equipment.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	equipment["weapon"] = ITEMS.roll(rng, 1, 0, "iron_edge")

func xp_needed() -> int:
	var n:=level-1
	return 84 + 52*n + 3*n*n

func award_xp(amount: int) -> int:
	xp += maxi(0, amount)
	var levels := 0
	while xp >= xp_needed() and level < 100:
		xp -= xp_needed()
		level += 1
		points += 1
		levels += 1
	return levels

func stats(candidate:Dictionary={}) -> Dictionary:
	var result := BASE_STATS.duplicate()
	for slot in ITEMS.SLOTS:
		if not candidate.is_empty() and candidate.slot==slot: STATS.add(result,candidate.stats)
		elif equipment.has(slot): STATS.add(result,equipment[slot].stats)
	for node in TALENTS.NODES:
		if node.id in allocated: STATS.add(result,node.stats)
	result.max_health += (level-1) * 5
	result.max_focus += (level-1) * 2
	result.power += (level-1) * 1.5
	return STATS.finalize(result)

# Auto-salvage applies ONLY to newly collected ground loot. Existing bag
# entries (including craft candidates and locked gear) are never swept.
func toggle_auto_salvage(rarity:int)->bool:
	if rarity<0 or rarity>=4: return false
	if rarity in auto_salvage: auto_salvage.erase(rarity)
	else: auto_salvage.append(rarity)
	return true

func collect(item:Dictionary)->String:
	if not ITEMS.valid(item): return ""
	for existing in inventory+equipment.values():
		if existing.id==item.id: return ""
	if int(item.rarity)<4 and int(item.rarity) in auto_salvage and not is_locked(item.id):
		_credit_salvage(int(item.rarity))
		return "salvaged"
	if inventory.size()>=CAPACITY: return ""
	inventory.append(item.duplicate(true))
	return "picked"

# Explicit pickups for fixtures and other non-ground inventory sources.
func pickup(item: Dictionary) -> bool:
	if inventory.size() >= CAPACITY or not ITEMS.valid(item):
		return false
	for existing in inventory+equipment.values():
		if existing.id==item.id: return false
	inventory.append(item.duplicate(true))
	return true

func compare_item(item:Dictionary)->Dictionary:
	if not ITEMS.valid(item): return {}
	var current:=stats()
	var projected:=stats(item)
	var changes:Array=[]
	for key in STATS.DEFAULTS:
		if absf(float(projected[key])-float(current[key]))>0.0001:
			changes.append({"key":key,"before":current[key],"after":projected[key],"delta":float(projected[key])-float(current[key])})
	var skills:Array=[]
	for id in loadout:
		var old_plan:=skill_profile(id,current)
		var new_plan:=skill_profile(id,projected)
		var old:=COMBAT.estimate_plan(old_plan)/float(old_plan.cooldown)
		var next:=COMBAT.estimate_plan(new_plan)/float(new_plan.cooldown)
		skills.append({"id":id,"before":old,"after":next,"delta":next-old})
	return {"equipped":equipment.get(item.slot,{}),"changes":changes,"skills":skills}

func equip(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var chosen: Dictionary = inventory[index]
	var slot: String = chosen.slot
	var previous: Variant = equipment.get(slot)
	equipment[slot] = chosen
	if previous is Dictionary:
		inventory[index] = previous
	else:
		inventory.remove_at(index)
	return true

func is_locked(item_id:String)->bool:
	return item_id in locked_items

func toggle_item_lock(index:int)->bool:
	if index<0 or index>=inventory.size(): return false
	var id:String=inventory[index].id
	if id in locked_items: locked_items.erase(id)
	else: locked_items.append(id)
	return true

func salvage_value(rarity:int)->Dictionary:
	return {"dust":1+rarity*2,"shards":1 if rarity>=1 else 0,"sigils":1 if rarity>=2 else 0}

func _credit_salvage(rarity:int)->void:
	var value:=salvage_value(rarity)
	dust+=value.dust
	shards+=value.shards
	sigils+=value.sigils

func salvage(index: int) -> bool:
	if index < 0 or index >= inventory.size() or is_locked(inventory[index].id):
		return false
	_credit_salvage(int(inventory[index].rarity))
	inventory.remove_at(index)
	return true

# Exact rarity only. Equipped and locked items never enter the batch.
func bulk_summary(rarity:int)->Dictionary:
	var result:Dictionary={"count":0,"dust":0,"shards":0,"sigils":0}
	if rarity<0 or rarity>=4: return result
	var value:=salvage_value(rarity)
	for item in inventory:
		if int(item.rarity)!=rarity or is_locked(item.id): continue
		result.count+=1
		for key in value: result[key]+=value[key]
	return result

func bulk_salvage(rarity:int)->Dictionary:
	var summary:=bulk_summary(rarity)
	for index in range(inventory.size()-1,-1,-1):
		if rarity<4 and int(inventory[index].rarity)==rarity and not is_locked(inventory[index].id): salvage(index)
	return summary

func can_begin_map(tier:int,chosen_route:int)->bool:
	return tier>=1 and tier<=MAPS.MAX_TIER and tier<=map_unlocked and chosen_route>=0 and chosen_route<=2 and (tier==1 or chart_count(tier)>0)

func chart_count(tier:int)->int:
	return int(map_stock[tier-1]) if tier>=1 and tier<=MAPS.MAX_TIER else 0

func grant_chart(tier:int,amount:=1)->bool:
	if tier<2 or tier>MAPS.MAX_TIER or amount<1: return false
	map_stock[tier-1]=mini(9999,chart_count(tier)+amount)
	return true

func begin_map(tier:int,chosen_route:int)->bool:
	if not can_begin_map(tier,chosen_route): return false
	if tier>1: map_stock[tier-1]-=1
	map_tier=tier
	route=chosen_route
	expedition+=1
	return true

# Completion guarantees sustain and the next chart, and happens once per run.
func complete_map()->bool:
	if expedition<=0 or map_rewarded==expedition: return false
	map_rewarded=expedition
	if map_tier not in completed_tiers: completed_tiers.append(map_tier)
	grant_chart(map_tier)
	var next:=mini(MAPS.MAX_TIER,map_tier+1)
	grant_chart(next)
	map_unlocked=maxi(map_unlocked,next)
	return true

# League rewards use the same guarded cache. The active encounter is not saved.
func can_hunt()->bool:
	return hunt_claimed!=expedition and expedition>0 and oath_cache.size()<=CACHE_CAPACITY-1

func claim_hunt()->bool:
	if not can_hunt(): return false
	hunt_claimed=expedition
	hunt_marks+=1
	hunt_kills+=1
	dust+=8
	shards+=2
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+expedition*97213
	oath_cache.append(ITEMS.roll(r,MAPS.item_level(map_tier,true),2,["huntspur","rimeband"][r.randi_range(0,1)]))
	return true

func can_begin_hart()->bool:
	return hunt_marks>=HUNT_COST and oath_cache.size()<=CACHE_CAPACITY-2

func begin_hart()->bool:
	if not can_begin_hart(): return false
	hunt_marks-=HUNT_COST
	hart_attempts+=1
	return true

func claim_hart()->bool:
	if hart_attempts<=0 or hart_claim_attempt==hart_attempts or oath_cache.size()>CACHE_CAPACITY-2: return false
	hart_claim_attempt=hart_attempts
	hart_wins+=1
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+hart_attempts*72319+expedition*18331
	var ilvl:=MAPS.item_level(MAPS.boss_level(map_unlocked,"hart"),false,true)
	oath_cache.append(ITEMS.roll(r,ilvl,3,"hartmantle"))
	var unique:=ITEMS.unique_drop(r,ilvl,"hart")
	oath_cache.append(unique if not unique.is_empty() else ITEMS.roll(r,ilvl,3,["huntspur","rimeband"][r.randi_range(0,1)]))
	dust+=24
	shards+=7
	sigils+=3
	return true

# Encounters are paid/marked at entry, rewards committed only on a bank or victory.
# The game owns live combat; this model owns persistent economic transactions.
func can_begin_oath()->bool:
	return expedition>0 and oath_attempted!=expedition and oath_cache.size()<=CACHE_CAPACITY-4

func begin_oath()->bool:
	if not can_begin_oath(): return false
	oath_attempted=expedition
	oath_attempts+=1
	return true

func bank_oath(stage:int)->bool:
	if stage<1 or stage>3 or oath_attempted!=expedition or oath_claimed==expedition or oath_cache.size()+stage>CACHE_CAPACITY: return false
	oath_claimed=expedition
	oath_wins+=1
	oath_seals+=int(OATH_SEALS[stage-1])
	dust+=stage*4
	shards+=stage
	sigils+=int(stage==3)
	var reward_rng:=RandomNumberGenerator.new()
	reward_rng.seed=run_seed+expedition*93683+oath_attempts*57111
	var ilvl:=MAPS.item_level(map_tier,stage==2,stage==3)
	for i in stage:
		var base:String=["bellchain","oathband"][reward_rng.randi_range(0,1)] if stage==3 and i==0 else ""
		oath_cache.append(ITEMS.roll(reward_rng,ilvl,2 if stage>=2 else 1,base))
	return true

func can_begin_pinnacle()->bool:
	return oath_seals>=OATH_COST and oath_cache.size()<=CACHE_CAPACITY-2

func begin_pinnacle()->bool:
	if not can_begin_pinnacle(): return false
	oath_seals-=OATH_COST
	pinnacle_attempts+=1
	return true

func claim_pinnacle()->bool:
	if pinnacle_attempts<=0 or pinnacle_claim_attempt>=pinnacle_attempts or oath_cache.size()>CACHE_CAPACITY-2: return false
	pinnacle_claim_attempt=pinnacle_attempts
	pinnacle_wins+=1
	var reward_rng:=RandomNumberGenerator.new()
	reward_rng.seed=run_seed+expedition*39119+pinnacle_attempts*73141
	var ilvl:=MAPS.item_level(MAPS.boss_level(map_unlocked,"bellkeeper"),false,true)
	oath_cache.append(ITEMS.roll(reward_rng,ilvl,3,"bellcrown"))
	var unique:=ITEMS.unique_drop(reward_rng,ilvl,"bellkeeper")
	oath_cache.append(unique if not unique.is_empty() else ITEMS.roll(reward_rng,ilvl,3,["bellchain","oathband"][reward_rng.randi_range(0,1)]))
	dust+=20
	shards+=6
	sigils+=3
	return true

# League economy: map progression and pinnacle currency are independent.
func claim_loom(overcharged:bool)->bool:
	if expedition<=0 or loom_claimed==expedition or oath_cache.size()>=CACHE_CAPACITY: return false
	loom_claimed=expedition
	loom_wins+=1
	loom_threads+=2 if overcharged else 1
	dust+=12 if overcharged else 6
	shards+=2
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+expedition*173881
	oath_cache.append(ITEMS.roll(r,MAPS.item_level(map_tier,true),3 if overcharged else 2))
	return true

func claim_fault()->bool:
	if expedition<=0 or fault_claimed==expedition or oath_cache.size()>=CACHE_CAPACITY: return false
	fault_claimed=expedition
	fault_wins+=1
	shards+=3; sigils+=1
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+expedition*216217
	var ilvl:=MAPS.item_level(map_tier,false,true)
	var unique:=ITEMS.unique_drop(r,ilvl,"global")
	oath_cache.append(unique if not unique.is_empty() else ITEMS.roll(r,ilvl,3))
	return true

func claim_sable()->bool:
	if expedition<=0 or sable_claimed==expedition: return false
	sable_claimed=expedition; sable_marks+=1; sable_wins+=1
	shards+=2
	return true

func can_begin_sable()->bool:
	return sable_marks>=SABLE_COST and map_unlocked>=8 and oath_cache.size()<=CACHE_CAPACITY-2

func begin_sable()->bool:
	if not can_begin_sable(): return false
	sable_marks-=SABLE_COST; sable_attempts+=1
	return true

func claim_sable_boss()->bool:
	if sable_attempts<=0 or sable_boss_claim>=sable_attempts or oath_cache.size()>CACHE_CAPACITY-2: return false
	sable_boss_claim=sable_attempts; sable_boss_wins+=1
	dust+=40; shards+=10; sigils+=4
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+sable_attempts*613741
	var ilvl:=MAPS.item_level(MAPS.boss_level(map_unlocked,"sable"),false,true)
	var unique:=ITEMS.unique_drop(r,ilvl,"sable")
	oath_cache.append(ITEMS.roll(r,ilvl,3))
	oath_cache.append(unique if not unique.is_empty() else ITEMS.roll(r,ilvl,3))
	return true

func can_begin_threadless()->bool:
	return loom_threads>=LOOM_COST and oath_cache.size()<=CACHE_CAPACITY-2

func begin_threadless()->bool:
	if not can_begin_threadless(): return false
	loom_threads-=LOOM_COST; threadless_attempts+=1
	return true

func claim_threadless()->bool:
	if threadless_attempts<=0 or threadless_claim_attempt==threadless_attempts or oath_cache.size()>CACHE_CAPACITY-2: return false
	threadless_claim_attempt=threadless_attempts
	threadless_wins+=1; sigil_pages+=1
	dust+=30; shards+=8; sigils+=4
	var r:=RandomNumberGenerator.new()
	r.seed=run_seed+threadless_attempts*227093
	var ilvl:=MAPS.item_level(MAPS.boss_level(map_unlocked,"threadless"),false,true)
	var unique:=ITEMS.unique_drop(r,ilvl,"threadless")
	oath_cache.append(ITEMS.roll(r,ilvl,3,"scribe_folio"))
	oath_cache.append(unique if not unique.is_empty() else ITEMS.roll(r,ilvl,3,"storm_wand"))
	return true

func socket_count(id:String)->int:
	return BOOK.socket_count(skill_rank(id),level)+int(exalted_skill==id)

func can_exalt(id:String)->bool:
	return exalted_skill=="" and sigil_pages>=EXALT_COST and 16 in completed_tiers and skill_rank(id)>=8 and BOOK.learned(id,level)

func exalt(id:String)->bool:
	if not can_exalt(id): return false
	sigil_pages-=EXALT_COST
	exalted_skill=id
	return true

func claim_cache(index:int)->bool:
	if index<0 or index>=oath_cache.size() or not pickup(oath_cache[index]): return false
	oath_cache.remove_at(index)
	return true

# Move only rewards that can actually be picked up. Keep the rest in
# their original order, and never route cached league items through salvage.
func claim_all_cache()->int:
	var claimed:=0
	var index:=0
	while index<oath_cache.size() and inventory.size()<CAPACITY:
		if claim_cache(index): claimed+=1
		else: index+=1
	return claimed

# Persistent transaction per family per expedition, independent of loot cache.
func claim_kiln(family:int)->bool:
	if expedition<=0 or family<0 or family>=3: return false
	if kiln_expedition!=expedition:
		kiln_expedition=expedition
		kiln_claimed=0
	var bit:=1<<family
	if kiln_claimed & bit: return false
	kiln_claimed|=bit
	var heat:=KILN.heat(map_tier)
	kiln_marks[family][heat]=mini(1000000,int(kiln_marks[family][heat])+KILN.yield_for(map_tier,route))
	if kiln_claimed==7: kiln_clears+=1
	return true

func can_kiln(index:int,line:int,family:int)->bool:
	if index<0 or index>=inventory.size(): return false
	var item:Dictionary=inventory[index]
	return not ITEMS.kiln_pool(item,line,family).is_empty() and KILN.available(kiln_marks,family,int(item.level))>=KILN.cost(int(item.level))

func craft_kiln(index:int,line:int,family:int,rng:RandomNumberGenerator)->bool:
	if not can_kiln(index,line,family): return false
	var item:Dictionary=ITEMS.kiln_craft(inventory[index],line,family,rng)
	if item.is_empty() or not ITEMS.valid(item): return false
	if not KILN.spend(kiln_marks,family,int(item.level)): return false
	inventory[index]=item
	return true

func can_anneal(index:int,line:int)->bool:
	if index<0 or index>=inventory.size(): return false
	var cost:=ITEMS.anneal_cost(inventory[index],line)
	return not cost.is_empty() and sigils>=int(cost.sigils) and shards>=int(cost.shards)

func craft_anneal(index:int,line:int,rng:RandomNumberGenerator)->bool:
	if not can_anneal(index,line): return false
	var cost:=ITEMS.anneal_cost(inventory[index],line)
	var item:=ITEMS.anneal(inventory[index],line,rng)
	if item.is_empty() or not ITEMS.valid(item): return false
	sigils-=int(cost.sigils)
	shards-=int(cost.shards)
	inventory[index]=item
	return true

func currency(name:String)->int:
	match name:
		"dust": return dust
		"shards": return shards
		"sigils": return sigils
	return 0

func can_craft(index:int,action:String)->bool:
	if index<0 or index>=inventory.size() or not ITEMS.CRAFTS.has(action): return false
	var recipe:Dictionary=ITEMS.CRAFTS[action]
	return currency(recipe.currency)>=int(recipe.cost) and ITEMS.craft_possible(inventory[index],action)

func craft(index:int,action:String,rng:RandomNumberGenerator)->bool:
	if not can_craft(index,action): return false
	var item:=ITEMS.craft(inventory[index],action,rng)
	if item.is_empty() or not ITEMS.valid(item): return false
	var recipe:Dictionary=ITEMS.CRAFTS[action]
	match recipe.currency:
		"dust": dust-=int(recipe.cost)
		"shards": shards-=int(recipe.cost)
		"sigils": sigils-=int(recipe.cost)
	inventory[index]=item
	return true

func temper(index:int,rng:RandomNumberGenerator)->bool:
	return craft(index,"temper",rng)

func unequip(slot:String)->bool:
	if slot=="weapon" or not equipment.has(slot) or inventory.size()>=CAPACITY: return false
	inventory.append(equipment[slot])
	equipment.erase(slot)
	return true

func allocate(id: String) -> bool:
	if not TALENTS.can_allocate(id, allocated, points):
		return false
	allocated.append(id)
	points -= 1
	return true

func action_skill(action:String)->String:
	var index:=BOOK.ACTIONS.find(action)
	return str(loadout[index]) if index>=0 else action

func bind_skill(index:int,id:String)->bool:
	if index<0 or index>=loadout.size() or not BOOK.learned(id,level): return false
	var other:=loadout.find(id)
	if other==index: return false
	if other>=0: loadout[other]=loadout[index]
	loadout[index]=id
	return true

func skill_rank(id:String)->int:
	return clampi(int(mastery.get(id,{}).get("rank",1)),1,10)

func skill_xp(id:String)->int:
	return int(mastery.get(id,{}).get("xp",0))

func skill_links(id:String)->Array:
	return links.get(id,[])

func award_mastery(killing_skill:String)->Array[String]:
	var ranked:Array[String]=[]
	for id in loadout:
		var rank:=skill_rank(id)
		var experience:=skill_xp(id)+2+(3 if killing_skill==id else 0)
		while rank<10 and experience>=BOOK.rank_needed(rank):
			experience-=BOOK.rank_needed(rank)
			rank+=1
			if id not in ranked: ranked.append(id)
		mastery[id]={"rank":rank,"xp":mini(experience,BOOK.rank_needed(rank)-1)}
	return ranked

func toggle_support(skill:String,support:String)->bool:
	if not BOOK.eligible(skill,support,level): return false
	var current:Array=skill_links(skill).duplicate()
	if support in current:
		current.erase(support)
	elif current.size()<socket_count(skill):
		current.append(support)
	else: return false
	links[skill]=current
	return true

func skill_profile(id:String,current_stats:Dictionary={})->Dictionary:
	var snapshot:=stats() if current_stats.is_empty() else current_stats
	return COMBAT.profile(id,snapshot,BOOK.descriptors(skill_links(id)),skill_rank(id))

func refund_talent(id:String)->bool:
	if dust<1 or not TALENTS.can_refund(id,allocated): return false
	allocated.erase(id)
	points+=1
	dust-=1
	return true

func to_dict() -> Dictionary:
	return {"version":10,"sable_marks":sable_marks,"sable_claimed":sable_claimed,"sable_wins":sable_wins,"sable_attempts":sable_attempts,"sable_boss_wins":sable_boss_wins,"sable_boss_claim":sable_boss_claim,"kiln_marks":kiln_marks,"kiln_expedition":kiln_expedition,"kiln_claimed":kiln_claimed,"kiln_clears":kiln_clears,"loom_threads":loom_threads,"loom_claimed":loom_claimed,"loom_wins":loom_wins,"threadless_attempts":threadless_attempts,"threadless_wins":threadless_wins,"threadless_claim_attempt":threadless_claim_attempt,"sigil_pages":sigil_pages,"exalted_skill":exalted_skill,"fault_claimed":fault_claimed,"fault_wins":fault_wins,"map_tier":map_tier,"map_unlocked":map_unlocked,"map_stock":map_stock,"completed_tiers":completed_tiers,"map_rewarded":map_rewarded,"hunt_marks":hunt_marks,"hunt_claimed":hunt_claimed,"hunt_kills":hunt_kills,"hart_attempts":hart_attempts,"hart_wins":hart_wins,"hart_claim_attempt":hart_claim_attempt,"oath_seals":oath_seals,"oath_attempted":oath_attempted,"oath_claimed":oath_claimed,"oath_attempts":oath_attempts,"oath_wins":oath_wins,"pinnacle_attempts":pinnacle_attempts,"pinnacle_wins":pinnacle_wins,"pinnacle_claim_attempt":pinnacle_claim_attempt,"oath_cache":oath_cache,"auto_salvage":auto_salvage,"route":route,"expedition":expedition,"locked_items":locked_items,"level":level,"xp":xp,"points":points,"dust":dust,"shards":shards,"sigils":sigils,"seed":run_seed,"inventory":inventory,"equipment":equipment,"allocated":allocated,"loadout":loadout,"mastery":mastery,"links":links}

func restore(data: Dictionary) -> bool:
	var version:=int(data.get("version",0))
	if version not in [1,2,3,4,5,6,7,8,9,10]:
		return false
	if not (data.get("inventory") is Array and data.get("equipment") is Dictionary and data.get("allocated") is Array):
		return false
	var bag: Array = data.inventory
	var equipped: Dictionary = data.equipment
	if bag.size() > CAPACITY or not equipped.has("weapon"):
		return false
	var next_bag:Array=[]
	var next_equipped:Dictionary={}
	var ids:Dictionary={}
	for item in bag:
		var migrated:Dictionary=ITEMS.migrate(item) if version==1 else (item.duplicate(true) if ITEMS.valid(item) else {})
		if migrated.is_empty() or ids.has(migrated.id): return false
		ids[migrated.id]=true
		next_bag.append(migrated)
	for slot in equipped:
		var migrated:Dictionary=ITEMS.migrate(equipped[slot]) if version==1 else (equipped[slot].duplicate(true) if ITEMS.valid(equipped[slot]) else {})
		if migrated.is_empty() or slot!=migrated.slot or ids.has(migrated.id): return false
		ids[migrated.id]=true
		next_equipped[slot]=migrated
	level = clampi(int(data.get("level", 1)), 1, 100)
	xp = clampi(int(data.get("xp", 0)), 0, xp_needed()-1)
	map_tier=clampi(int(data.get("map_tier",data.get("depth",1))),1,MAPS.MAX_TIER)
	map_unlocked=clampi(int(data.get("map_unlocked",map_tier)),map_tier,MAPS.MAX_TIER)
	map_stock=MAPS.stock()
	completed_tiers=[]
	maps_migrated=version<7
	if version<7:
		for tier in range(1,map_unlocked): completed_tiers.append(tier)
		for tier in range(2,map_unlocked+1): grant_chart(tier,2)
	else:
		var stock:Variant=data.get("map_stock")
		if stock is Array and stock.size()==MAPS.MAX_TIER:
			for i in range(1,MAPS.MAX_TIER): map_stock[i]=clampi(int(stock[i]),0,9999)
		var completed:Variant=data.get("completed_tiers")
		if completed is Array:
			for tier in completed:
				if (tier is int or tier is float) and int(tier)>=1 and int(tier)<=map_unlocked and int(tier) not in completed_tiers: completed_tiers.append(int(tier))
	dust = clampi(int(data.get("dust", 0)), 0, 1000000)
	shards=clampi(int(data.get("shards",0)),0,1000000)
	sigils=clampi(int(data.get("sigils",0)),0,1000000)
	run_seed = int(data.get("seed", 743127))
	inventory = next_bag
	equipment = next_equipped
	expedition=clampi(int(data.get("expedition",0)),0,1000000000) if version>=4 else 0
	route=clampi(int(data.get("route",0)),0,2) if version>=4 else 0
	kiln_marks=KILN.marks()
	sable_marks=clampi(int(data.get("sable_marks",0)),0,1000000)
	sable_claimed=clampi(int(data.get("sable_claimed",-1)),-1,expedition)
	sable_wins=clampi(int(data.get("sable_wins",0)),0,1000000000)
	sable_attempts=clampi(int(data.get("sable_attempts",0)),0,1000000000)
	sable_boss_wins=clampi(int(data.get("sable_boss_wins",0)),0,sable_attempts)
	sable_boss_claim=clampi(int(data.get("sable_boss_claim",0)),0,sable_attempts)
	var saved_marks:Variant=data.get("kiln_marks") if version>=9 else null
	if saved_marks is Array and saved_marks.size()==3:
		for k in 3:
			if saved_marks[k] is Array and saved_marks[k].size()==3:
				for grade in 3:
					var value:Variant=saved_marks[k][grade]
					if (value is int or value is float) and is_finite(float(value)): kiln_marks[k][grade]=clampi(int(value),0,1000000)
	kiln_expedition=clampi(int(data.get("kiln_expedition",-1)),-1,expedition) if version>=9 else -1
	kiln_claimed=clampi(int(data.get("kiln_claimed",0)),0,7) if version>=9 and kiln_expedition==expedition else 0
	kiln_clears=clampi(int(data.get("kiln_clears",0)),0,expedition) if version>=9 else 0
	map_rewarded=clampi(int(data.get("map_rewarded",-1)),-1,expedition) if version>=7 else expedition
	hunt_marks=clampi(int(data.get("hunt_marks",0)),0,1000000) if version>=7 else 0
	hunt_claimed=clampi(int(data.get("hunt_claimed",-1)),-1,expedition) if version>=7 else -1
	hunt_kills=clampi(int(data.get("hunt_kills",0)),0,1000000000) if version>=7 else 0
	hart_attempts=clampi(int(data.get("hart_attempts",0)),0,1000000000) if version>=7 else 0
	hart_wins=clampi(int(data.get("hart_wins",0)),0,hart_attempts) if version>=7 else 0
	hart_claim_attempt=clampi(int(data.get("hart_claim_attempt",0)),0,hart_attempts) if version>=7 else 0
	locked_items.clear()
	if version>=4 and data.get("locked_items") is Array:
		for id in data.locked_items:
			if id is String and ids.has(id) and id not in locked_items: locked_items.append(id)
	auto_salvage.clear()
	if version>=5 and data.get("auto_salvage") is Array:
		for rarity in data.auto_salvage:
			if (rarity is int or rarity is float) and float(rarity)==floorf(float(rarity)) and int(rarity)>=0 and int(rarity)<4 and int(rarity) not in auto_salvage: auto_salvage.append(int(rarity))
	refunded_tree=false
	if version<6:
		var unique:Array=[]
		for id in data.allocated:
			if id is String and not TALENTS.find(id).is_empty() and id not in unique: unique.append(id)
		refunded_tree=not unique.is_empty()
		allocated=[]
		points=clampi(int(data.get("points",0))+unique.size(),0,level)
	else:
		allocated=TALENTS.validate(data.allocated)
		points=clampi(int(data.get("points",0)),0,maxi(0,level-allocated.size()))
	oath_seals=clampi(int(data.get("oath_seals",0)),0,1000000) if version>=6 else 0
	# Old seals purchased an attempt at 6 seals; credit triple value once.
	if version<8: oath_seals=mini(1000000,oath_seals*3)
	loom_threads=clampi(int(data.get("loom_threads",0)),0,1000000) if version>=8 else 0
	loom_claimed=clampi(int(data.get("loom_claimed",-1)),-1,expedition) if version>=8 else -1
	loom_wins=clampi(int(data.get("loom_wins",0)),0,1000000000) if version>=8 else 0
	threadless_attempts=clampi(int(data.get("threadless_attempts",0)),0,1000000000) if version>=8 else 0
	threadless_wins=clampi(int(data.get("threadless_wins",0)),0,threadless_attempts) if version>=8 else 0
	threadless_claim_attempt=clampi(int(data.get("threadless_claim_attempt",0)),0,threadless_attempts) if version>=8 else 0
	sigil_pages=clampi(int(data.get("sigil_pages",0)),0,threadless_wins) if version>=8 else 0
	exalted_skill=str(data.get("exalted_skill","")) if version>=8 and threadless_wins>=EXALT_COST and 16 in completed_tiers and BOOK.learned(str(data.get("exalted_skill","")),level) else ""
	fault_claimed=clampi(int(data.get("fault_claimed",-1)),-1,expedition) if version>=8 else -1
	fault_wins=clampi(int(data.get("fault_wins",0)),0,1000000000) if version>=8 else 0
	oath_attempted=clampi(int(data.get("oath_attempted",-1)),-1,expedition) if version>=6 else -1
	oath_claimed=clampi(int(data.get("oath_claimed",-1)),-1,oath_attempted) if version>=6 else -1
	oath_attempts=clampi(int(data.get("oath_attempts",0)),0,1000000000) if version>=6 else 0
	oath_wins=clampi(int(data.get("oath_wins",0)),0,oath_attempts) if version>=6 else 0
	pinnacle_attempts=clampi(int(data.get("pinnacle_attempts",0)),0,1000000000) if version>=6 else 0
	pinnacle_wins=clampi(int(data.get("pinnacle_wins",0)),0,pinnacle_attempts) if version>=6 else 0
	pinnacle_claim_attempt=clampi(int(data.get("pinnacle_claim_attempt",0)),0,pinnacle_attempts) if version>=6 else 0
	oath_cache.clear()
	if version>=6 and data.get("oath_cache") is Array:
		for item in data.oath_cache:
			if oath_cache.size()>=CACHE_CAPACITY: break
			if ITEMS.valid(item) and not ids.has(item.id):
				oath_cache.append(item.duplicate(true))
				ids[item.id]=true
	loadout=BOOK.ACTIONS.duplicate()
	mastery.clear()
	links.clear()
	if version>=3:
		var saved:Variant=data.get("loadout")
		if saved is Array and saved.size()==4:
			var unique:Array=[]
			for id in saved:
				if id is String and BOOK.learned(id,level) and id not in unique: unique.append(id)
			if unique.size()==4: loadout=unique
		var progress:Variant=data.get("mastery",{})
		var saved_links:Variant=data.get("links",{})
		for def in BOOK.ACTIVE:
			var id:String=def.id
			if not BOOK.learned(id,level): continue
			var row:Variant=progress.get(id,{}) if progress is Dictionary else {}
			if row is Dictionary:
				var rank:=clampi(int(row.get("rank",1)),1,10)
				mastery[id]={"rank":rank,"xp":clampi(int(row.get("xp",0)),0,BOOK.rank_needed(rank)-1)}
			if saved_links is Dictionary: links[id]=BOOK.clean_links(id,saved_links.get(id),level,skill_rank(id),exalted_skill==id)
	return true

func save_to(path: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(),"",true,true))
	file.close()
	return DirAccess.rename_absolute(temp, path) == OK

func load_from(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data is Dictionary and restore(data)
