extends RefCounted
const TYPES := ["physical","fire","frost","storm","void"]
# Skill packets define source scaling, damage mix and tags rather than UI logic.
const SKILLS := {
	"arc":{"name":"Reaver Arc","cost":0.0,"cooldown":0.53,"multiplier":1.18,"range":3.45,"tags":["attack","melee","area"],"mix":{"physical":1.0},"power":1.0,"spell":0.0,"ailment":0.22},
	"lance":{"name":"Ember Lance","cost":9.0,"cooldown":0.87,"multiplier":1.48,"range":21.0,"tags":["spell","projectile"],"mix":{"fire":1.0},"power":0.75,"spell":1.6,"ailment":0.55},
	"dash":{"name":"Veil Step","cost":7.0,"cooldown":2.15,"multiplier":0.70,"range":4.3,"tags":["attack","movement","area"],"mix":{"physical":0.4,"void":0.6},"power":1.0,"spell":0.0,"ailment":0.12},
	"rime":{"name":"Rime Wake","cost":12.0,"cooldown":1.55,"multiplier":1.15,"range":4.7,"tags":["spell","area"],"mix":{"frost":1.0},"power":0.6,"spell":1.9,"ailment":1.0},
	"storm":{"name":"Static Brand","cost":15.0,"cooldown":1.85,"multiplier":0.95,"range":6.8,"tags":["spell","chain"],"mix":{"storm":1.0},"power":0.45,"spell":1.5,"ailment":0.50,"flat_effectiveness":0.70},
	"barbs":{"name":"Briar Volley","cost":8.0,"cooldown":0.78,"multiplier":1.12,"range":18.0,"tags":["attack","projectile"],"mix":{"physical":0.75,"frost":0.25},"power":1.0,"spell":0.0,"ailment":0.25},
	"gloam":{"name":"Gloam Orb","cost":11.0,"cooldown":0.95,"multiplier":1.58,"range":20.0,"tags":["spell","projectile"],"mix":{"void":1.0},"power":0.55,"spell":2.2,"ailment":0.18},
	"maul":{"name":"Grave Hammer","cost":10.0,"cooldown":1.25,"multiplier":1.85,"range":4.0,"tags":["attack","melee","area"],"mix":{"physical":1.0},"power":1.0,"spell":0.0,"ailment":0.45},
	"cinder":{"name":"Pyre Circle","cost":13.0,"cooldown":1.3,"multiplier":1.35,"range":4.3,"tags":["spell","area"],"mix":{"fire":1.0},"power":0.65,"spell":2.0,"ailment":0.70},
	"fault":{"name":"Faultline","cost":10.0,"cooldown":1.05,"multiplier":1.35,"range":9.0,"tags":["attack","area","wave"],"mix":{"physical":1.0},"power":1.0,"spell":0.0,"ailment":0.25},
	"censer":{"name":"Censer’s Vigil","cost":17.0,"cooldown":2.30,"multiplier":0.68,"range":8.5,"tags":["spell","area","field"],"mix":{"fire":0.7,"void":0.3},"power":0.55,"spell":1.8,"ailment":0.30,"flat_effectiveness":0.65},
	"stormglass":{"name":"Stormglass","cost":9.0,"cooldown":1.05,"multiplier":0.54,"range":16.0,"tags":["spell","projectile","roaming","duration"],"mix":{"storm":1.0},"power":0.35,"spell":1.65,"ailment":0.25,"flat_effectiveness":0.65,"count":3,"velocity":2.85,"duration":2.1},
	"kilnspite":{"name":"Kilnspite","cost":11.0,"cooldown":1.12,"multiplier":0.94,"range":19.0,"tags":["spell","projectile"],"mix":{"fire":0.72,"physical":0.28},"power":0.40,"spell":1.85,"ailment":0.68,"flat_effectiveness":0.78,"count":3,"velocity":13.0},
	"blackhail":{"name":"Blackhail","cost":14.0,"cooldown":2.05,"multiplier":0.64,"range":10.2,"tags":["spell","area","field","duration"],"mix":{"frost":0.68,"void":0.32},"power":0.35,"spell":1.9,"ailment":0.65,"flat_effectiveness":0.66,"pulses":3,"duration":1.8,"field_radius":3.8},
	"sunshard":{"name":"Sunshard","cost":13.0,"cooldown":1.35,"multiplier":1.28,"range":11.5,"tags":["spell","chain"],"mix":{"fire":0.58,"storm":0.42},"power":0.35,"spell":1.85,"ailment":0.45,"flat_effectiveness":0.79,"chain":1,"hop_factor":0.54},
	"tonic":{"name":"Restorative","cost":0.0,"cooldown":3.0,"multiplier":0.0,"range":0.0,"tags":["utility"],"mix":{},"power":0.0,"spell":0.0,"ailment":0.0},
}
static func cooldown(id:String,stats:Dictionary)->float:
	var skill:Dictionary=SKILLS[id]
	var speed:=0.0
	if "movement" not in skill.tags:
		if "attack" in skill.tags: speed=float(stats.get("attack_speed",0.0))
		elif "spell" in skill.tags: speed=float(stats.get("cast_speed",0.0))
	return maxf(0.10,float(skill.cooldown)/maxf(0.25,1.0+speed+float(stats.get("recovery_inc",0))))

static func hit_chance(accuracy:float,evasion:float)->float:
	if evasion<=0: return 1.0
	return clampf(maxf(0,accuracy)/(maxf(0,accuracy)+maxf(0,evasion)),0.05,0.99)

static func mitigate(amount:float,armor:float)->float:
	var reduction:=clampf(maxf(0,armor)/(maxf(0,armor)+30.0+maxf(0,amount)*0.6),0.0,0.80)
	return maxf(0,amount)*(1.0-reduction)

# Component damage is snapshotted at cast. Speed, increases and "more" never
# modify unrelated tags. Support descriptors are an extension seam for phase 3.
static func matches(skill:Dictionary,modifier:Dictionary)->bool:
	for tag in modifier.get("requires",[]):
		if tag not in skill.tags: return false
	var any:Array=modifier.get("any",[])
	if not any.is_empty():
		var found:=false
		for tag in any:
			if tag in skill.tags: found=true
		if not found: return false
	var required_type:String=modifier.get("damage_type","")
	if required_type!="" and float(skill.mix.get(required_type,0))<=0: return false
	return true

static func _convert(raw:Dictionary,from:String,to:String,fraction:float)->void:
	if from==to or from not in TYPES or to not in TYPES: return
	var moved:=float(raw.get(from,0))*clampf(fraction,0,1)
	raw[from]=float(raw.get(from,0))-moved
	raw[to]=float(raw.get(to,0))+moved

static func packet(id:String,stats:Dictionary,modifiers:Array=[],rank:=1)->Dictionary:
	var skill:Dictionary=SKILLS[id]
	var base:float=float(stats.get("power",0))*float(skill.power)+float(stats.get("spell_power",0))*float(skill.spell)
	var raw:Dictionary={}
	var result:Dictionary={}
	var global_inc:float=float(stats.get("damage_inc",0))
	if "attack" in skill.tags: global_inc+=float(stats.get("attack_inc",0))
	if "spell" in skill.tags: global_inc+=float(stats.get("spell_inc",0))
	if "projectile" in skill.tags: global_inc+=float(stats.get("projectile_inc",0))
	var more:=1.0
	for type in TYPES:
		raw[type]=base*float(skill.mix.get(type,0.0))
		if not skill.mix.is_empty(): raw[type]+=float(stats.get(type+"_flat",0.0))*float(skill.get("flat_effectiveness",1.0))
	# Conversion is applied to raw components first (no double application of type increases).
	_convert(raw,"physical","fire",float(stats.get("physical_to_fire",0.0)))
	for modifier in modifiers:
		if not matches(skill,modifier): continue
		global_inc+=float(modifier.get("increased",0.0))
		more*=maxf(0,1.0+float(modifier.get("more",0.0)))
		if modifier.has("convert"):
			var conversion:Dictionary=modifier.convert
			_convert(raw,conversion.from,conversion.to,float(conversion.fraction))
	var rank_factor:=1.0+0.10*maxi(0,rank-1)
	for type in TYPES:
		if raw[type]>0:
			result[type]=float(raw[type])*float(skill.multiplier)*maxf(0,1.0+global_inc+float(stats.get(type+"_inc",0.0)))*more*rank_factor
	return result

# Aggregate mutually independent support descriptors into a bounded cast plan.
# This data is snapshotted so equipment/link changes never mutate an in-flight projectile.
static func profile(id:String,stats:Dictionary,modifiers:Array=[],rank:=1)->Dictionary:
	var skill:Dictionary=SKILLS[id]
	var tags:Array=skill.tags
	var source:=stats.duplicate(true)
	if "spell" in tags: source.crit_chance=clampf(float(source.get("crit_chance",0))+float(source.get("spell_crit_chance",0)),0,0.95)
	var speed_inc:=float(stats.get("projectile_speed_inc",0))
	var duration_inc:=float(stats.get("duration_inc",0))
	var effective_rank:=clampi(rank+roundi(float(stats.get("skill_rank_bonus",0))),1,15)
	var projectiles:=int(skill.get("count",1))+roundi(float(stats.get("projectile_count",0))) if "projectile" in tags else 0
	var pierce:=roundi(float(stats.get("pierce_count",0)))+int(id=="kilnspite") if "projectile" in tags else 0
	var chain:=int(skill.get("chain",1))+roundi(float(stats.get("chain_count",0))) if "chain" in tags else (roundi(float(stats.get("chain_count",0))) if "projectile" in tags else 0)
	var area:float=float(stats.get("area_inc",0)) if "area" in tags else 0.0
	var cost_factor:=1.0-clampf(float(stats.get("cost_reduction",0)),0,0.65)
	var recovery:=1.0
	var pulses:=int(skill.get("pulses",3))
	var wave_width:=1.05
	var hop_factor:=float(skill.get("hop_factor",0.65 if id=="storm" else 0.88))
	var first_factor:=1.0
	var ailment:float=float(skill.ailment)+float(stats.get("ailment_chance",0))
	for mod in modifiers:
		if not matches(skill,mod): continue
		# Mechanical fields are only effective for matching behavior.
		if "projectile" in tags:
			projectiles+=int(mod.get("projectiles",0))
			pierce+=int(mod.get("pierce",0))
			speed_inc+=float(mod.get("projectile_speed",0))
		if "duration" in tags: duration_inc+=float(mod.get("duration",0))
		if "chain" in tags or "projectile" in tags: chain+=int(mod.get("chain",0))
		if "chain" in tags:
			hop_factor+=float(mod.get("hop_factor",0.0))
			first_factor*=float(mod.get("first_factor",1.0))
		if "area" in tags: area+=float(mod.get("area",0.0))
		if "field" in tags: pulses+=int(mod.get("pulses",0))
		if "wave" in tags: wave_width*=float(mod.get("width",1.0))
		cost_factor*=maxf(0.1,float(mod.get("cost",1.0)))
		recovery*=maxf(0.15,float(mod.get("cooldown",1.0)))
		ailment+=float(mod.get("ailment",0.0))
		source.crit_chance=clampf(float(source.get("crit_chance",0))+float(mod.get("crit",0.0)),0,0.95)
	var scale:=sqrt(maxf(0.35,1.0+area))
	return {"velocity":float(skill.get("velocity",17.0))*clampf(1+speed_inc,0.5,2.8 if id=="stormglass" else 3.5),"duration":float(skill.get("duration",0))*clampf(1+duration_inc,0.5,3.0),"roaming":"roaming" in tags,"wave_width":wave_width*scale,"field_radius":float(skill.get("field_radius",3.0))*scale,"pulses":clampi(pulses+floori(maxf(0,duration_inc)*2.0) if id=="blackhail" else pulses,1,5),"pulse_interval":0.65,"id":id,"source":source,"packet":packet(id,stats,modifiers,effective_rank),"cost":maxf(0,float(skill.cost)*cost_factor),"cooldown":maxf(0.1,cooldown(id,stats)*recovery),"range":float(skill.range)*(1.0 if "field" in tags or "wave" in tags else scale),"projectiles":clampi(projectiles,0,12 if "roaming" in tags else 7),"pierce":clampi(pierce,0,5),"chain":clampi(chain,0,6),"hop_factor":clampf(hop_factor,0.30,0.85),"first_factor":first_factor,"hop_range":3.8 if id=="storm" else 5.5,"ailment":clampf(ailment,0,1),"rank":effective_rank}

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

static func estimate_plan(plan:Dictionary)->float:
	var source:Dictionary=plan.source
	var crit:=clampf(float(source.get("crit_chance",0)),0,0.95)
	return sum_damage(plan.packet)*float(plan.get("first_factor",1.0))*(1.0+crit*(float(source.get("crit_multiplier",1.65))-1.0))
