extends RefCounted
# One registry for character, equipment and future support definitions. Fractions
# are represented as decimals. Flat additions aggregate first; increased values
# sum within a category; independent "more" multipliers multiply.
const DEFAULTS := {
	"max_health":100.0,"max_focus":50.0,"power":8.0,"spell_power":3.0,"armor":3.0,
	"crit_chance":0.05,"crit_multiplier":1.65,"attack_speed":0.0,"cast_speed":0.0,
	"move_speed":6.4,"accuracy":100.0,"evasion":0.0,"block":0.0,"ward":0.0,
	"life_regen":0.0,"focus_regen":6.0,"leech":0.0,
	"fire_res":0.0,"frost_res":0.0,"storm_res":0.0,"void_res":0.0,
	"physical_flat":0.0,"fire_flat":0.0,"frost_flat":0.0,"storm_flat":0.0,"void_flat":0.0,
	"damage_inc":0.0,"attack_inc":0.0,"spell_inc":0.0,"physical_inc":0.0,
	"fire_inc":0.0,"frost_inc":0.0,"storm_inc":0.0,"void_inc":0.0,
	"penetration":0.0,"ailment_chance":0.0,"ailment_inc":0.0,"health_inc":0.0,"ward_inc":0.0,
	"projectile_count":0.0,"pierce_count":0.0,"chain_count":0.0,"area_inc":0.0,"recovery_inc":0.0,"cost_reduction":0.0,"skill_rank_bonus":0.0,"physical_to_fire":0.0,"projectile_speed_inc":0.0,"duration_inc":0.0,"projectile_inc":0.0,"spell_crit_chance":0.0,
}
const LABELS := {
	"max_health":"Health","max_focus":"Focus","power":"Power","spell_power":"Spell power",
	"armor":"Armor","crit_chance":"Critical chance","crit_multiplier":"Critical multiplier",
	"attack_speed":"Attack speed","cast_speed":"Cast speed","move_speed":"Move speed",
	"accuracy":"Accuracy","evasion":"Evasion","block":"Block","ward":"Ward","life_regen":"Life / sec",
	"focus_regen":"Focus / sec","leech":"Hit damage leeched","fire_res":"Fire resistance",
	"frost_res":"Frost resistance","storm_res":"Storm resistance","void_res":"Void resistance",
	"physical_flat":"Physical damage","fire_flat":"Fire damage","frost_flat":"Frost damage",
	"storm_flat":"Storm damage","void_flat":"Void damage","damage_inc":"Increased damage",
	"attack_inc":"Increased attack damage","spell_inc":"Increased spell damage","physical_inc":"Increased physical damage",
	"fire_inc":"Increased fire damage","frost_inc":"Increased frost damage","storm_inc":"Increased storm damage",
	"void_inc":"Increased void damage","penetration":"Elemental / void penetration",
	"ailment_chance":"Ailment chance","ailment_inc":"Increased ailment damage","health_inc":"Increased health","ward_inc":"Increased ward",
	"projectile_count":"Extra projectiles","pierce_count":"Extra pierces","chain_count":"Extra chains","area_inc":"Increased area","recovery_inc":"Increased recovery speed","cost_reduction":"Reduced focus costs","skill_rank_bonus":"Skill ranks","physical_to_fire":"Physical to fire","projectile_speed_inc":"Projectile speed","duration_inc":"Skill duration","projectile_inc":"Projectile damage","spell_crit_chance":"Spell critical chance",
}
const RATIOS := ["crit_chance","crit_multiplier","attack_speed","cast_speed","block","leech","fire_res","frost_res","storm_res","void_res","damage_inc","attack_inc","spell_inc","physical_inc","fire_inc","frost_inc","storm_inc","void_inc","penetration","ailment_chance","ailment_inc","health_inc","ward_inc","area_inc","recovery_inc","cost_reduction","physical_to_fire","projectile_speed_inc","duration_inc","projectile_inc","spell_crit_chance"]

static func add(target: Dictionary, source: Dictionary) -> void:
	for key in source:
		if DEFAULTS.has(key):
			target[key]=float(target.get(key,0.0))+float(source[key])

static func finalize(raw:Dictionary)->Dictionary:
	var result:=raw.duplicate()
	result.max_health=maxf(1,float(result.max_health)*(1+float(result.health_inc)))
	result.ward=maxf(0,float(result.ward)*(1+float(result.ward_inc)))
	result.crit_chance=clampf(result.crit_chance,0,0.95)
	result.crit_multiplier=maxf(1,result.crit_multiplier)
	result.block=clampf(result.block,0,0.65)
	result.leech=clampf(result.leech,0,0.25)
	result.move_speed=clampf(result.move_speed,1,14)
	for key in ["fire_res","frost_res","storm_res","void_res"]:
		result[key]=clampf(result[key],-0.50,0.75)
	return result

static func label(key:String,value:float,plus:bool=true)->String:
	var prefix: String="+" if plus and value>=0 else ""
	if key in RATIOS:
		return "%s%.1f%% %s" % [prefix,value*100.0,LABELS.get(key,key)]
	return "%s%.1f %s" % [prefix,value,LABELS.get(key,key)]

static func valid_values(values:Variant)->bool:
	if not values is Dictionary: return false
	for key in values:
		if not DEFAULTS.has(key) or not (values[key] is float or values[key] is int): return false
		var v:float=values[key]
		if not is_finite(v) or v< -100 or v>100000: return false
	return true
