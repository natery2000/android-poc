extends RefCounted
# Stable chart tiers. Item level tracks area level, not character level or
# difficulty modifiers. Elite and guardian rewards are one/two levels higher.
const MAX_TIER:=16
# Chart tiers are difficulty/loot bands, not environment identities.

static func area_level(tier:int)->int:
	return clampi(tier,1,MAX_TIER)

static func item_level(area:int,elite:bool=false,guardian:bool=false)->int:
	return maxi(1,area)+(2 if guardian else (1 if elite else 0))

static func stock()->Array:
	var result:=[]; result.resize(MAX_TIER); result.fill(0)
	return result

static func boss_level(unlocked:int,kind:String)->int:
	return maxi(14 if kind=="sable" else (12 if kind=="threadless" else (10 if kind=="hart" else 6)),clampi(unlocked,1,MAX_TIER))
