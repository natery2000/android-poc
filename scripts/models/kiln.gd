extends RefCounted
# Black Kiln - three ordinary-room retinues. Higher heat marks may pay for
# lower-level gear; low chart farming cannot pay for endgame equipment.
const FAMILIES:=["Edge","Bulwark","Wit"]
const COLORS:=[Color("#e1a05c"),Color("#93c6b0"),Color("#b1a3e8")]
const HEATS:=["Ash","Iron","Obsidian"]
const DEFENSE:=["max_health","armor","ward","health_inc","ward_inc","fire_res","frost_res","storm_res","void_res","evasion","block","life_regen","leech","recovery_inc"]
const TECHNIQUE:=["max_focus","focus_regen","attack_speed","cast_speed","move_speed","area_inc","cost_reduction","pierce_count","chain_count","projectile_count","projectile_speed_inc","duration_inc","skill_rank_bonus"]
static func family(stat:String)->int:
	if stat in DEFENSE: return 1
	if stat in TECHNIQUE: return 2
	return 0

static func marks()->Array:
	return [[0,0,0],[0,0,0],[0,0,0]]

static func heat(tier:int)->int:
	return 0 if tier<=5 else (1 if tier<=10 else 2)

static func required_heat(ilvl:int)->int:
	# Elite and guardian drops can exceed the area by one or two levels.
	return heat(maxi(1,ilvl-2))

static func cost(ilvl:int)->int:
	return clampi(2+floori(float(ilvl-1)/5.0),2,6)

static func yield_for(tier:int,route:int)->int:
	return 1+int(tier>=6)+int(route==2)

static func available(wallet:Array,kind:int,ilvl:int)->int:
	if kind<0 or kind>=3: return 0
	var total:=0
	for i in range(required_heat(ilvl),3): total+=int(wallet[kind][i])
	return total

static func spend(wallet:Array,kind:int,ilvl:int)->bool:
	var need:=cost(ilvl)
	if available(wallet,kind,ilvl)<need: return false
	for i in range(required_heat(ilvl),3):
		var used:=mini(need,int(wallet[kind][i]))
		wallet[kind][i]-=used
		need-=used
	return true

# Exchange only at the same heat: surplus marks never bypass item level.
static func exchange_heat(wallet:Array,source:int,ilvl:int)->int:
	if source<0 or source>=3: return -1
	for grade in range(required_heat(ilvl),3):
		if int(wallet[source][grade])>=2: return grade
	return -1

static func exchange(wallet:Array,source:int,target:int,grade:int)->bool:
	if source<0 or source>=3 or target<0 or target>=3 or source==target or grade<0 or grade>=3: return false
	if int(wallet[source][grade])<2 or int(wallet[target][grade])>=1000000: return false
	wallet[source][grade]-=2
	wallet[target][grade]+=1
	return true
