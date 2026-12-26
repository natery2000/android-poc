extends RefCounted
# Three connected branches with shared starting node and independently authored stats.
const NODES := [
	{"id":"origin","name":"Resolve","desc":"+10 health","requires":[],"stats":{"max_health":10.0},"col":1,"row":0},
	{"id":"steel","name":"Tempered","desc":"+4 power","requires":["origin"],"stats":{"power":4.0},"col":0,"row":1},
	{"id":"veil","name":"Deep Well","desc":"+12 focus","requires":["origin"],"stats":{"max_focus":12.0},"col":1,"row":1},
	{"id":"stride","name":"Fleet","desc":"+0.7 speed","requires":["origin"],"stats":{"move_speed":0.7},"col":2,"row":1},
	{"id":"edge","name":"Severance","desc":"+12% attack speed","requires":["steel"],"stats":{"attack_speed":0.12},"col":0,"row":2},
	{"id":"channel","name":"Kindle","desc":"+7 spell power","requires":["veil"],"stats":{"spell_power":7.0},"col":1,"row":2},
	{"id":"precision","name":"True Sight","desc":"+7% crit chance","requires":["stride"],"stats":{"crit_chance":0.07},"col":2,"row":2},
	{"id":"bulwark","name":"Iron Heart","desc":"+18 armor, +15 health","requires":["edge"],"stats":{"armor":18.0,"max_health":15.0},"col":0,"row":3},
	{"id":"well","name":"Conduit","desc":"+15 focus, +6 spell power","requires":["channel"],"stats":{"max_focus":15.0,"spell_power":6.0},"col":1,"row":3},
	{"id":"hunter","name":"Relentless","desc":"+6 power, +8% crit","requires":["precision"],"stats":{"power":6.0,"crit_chance":0.08},"col":2,"row":3},
]
static func find(id: String) -> Dictionary:
	for node in NODES:
		if node.id == id:
			return node
	return {}

static func can_allocate(id: String, owned: Array, points: int) -> bool:
	if points <= 0 or id in owned:
		return false
	var node := find(id)
	if node.is_empty():
		return false
	for prereq in node.requires:
		if prereq not in owned:
			return false
	return true

static func validate(owned: Array) -> Array:
	var result: Array = []
	for node in NODES:
		if node.id in owned and can_allocate(node.id, result, 1):
			result.append(node.id)
	return result
