extends RefCounted
# Stable v1/v2 IDs and prerequisites are retained.
const NODES := [
	{"id":"origin","name":"Resolve","desc":"+10 health","requires":[],"stats":{"max_health":10},"col":4,"row":0,"group":"core","any":[],"major":false},
	{"id":"steel","name":"Tempered","desc":"+4 power","requires":["origin"],"stats":{"power":4},"col":1,"row":1,"group":"iron","any":[],"major":false},
	{"id":"veil","name":"Deep Well","desc":"+12 focus","requires":["origin"],"stats":{"max_focus":12},"col":4,"row":1,"group":"veil","any":[],"major":false},
	{"id":"stride","name":"Fleet","desc":"+0.7 speed","requires":["origin"],"stats":{"move_speed":0.7},"col":7,"row":1,"group":"trail","any":[],"major":false},
	{"id":"edge","name":"Severance","desc":"+12% attack speed","requires":["steel"],"stats":{"attack_speed":0.12},"col":1,"row":2,"group":"iron","any":[],"major":false},
	{"id":"channel","name":"Kindle","desc":"+7 spell power","requires":["veil"],"stats":{"spell_power":7},"col":4,"row":2,"group":"veil","any":[],"major":false},
	{"id":"precision","name":"True Sight","desc":"+7% crit chance","requires":["stride"],"stats":{"crit_chance":0.07},"col":7,"row":2,"group":"trail","any":[],"major":false},
	{"id":"bulwark","name":"Iron Heart","desc":"+18 armor, +15 health","requires":["edge"],"stats":{"armor":18,"max_health":15},"col":1,"row":3,"group":"iron","any":[],"major":false},
	{"id":"well","name":"Conduit","desc":"+15 focus, +6 spell power","requires":["channel"],"stats":{"max_focus":15,"spell_power":6},"col":4,"row":3,"group":"veil","any":[],"major":false},
	{"id":"hunter","name":"Relentless","desc":"+6 power, +8% crit","requires":["precision"],"stats":{"power":6,"crit_chance":0.08},"col":7,"row":3,"group":"trail","any":[],"major":false},
	{"id":"plate","name":"Forged Plate","desc":"+9 armor","requires":["steel"],"stats":{"armor":9},"col":0,"row":1,"group":"iron","any":[],"major":false},
	{"id":"rage","name":"Wrath","desc":"+12% attack damage","requires":["steel"],"stats":{"attack_inc":0.12},"col":2,"row":1,"group":"iron","any":[],"major":false},
	{"id":"clarity","name":"Clarity","desc":"+1.5 focus/sec","requires":["veil"],"stats":{"focus_regen":1.5},"col":3,"row":1,"group":"veil","any":[],"major":false},
	{"id":"veilward","name":"Pale Ward","desc":"+12 ward","requires":["veil"],"stats":{"ward":12},"col":5,"row":1,"group":"veil","any":[],"major":false},
	{"id":"mark","name":"Marksman","desc":"+18 accuracy","requires":["stride"],"stats":{"accuracy":18},"col":6,"row":1,"group":"trail","any":[],"major":false},
	{"id":"footing","name":"Sure Foot","desc":"+12 evasion","requires":["stride"],"stats":{"evasion":12},"col":8,"row":1,"group":"trail","any":[],"major":false},
	{"id":"shield","name":"Shieldcraft","desc":"+7% block","requires":["plate"],"stats":{"block":0.07},"col":0,"row":2,"group":"iron","any":[],"major":false},
	{"id":"fury","name":"Bloodlust","desc":"+4% leech","requires":["rage"],"stats":{"leech":0.04},"col":2,"row":2,"group":"iron","any":[],"major":false},
	{"id":"hastecast","name":"Quick Chant","desc":"+12% cast speed","requires":["clarity"],"stats":{"cast_speed":0.12},"col":3,"row":2,"group":"veil","any":[],"major":false},
	{"id":"shelter","name":"Shelter","desc":"+10% fire/frost resistance","requires":["veilward"],"stats":{"fire_res":0.1,"frost_res":0.1},"col":5,"row":2,"group":"veil","any":[],"major":false},
	{"id":"needlepoint","name":"Needlepoint","desc":"+1 pierce","requires":["mark"],"stats":{"pierce_count":1},"col":6,"row":2,"group":"trail","any":[],"major":false},
	{"id":"wraith","name":"Wraith Step","desc":"+15 evasion, +0.3 speed","requires":["footing"],"stats":{"evasion":15,"move_speed":0.3},"col":8,"row":2,"group":"trail","any":[],"major":false},
	{"id":"vigil","name":"Vigil","desc":"+12 armor, +1 life/sec","requires":["shield"],"stats":{"armor":12,"life_regen":1},"col":0,"row":3,"group":"iron","any":[],"major":false},
	{"id":"embersmith","name":"Ember Smith","desc":"25% physical to fire","requires":["fury"],"stats":{"physical_to_fire":0.25},"col":2,"row":3,"group":"iron","any":[],"major":false},
	{"id":"archivist","name":"Archivist","desc":"+1 skill rank","requires":["hastecast"],"stats":{"skill_rank_bonus":1},"col":3,"row":3,"group":"veil","any":[],"major":false},
	{"id":"warddeep","name":"Deep Aegis","desc":"+25 ward, +10% ward","requires":["shelter"],"stats":{"ward":25,"ward_inc":0.1},"col":5,"row":3,"group":"veil","any":[],"major":false},
	{"id":"volley","name":"Volley","desc":"+1 projectile","requires":["needlepoint"],"stats":{"projectile_count":1},"col":6,"row":3,"group":"trail","any":[],"major":false},
	{"id":"lethal","name":"Lethal Aim","desc":"+25% crit multiplier","requires":["wraith"],"stats":{"crit_multiplier":0.25},"col":8,"row":3,"group":"trail","any":[],"major":false},
	{"id":"bastion","name":"Bastion","desc":"+12% block, +10 armor","requires":["vigil"],"stats":{"block":0.12,"armor":10},"col":0,"row":4,"group":"iron","any":[],"major":false},
	{"id":"fortress","name":"Fortress","desc":"+20 health, +12% health","requires":["bulwark"],"stats":{"max_health":20,"health_inc":0.12},"col":1,"row":4,"group":"iron","any":[],"major":false},
	{"id":"execution","name":"Execution","desc":"+20% physical damage","requires":["embersmith"],"stats":{"physical_inc":0.2},"col":2,"row":4,"group":"iron","any":[],"major":false},
	{"id":"wellspring","name":"Wellspring","desc":"-12% focus costs","requires":["archivist"],"stats":{"cost_reduction":0.12},"col":3,"row":4,"group":"veil","any":[],"major":false},
	{"id":"confluence","name":"Confluence","desc":"+18% spell damage","requires":[],"stats":{"spell_inc":0.18},"col":4,"row":4,"group":"veil","any":["well","archivist"],"major":false},
	{"id":"aegis","name":"Aegis","desc":"+15% storm/void resistance","requires":["warddeep"],"stats":{"storm_res":0.15,"void_res":0.15},"col":5,"row":4,"group":"veil","any":[],"major":false},
	{"id":"arcnet","name":"Arc Net","desc":"+1 chain","requires":["volley"],"stats":{"chain_count":1},"col":6,"row":4,"group":"trail","any":[],"major":false},
	{"id":"swift","name":"Swiftcraft","desc":"+12% recovery speed","requires":["hunter"],"stats":{"recovery_inc":0.12},"col":7,"row":4,"group":"trail","any":[],"major":false},
	{"id":"masterbow","name":"Hawkeye","desc":"+10% crit, +12 accuracy","requires":["lethal"],"stats":{"crit_chance":0.1,"accuracy":12},"col":8,"row":4,"group":"trail","any":[],"major":false},
	{"id":"ironvow","name":"Iron Vow","desc":"+20 armor, +8% block; -12% cast speed","requires":["fortress"],"stats":{"armor":20,"block":0.08,"cast_speed":-0.12},"col":1,"row":5,"group":"iron","any":[],"major":true},
	{"id":"sacrifice","name":"Glass Covenant","desc":"+35% spell damage; -15% health","requires":["confluence"],"stats":{"spell_inc":0.35,"health_inc":-0.15},"col":4,"row":5,"group":"veil","any":[],"major":true},
	{"id":"splinter","name":"Splinter Rain","desc":"+2 projectiles; -20% damage","requires":["arcnet"],"stats":{"projectile_count":2,"damage_inc":-0.2},"col":7,"row":5,"group":"trail","any":[],"major":true},
	{"id":"crossiron","name":"Crucible","desc":"+18% area, +8% fire damage","requires":[],"stats":{"area_inc":0.18,"fire_inc":0.08},"col":2,"row":5,"group":"iron","any":["execution","wellspring"],"major":false},
	{"id":"crossveil","name":"Tempest Heart","desc":"+15% ailment damage, +12% storm damage","requires":[],"stats":{"ailment_inc":0.15,"storm_inc":0.12},"col":5,"row":5,"group":"veil","any":["aegis","arcnet"],"major":false},
	{"id":"crossblood","name":"Vampiric Pact","desc":"+6% leech; -8% health","requires":["bastion"],"stats":{"leech":0.06,"health_inc":-0.08},"col":0,"row":5,"group":"iron","any":[],"major":true},
	{"id":"crossward","name":"Void Mantle","desc":"+35 ward, +15% void damage","requires":["wellspring"],"stats":{"ward":35,"void_inc":0.15},"col":3,"row":5,"group":"veil","any":[],"major":false},
	{"id":"crosschill","name":"Winterthorn","desc":"+15% frost damage, +12% ailment chance","requires":["masterbow"],"stats":{"frost_inc":0.15,"ailment_chance":0.12},"col":8,"row":5,"group":"trail","any":[],"major":false},
	{"id":"crossfire","name":"March of Ash","desc":"+15% area, +0.5 speed","requires":["swift"],"stats":{"area_inc":0.15,"move_speed":0.5},"col":6,"row":5,"group":"trail","any":[],"major":false},
	{"id":"redoubt","name":"Redoubt","desc":"+15 armor","requires":["bastion"],"stats":{"armor":15},"col":0,"row":6,"group":"iron","any":[],"major":false},
	{"id":"endurance","name":"Endurance","desc":"+10% increased health","requires":["ironvow"],"stats":{"health_inc":0.1},"col":1,"row":6,"group":"iron","any":[],"major":false},
	{"id":"bloodforge","name":"Blood Forge","desc":"+16% attack damage","requires":["crossiron"],"stats":{"attack_inc":0.16},"col":2,"row":6,"group":"iron","any":[],"major":false},
	{"id":"meditation","name":"Meditation","desc":"+2 focus/sec","requires":["crossward"],"stats":{"focus_regen":2},"col":3,"row":6,"group":"veil","any":[],"major":false},
	{"id":"ether","name":"Ethercraft","desc":"+12% cast speed","requires":["sacrifice"],"stats":{"cast_speed":0.12},"col":4,"row":6,"group":"veil","any":[],"major":false},
	{"id":"flashover","name":"Flashover","desc":"+18% storm damage","requires":["crossveil"],"stats":{"storm_inc":0.18},"col":5,"row":6,"group":"veil","any":[],"major":false},
	{"id":"quiver","name":"Quivercraft","desc":"+11% attack speed","requires":["crossfire"],"stats":{"attack_speed":0.11},"col":6,"row":6,"group":"trail","any":[],"major":false},
	{"id":"pathfinder","name":"Pathfinder","desc":"+0.5 move speed","requires":["splinter"],"stats":{"move_speed":0.5},"col":7,"row":6,"group":"trail","any":[],"major":false},
	{"id":"winterguard","name":"Winter Guard","desc":"+12% frost resistance","requires":["crosschill"],"stats":{"frost_res":0.12},"col":8,"row":6,"group":"trail","any":[],"major":false},
	{"id":"steadfast","name":"Steadfast","desc":"+2 life/sec","requires":["redoubt"],"stats":{"life_regen":2},"col":0,"row":7,"group":"iron","any":[],"major":true},
	{"id":"laststand","name":"Last Stand","desc":"+30 health","requires":["endurance"],"stats":{"max_health":30},"col":1,"row":7,"group":"iron","any":[],"major":true},
	{"id":"sunder","name":"Sunder","desc":"+25% crit multiplier","requires":["bloodforge"],"stats":{"crit_multiplier":0.25},"col":2,"row":7,"group":"iron","any":[],"major":false},
	{"id":"wellmaster","name":"Well Master","desc":"+15% reduced focus costs","requires":["meditation"],"stats":{"cost_reduction":0.15},"col":3,"row":7,"group":"veil","any":[],"major":true},
	{"id":"spellweaver","name":"Spellweaver","desc":"+20% spell damage","requires":["ether"],"stats":{"spell_inc":0.2},"col":4,"row":7,"group":"veil","any":[],"major":true},
	{"id":"lightningrod","name":"Lightning Rod","desc":"+1 chain","requires":["flashover"],"stats":{"chain_count":1},"col":5,"row":7,"group":"veil","any":[],"major":false},
	{"id":"razorwind","name":"Razor Wind","desc":"+18% physical damage","requires":["quiver"],"stats":{"physical_inc":0.18},"col":6,"row":7,"group":"trail","any":[],"major":false},
	{"id":"fleetshadow","name":"Fleet Shadow","desc":"+24 evasion","requires":["pathfinder"],"stats":{"evasion":24},"col":7,"row":7,"group":"trail","any":[],"major":true},
	{"id":"deepwinter","name":"Deep Winter","desc":"+22% frost damage","requires":["winterguard"],"stats":{"frost_inc":0.22},"col":8,"row":7,"group":"trail","any":[],"major":false},
]
static func find(id:String)->Dictionary:
	for node in NODES:
		if node.id==id: return node
	return {}

static func can_allocate(id:String,owned:Array,points:int)->bool:
	if points<=0 or id in owned: return false
	var node:=find(id)
	if node.is_empty(): return false
	for prerequisite in node.requires:
		if prerequisite not in owned: return false
	if not node.any.is_empty():
		for prerequisite in node.any:
			if prerequisite in owned: return true
		return false
	return true

static func validate(owned:Array)->Array:
	var result:Array=[]
	var changed:=true
	while changed:
		changed=false
		for node in NODES:
			if node.id in owned and can_allocate(node.id,result,1):
				result.append(node.id)
				changed=true
	return result

static func can_refund(id:String,owned:Array)->bool:
	if id not in owned: return false
	var remaining:=owned.duplicate()
	remaining.erase(id)
	return validate(remaining).size()==remaining.size()
