extends RefCounted
# Stable chart tiers. Item level tracks area level, not character level or
# difficulty modifiers. Elite and guardian rewards are one/two levels higher.
const MAX_TIER:=16
const NAMES:=["Crumbled Chapel","Marrow Warrens","Cinder Garrison","Gallows Reach","Salted Crypt","Fallen Cloister","Iron Mire","Hollow Keep","Widow's Archive","Bleak Furnace","Riven Catacombs","Pale Bastion","Black Reliquary","Ashen Sanctuary","Crownless Citadel","Last Sepulchre"]

static func title(tier:int)->String:
	return NAMES[clampi(tier,1,MAX_TIER)-1]

static func area_level(tier:int)->int:
	return clampi(tier,1,MAX_TIER)

static func item_level(area:int,elite:bool=false,guardian:bool=false)->int:
	return maxi(1,area)+(2 if guardian else (1 if elite else 0))

static func stock()->Array:
	var result:=[]; result.resize(MAX_TIER); result.fill(0)
	return result

static func boss_level(unlocked:int,kind:String)->int:
	return maxi(12 if kind=="threadless" else (10 if kind=="hart" else 6),clampi(unlocked,1,MAX_TIER))
