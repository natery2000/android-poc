extends RefCounted
const COMBAT=preload("res://scripts/models/combat.gd")
const ACTIONS:=["arc","lance","rime","storm"]
const ACTIVE:=[
	{"id":"arc","level":1,"short":"ARC","desc":"Cleave nearby enemies."},
	{"id":"lance","level":1,"short":"LANCE","desc":"Spear of fire, projectile."},
	{"id":"rime","level":1,"short":"RIME","desc":"Frost pulse, chills enemies."},
	{"id":"storm","level":1,"short":"STORM","desc":"Short-range arcs; weaker each hop."},
	{"id":"barbs","level":2,"short":"BRIAR","desc":"Physical and frost projectile."},
	{"id":"gloam","level":3,"short":"GLOAM","desc":"Void spell projectile."},
	{"id":"maul","level":4,"short":"HAMMER","desc":"Wide crushing attack."},
	{"id":"cinder","level":5,"short":"PYRE","desc":"Fire pulse around the caster."},
	{"id":"fault","level":3,"short":"FAULT","desc":"Piercing ground fissure; up to 8 foes."},
	{"id":"censer","level":4,"short":"VIGIL","desc":"Targeted field; 3 pulses over 1.3s."},
	{"id":"kilnspite","level":4,"short":"KILN","desc":"3 burning iron splinters; pierce one foe."},
	{"id":"stormglass","level":2,"short":"GLASS","desc":"Ricocheting motes; one hit per foe per cast."},
	{"id":"blackhail","level":5,"short":"HAIL","desc":"Targeted frost/void hail field; repeated pulses."},
	{"id":"sunshard","level":6,"short":"SUN","desc":"Fire/storm bolt jumps to nearby foes."},
]
const SUPPORTS:=[
	{"id":"weight","name":"Weight","level":1,"desc":"+25% more, +20% cost","more":0.25,"cost":1.2},
	{"id":"celerity","name":"Celerity","level":1,"desc":"22% shorter CD, -12% dmg","more":-0.12,"cooldown":0.78},
	{"id":"economy","name":"Frugality","level":1,"desc":"-30% cost, -8% dmg","more":-0.08,"cost":0.70},
	{"id":"breadth","name":"Breadth","level":1,"desc":"+35% area, -10% dmg","requires":["area"],"area":0.35,"more":-0.10},
	{"id":"fan","name":"Fan","level":1,"desc":"+2 shots, -25% dmg","requires":["projectile"],"projectiles":2,"more":-0.25,"cost":1.15},
	{"id":"needle","name":"Needle","level":2,"desc":"+2 pierces, -8% dmg","requires":["projectile"],"pierce":2,"more":-0.08},
	{"id":"relay","name":"Relay","level":3,"desc":"+2 chains, -12% dmg","any":["projectile","chain"],"chain":2,"more":-0.12},
	{"id":"embers","name":"Embers","level":2,"desc":"60% physical to fire","damage_type":"physical","convert":{"from":"physical","to":"fire","fraction":0.6}},
	{"id":"eclipse","name":"Eclipse","level":4,"desc":"55% fire to void","damage_type":"fire","convert":{"from":"fire","to":"void","fraction":0.55}},
	{"id":"affliction","name":"Affliction","level":2,"desc":"+30% ailment chance","ailment":0.3},
	{"id":"severity","name":"Severity","level":4,"desc":"+8% crit chance","crit":0.08,"cost":1.10},
	{"id":"focus","name":"Concentration","level":3,"desc":"40% more, -35% area","requires":["area"],"area":-0.35,"more":0.4,"cost":1.15},
	{"id":"conduction","name":"Conduction","level":3,"desc":"22% vs 35% falloff; -10% hit","requires":["chain"],"hop_factor":0.13,"more":-0.10,"cost":1.1},
	{"id":"grounding","name":"Grounding","level":4,"desc":"+40% first hit, -1 chain","requires":["chain"],"first_factor":1.4,"chain":-1,"cost":1.1},
	{"id":"fracture","name":"Fracture","level":3,"desc":"+55% fissure width, -10% hit","requires":["wave"],"width":1.55,"more":-0.10},
	{"id":"lingering","name":"Afterglow","level":4,"desc":"+1 pulse, -8% hit, +15% cost","requires":["field"],"pulses":1,"more":-0.08,"cost":1.15},
	{"id":"momentum","name":"Momentum","level":2,"desc":"+45% projectile speed; -8% hit","requires":["projectile"],"projectile_speed":0.45,"more":-0.08},
	{"id":"enduring","name":"Enduring","level":3,"desc":"+45% duration; +15% cost","requires":["duration"],"duration":0.45,"cost":1.15},
]
static func active_def(id:String)->Dictionary:
	for def in ACTIVE:
		if def.id==id: return def
	return {}

static func support_def(id:String)->Dictionary:
	for def in SUPPORTS:
		if def.id==id: return def
	return {}

static func learned(id:String,level:int)->bool:
	var def:=active_def(id)
	return not def.is_empty() and level>=int(def.level)

static func rank_needed(rank:int)->int:
	return 28+rank*16

static func socket_count(rank:int,level:int)->int:
	return 1+int(rank>=3 or level>=6)+int(rank>=6 or level>=12)

static func eligible(skill:String,support:String,level:int)->bool:
	var def:=support_def(support)
	return learned(skill,level) and not def.is_empty() and level>=int(def.level) and COMBAT.matches(COMBAT.SKILLS[skill],def)

static func descriptors(links:Array)->Array:
	var result:=[]
	for id in links:
		var def:=support_def(str(id))
		if not def.is_empty(): result.append(def)
	return result

static func clean_links(skill:String,links:Variant,level:int,rank:int,exalted:=false)->Array:
	var result:=[]
	if not links is Array: return result
	var cap:=socket_count(rank,level)+int(exalted)
	for id in links:
		if result.size()>=cap: break
		if id is String and id not in result and eligible(skill,id,level): result.append(id)
	return result
