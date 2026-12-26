extends RefCounted
const TYPES := ["physical","fire","frost","storm","void"]
# Skill packets define source scaling, damage mix and tags rather than UI logic.
const SKILLS := {
	"arc":{"name":"Reaver Arc","cost":0.0,"cooldown":0.53,"multiplier":1.18,"range":3.45,"tags":["attack","melee","area"],"mix":{"physical":1.0},"power":1.0,"spell":0.0,"ailment":0.22},
	"lance":{"name":"Ember Lance","cost":9.0,"cooldown":0.87,"multiplier":1.65,"range":21.0,"tags":["spell","projectile"],"mix":{"fire":1.0},"power":0.75,"spell":1.6,"ailment":0.55},
	"dash":{"name":"Veil Step","cost":7.0,"cooldown":2.15,"multiplier":0.70,"range":4.3,"tags":["attack","movement","area"],"mix":{"physical":0.4,"void":0.6},"power":1.0,"spell":0.0,"ailment":0.12},
	"rime":{"name":"Rime Wake","cost":12.0,"cooldown":1.55,"multiplier":1.15,"range":4.7,"tags":["spell","area"],"mix":{"frost":1.0},"power":0.6,"spell":1.9,"ailment":1.0},
	"storm":{"name":"Static Brand","cost":15.0,"cooldown":1.8,"multiplier":1.15,"range":9.0,"tags":["spell","chain"],"mix":{"storm":1.0},"power":0.65,"spell":1.8,"ailment":0.70},
	"tonic":{"name":"Restorative","cost":0.0,"cooldown":3.0,"multiplier":0.0,"range":0.0,"tags":["utility"],"mix":{},"power":0.0,"spell":0.0,"ailment":0.0},
}
static func cooldown(id:String,stats:Dictionary)->float:
	var skill:Dictionary=SKILLS[id]
	var speed:=0.0
	if "movement" not in skill.tags:
		if "attack" in skill.tags: speed=float(stats.get("attack_speed",0.0))
		elif "spell" in skill.tags: speed=float(stats.get("cast_speed",0.0))
	return maxf(0.10,float(skill.cooldown)/maxf(0.25,1.0+speed))

static func hit_chance(accuracy:float,evasion:float)->float:
	if evasion<=0: return 1.0
	return clampf(maxf(0,accuracy)/(maxf(0,accuracy)+maxf(0,evasion)),0.05,0.99)

static func mitigate(amount:float,armor:float)->float:
	var reduction:=clampf(maxf(0,armor)/(maxf(0,armor)+30.0+maxf(0,amount)*0.6),0.0,0.80)
	return maxf(0,amount)*(1.0-reduction)

# Component damage is snapshotted at cast. Speed, increases and "more" never
# modify unrelated tags. Support descriptors are an extension seam for phase 3.
static func packet(id:String,stats:Dictionary,modifiers:Array=[])->Dictionary:
	var skill:Dictionary=SKILLS[id]
	var base:float=float(stats.get("power",0))*float(skill.power)+float(stats.get("spell_power",0))*float(skill.spell)
	var result:Dictionary={}
	var global_inc:float=float(stats.get("damage_inc",0))
	if "attack" in skill.tags: global_inc+=float(stats.get("attack_inc",0))
	if "spell" in skill.tags: global_inc+=float(stats.get("spell_inc",0))
	var more:=1.0
	for modifier in modifiers:
		var matches:=true
		for tag in modifier.get("requires",[]):
			if tag not in skill.tags: matches=false
		if not matches: continue
		global_inc+=float(modifier.get("increased",0.0))
		more*=maxf(0,1.0+float(modifier.get("more",0.0)))
	for type in TYPES:
		var raw:float=base*float(skill.mix.get(type,0.0))
		if not skill.mix.is_empty(): raw+=float(stats.get(type+"_flat",0.0))
		if raw>0:
			result[type]=raw*float(skill.multiplier)*maxf(0,1.0+global_inc+float(stats.get(type+"_inc",0.0)))*more
	return result

static func sum_damage(components:Dictionary)->float:
	var amount:=0.0
	for type in TYPES: amount+=float(components.get(type,0.0))
	return amount

# A pure, replayable hit resolver. One accuracy, crit and block roll per hit,
# then per-component mitigation. No nodes, clocks or UI.
static func resolve(components:Dictionary,source:Dictionary,target:Dictionary,tags:Array,rng:RandomNumberGenerator,crit_allowed:=true)->Dictionary:
	var result:Dictionary={"amount":0.0,"critical":false,"missed":false,"blocked":false,"components":{}}
	if "attack" in tags and rng.randf()>=hit_chance(float(source.get("accuracy",100)),float(target.get("evasion",0))):
		result.missed=true
		return result
	var critical:=crit_allowed and rng.randf()<clampf(float(source.get("crit_chance",0)),0,0.95)
	var blocked:=rng.randf()<clampf(float(target.get("block",0)),0,0.65)
	var crit_factor:float=maxf(1,float(source.get("crit_multiplier",1.65))) if critical else 1.0
	var variance:=rng.randf_range(0.95,1.05)
	for type in TYPES:
		var value:float=maxf(0,float(components.get(type,0)))*crit_factor*variance
		if value<=0: continue
		if type=="physical":
			value=mitigate(value,float(target.get("armor",0)))
		else:
			var resist:=clampf(float(target.get(type+"_res",0))-maxf(0,float(source.get("penetration",0))),-0.50,0.75)
			value*=1.0-resist
		value*=1.0+clampf(float(target.get("damage_taken_inc",0)),0,1)
		if blocked: value*=0.40
		result.components[type]=value
	result.critical=critical
	result.blocked=blocked
	result.amount=sum_damage(result.components)
	return result

static func outgoing(id:String,stats:Dictionary,rng:RandomNumberGenerator,target:Dictionary={},modifiers:Array=[])->Dictionary:
	return resolve(packet(id,stats,modifiers),stats,target,SKILLS[id].tags,rng)

static func estimate(id:String,stats:Dictionary,target:Dictionary={})->float:
	# Mean hit before variance; accuracy and crit expectation, no random draws.
	var p:=packet(id,stats)
	var value:=0.0
	for type in p:
		value+=mitigate(p[type],float(target.get("armor",0))) if type=="physical" else float(p[type])*(1-clampf(float(target.get(type+"_res",0))-float(stats.get("penetration",0)),-0.5,0.75))
	var crit:=clampf(float(stats.get("crit_chance",0)),0,0.95)
	value*=1.0+crit*(float(stats.get("crit_multiplier",1.65))-1.0)
	if "attack" in SKILLS[id].tags: value*=hit_chance(float(stats.get("accuracy",100)),float(target.get("evasion",0)))
	value*=1.0-0.60*clampf(float(target.get("block",0)),0,0.65)
	return value
