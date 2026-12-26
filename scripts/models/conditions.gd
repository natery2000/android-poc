extends RefCounted
# Conditions use the post-mitigation hit snapshot. Damage-over-time is not a
# second hit and cannot crit, block, leech or apply a new condition.
const LABELS := {"bleed":"Bleed","burn":"Burn","chill":"Chill","shock":"Shock"}
const COLORS := {"bleed":Color("#e58a86"),"burn":Color("#f1a45e"),"chill":Color("#94d6ef"),"shock":Color("#e9ce79")}
const DEFINITIONS := {
	"physical":{"id":"bleed","duration":3.0,"fraction":0.24},
	"fire":{"id":"burn","duration":3.5,"fraction":0.32},
	"frost":{"id":"chill","duration":2.4,"fraction":0.30},
	"storm":{"id":"shock","duration":2.6,"fraction":0.20},
}
var active:Dictionary={}

func apply_hit(result:Dictionary,chance:float,increased:float,rng:RandomNumberGenerator)->Array[String]:
	var applied:Array[String]=[]
	if result.missed or result.amount<=0: return applied
	for type in DEFINITIONS:
		var amount:float=result.components.get(type,0.0)
		if amount<=0 or rng.randf()>=clampf(chance+(0.15 if result.critical else 0.0),0,1): continue
		var def:Dictionary=DEFINITIONS[type]
		var magnitude:float=amount*float(def.fraction)*(1+maxf(0,increased)) if type in ["physical","fire"] else float(def.fraction)
		if apply(def.id,magnitude,def.duration):
			applied.append(def.id)
	return applied

func apply(id:String,magnitude:float,duration:float)->bool:
	if not LABELS.has(id) or magnitude<=0 or duration<=0: return false
	var old:Dictionary=active.get(id,{})
	# Strongest same-kind effect wins; weaker hits cannot prolong a stronger one.
	if not old.is_empty() and float(old.magnitude)>magnitude: return false
	active[id]={"magnitude":magnitude,"remaining":duration}
	return true

func tick(delta:float)->float:
	var damage:=0.0
	for id in active.keys():
		var a:Dictionary=active[id]
		var elapsed:=minf(maxf(delta,0),float(a.remaining))
		if id in ["bleed","burn"]: damage+=float(a.magnitude)*elapsed
		a.remaining=float(a.remaining)-elapsed
		if a.remaining<=0.00001: active.erase(id)
	return damage

func move_factor()->float:
	return 1.0-clampf(float(active.get("chill",{}).get("magnitude",0.0)),0,0.55)

func damage_taken()->float:
	return clampf(float(active.get("shock",{}).get("magnitude",0.0)),0,0.50)

func names()->String:
	var labels:Array[String]=[]
	for id in active: labels.append(LABELS[id])
	return " / ".join(labels)
