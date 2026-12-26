extends Node
# Pre-rendered original, dry material sounds; capped voices and no audio network.
const SAMPLES={
	"step1":preload("res://art/audio/step1.ogg"),"step2":preload("res://art/audio/step2.ogg"),"step3":preload("res://art/audio/step3.ogg"),
	"steel":preload("res://art/audio/steel.ogg"),"fire":preload("res://art/audio/fire.ogg"),"ice":preload("res://art/audio/ice.ogg"),
	"lightning":preload("res://art/audio/lightning.ogg"),"void":preload("res://art/audio/void.ogg"),"hit":preload("res://art/audio/hit.ogg"),
	"slam":preload("res://art/audio/slam.ogg"),"dash":preload("res://art/audio/dash.ogg"),"loot":preload("res://art/audio/loot.ogg"),
	"unique":preload("res://art/audio/unique.ogg"),"craft":preload("res://art/audio/craft.ogg"),"portal":preload("res://art/audio/portal.ogg"),
	"tonic":preload("res://art/audio/tonic.ogg")
}
const CAST={"arc":"steel","maul":"slam","fault":"slam","lance":"fire","cinder":"fire","censer":"fire","kilnspite":"fire","rime":"ice","blackhail":"ice","storm":"lightning","sunshard":"lightning","stormglass":"lightning","gloam":"void","barbs":"steel","dash":"dash","tonic":"tonic"}
var voices:Array[AudioStreamPlayer]=[]
var cursor:=0
var rng:=RandomNumberGenerator.new()
var step_timer:=0.0
var last_hit:=-1.0
var last_loot:=-1.0
var ambience:AudioStreamPlayer
var enabled:=true
func _ready()->void:
	rng.randomize()
	for i in 8:
		var voice:=AudioStreamPlayer.new();add_child(voice);voices.append(voice)
	ambience=AudioStreamPlayer.new();add_child(ambience)
	var stream:=preload("res://art/audio/ambience.ogg").duplicate() as AudioStreamOggVorbis
	stream.loop=true;ambience.stream=stream;ambience.volume_db=-32.0
	var cfg:=ConfigFile.new()
	if cfg.load("user://gravenwake-audio.cfg")==OK: enabled=bool(cfg.get_value("audio","enabled",true))
	if enabled: ambience.play()
func play(id:String,gain:=-16.0)->void:
	if not enabled or not SAMPLES.has(id): return
	var v:=voices[cursor];cursor=(cursor+1)%voices.size()
	v.stream=SAMPLES[id];v.volume_db=gain;v.pitch_scale=rng.randf_range(0.91,1.09);v.play()
func cast(id:String)->void:
	play(str(CAST.get(id,"steel")),-11.0)
func footsteps(delta:float,moving:bool)->void:
	step_timer=maxf(0,step_timer-delta)
	if moving and step_timer<=0:
		play("step%d" % rng.randi_range(1,3),-22.0);step_timer=0.30
func hit(clock:float,heavy:bool=false)->void:
	if clock-last_hit<0.11 and clock>=last_hit:return
	last_hit=clock;play("slam" if heavy else "hit",-17.0)
func loot(clock:float,rarity:int)->void:
	if clock-last_loot<0.15 and clock>=last_loot and rarity<4:return
	last_loot=clock;play("unique" if rarity==4 else "loot",-15.0)
func toggle()->void:
	enabled=not enabled
	if enabled: ambience.play()
	else:
		ambience.stop()
		for v in voices:v.stop()
	var cfg:=ConfigFile.new();cfg.set_value("audio","enabled",enabled);cfg.save("user://gravenwake-audio.cfg")
