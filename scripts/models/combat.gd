extends RefCounted
const SKILLS := {
	"arc":{"name":"Reaver Arc","cost":0.0,"cooldown":0.53,"multiplier":1.18,"range":3.45},
	"lance":{"name":"Ember Lance","cost":9.0,"cooldown":0.87,"multiplier":1.65,"range":21.0},
	"dash":{"name":"Veil Step","cost":7.0,"cooldown":2.15,"multiplier":0.70,"range":4.3},
	"tonic":{"name":"Restorative","cost":0.0,"cooldown":3.0,"multiplier":0.0,"range":0.0},
}
static func cooldown(id: String, stats: Dictionary) -> float:
	var base: float = SKILLS[id].cooldown
	if id == "arc" or id == "lance":
		base /= 1.0 + float(stats.attack_speed)
	return maxf(base, 0.10)

static func outgoing(id: String, stats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var raw: float = float(stats.power)
	if id == "lance":
		raw += float(stats.spell_power)
	raw *= float(SKILLS[id].multiplier) * rng.randf_range(0.91, 1.09)
	var critical := rng.randf() < float(stats.crit_chance)
	if critical:
		raw *= 1.65
	return {"amount":maxf(1.0,raw),"critical":critical}

static func mitigate(amount: float, armor: float) -> float:
	var reduction := clampf(armor / (armor + 50.0 + amount * 0.2), 0.0, 0.70)
	return maxf(0.0, amount * (1.0 - reduction))
