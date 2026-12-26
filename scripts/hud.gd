extends Control
const ITEMS = preload("res://scripts/models/items.gd")
const TALENTS = preload("res://scripts/models/talents.gd")
const COMBAT = preload("res://scripts/models/combat.gd")
const STATS = preload("res://scripts/models/stats.gd")
signal ability_requested(id: String)
signal inventory_action(action: String,index: int)
signal talent_requested(id: String)
signal restart_requested

const INK:=Color("#eddfc9")
const MUTED:=Color("#adad9d")
const GOLD:=Color("#dfba7c")
const TEAL:=Color("#81d7ce")
const RED:=Color("#db6e58")
const BG:=Color(0.045,0.067,0.080,0.94)
const BORDER:=Color("#6d6657")
var steer:=Vector2.ZERO
var finger:=-100
var held: Dictionary={}
var joy_center:=Vector2(112,608)
var joy_radius:=68.0
var state
var health:=100.0
var max_health:=100.0
var focus:=50.0
var max_focus:=50.0
var ward:=0.0
var max_ward:=0.0
var player_status:=""
var target_status:=""
var equipped_slot:=""
var stat_view:=false
var tonics:=3
var alive:=0
var total:=0
var cooldowns: Dictionary={}
var messages: Array[String]=[]
var minimap_enemies: Array[Vector2]=[]
var minimap_loot: Array[Vector2]=[]
var minimap_player:=Vector2.ZERO
var target_name:=""
var target_ratio:=0.0
var target_boss:=false
var modal:=""
var selection:=-1
var page:=0
var gate_open:=false
var ui_targets: Array[Dictionary]=[]
var skill_centers: Dictionary={}
var skill_radii:={"arc":55.0,"lance":48.0,"dash":43.0,"tonic":39.0,"rime":43.0,"storm":43.0}
var panel_style: StyleBoxFlat
var small_style: StyleBoxFlat
var hit_flash:=0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel_style=_style(BG,BORDER,8)
	small_style=_style(Color("#24313a"),Color("#746b59"),6)

func _style(fill:Color,edge:Color,radius:int)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

func note(message:String)->void:
	messages.push_front(message)
	if messages.size()>3:
		messages.pop_back()

func _process(delta:float)->void:
	joy_center=Vector2(118,size.y-111)
	skill_centers={"arc":Vector2(size.x-97,size.y-107),"lance":Vector2(size.x-228,size.y-100),"dash":Vector2(size.x-150,size.y-224),"tonic":Vector2(size.x-303,size.y-213),"rime":Vector2(size.x-93,size.y-346),"storm":Vector2(size.x-228,size.y-344)}
	hit_flash=maxf(0,hit_flash-delta*3)
	queue_redraw()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_I:
			_toggle("bag")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_T:
			_toggle("talents")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_ESCAPE and modal!="" and modal!="death":
			modal=""
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if _press(event.position,event.index):
				get_viewport().set_input_as_handled()
		else:
			_release(event.index)
	elif event is InputEventScreenDrag and event.index==finger:
		_update_steer(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and finger<0:
		if event.pressed:
			if _press(event.position,-10):
				get_viewport().set_input_as_handled()
		else:
			_release(-10)
	elif event is InputEventMouseMotion and finger==-10:
		_update_steer(event.position)

func _toggle(which:String)->void:
	if modal=="death": return
	modal="" if modal==which else which
	if OS.is_debug_build() and modal=="bag": print("GRAVENWAKE_BAG")
	steer=Vector2.ZERO;finger=-100;held.clear()
	selection=-1
	equipped_slot=""
	stat_view=false

func _release(id:int)->void:
	if id==finger:
		finger=-100
		steer=Vector2.ZERO
	held.erase(id)

func _update_steer(point:Vector2)->void:
	steer=((point-joy_center)/joy_radius).limit_length()
	if steer.length()<0.1:
		steer=Vector2.ZERO

func is_held(id:String)->bool:
	return id in held.values()

func _press(point:Vector2,index:int)->bool:
	for t in ui_targets:
		if t.rect.has_point(point):
			var action:String=t.action
			match action:
				"bag","talents": _toggle(action)
				"close": modal="";held.clear()
				"previous": page=maxi(0,page-1);selection=-1
				"next": page=mini(maxi(0,ceili(float(state.inventory.size())/8.0)-1),page+1);selection=-1
				"select":
					selection=int(t.value);equipped_slot="";stat_view=false
				"loadout":
					selection=-1;equipped_slot="";stat_view=false
				"stats":
					selection=-1;equipped_slot="";stat_view=true
					if OS.is_debug_build(): print("GRAVENWAKE_STATS")
				"select_equipped":
					selection=-1;equipped_slot=str(t.value);stat_view=false
				"unequip":
					inventory_action.emit(action,int(t.value));equipped_slot=""
				"equip","salvage","temper","inscribe","refine","ascend":
					if selection>=0:
						inventory_action.emit(action,selection)
						if action in ["equip","salvage"]: selection=-1
				"talent":talent_requested.emit(str(t.value))
				"restart":restart_requested.emit()
			return true
	if modal!="":
		return true
	if finger==-100 and point.distance_to(joy_center)<=joy_radius*1.6:
		finger=index
		_update_steer(point)
		return true
	for id in skill_centers:
		if point.distance_to(skill_centers[id])<=float(skill_radii[id])+9:
			held[index]=id
			ability_requested.emit(id)
			return true
	return false

func _text(value:String,pos:Vector2,sz:int,color:Color=INK)->void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _center_text(value:String,pos:Vector2,sz:int,color:Color=INK)->void:
	var width:=ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	_text(value,pos-Vector2(width/2.0,0),sz,color)

func _panel(r:Rect2)->void:
	draw_style_box(panel_style,r)

func _button(r:Rect2,label:String,action:String,value:Variant=null,enabled:=true)->void:
	draw_style_box(small_style,r)
	_center_text(label,r.get_center()+Vector2(0,6),15,INK if enabled else MUTED)
	if enabled:
		ui_targets.append({"rect":r,"action":action,"value":value})

func _bar(r:Rect2,ratio:float,color:Color)->void:
	draw_rect(r,Color("#34404a"))
	draw_rect(Rect2(r.position,Vector2(r.size.x*clampf(ratio,0,1),r.size.y)),color)

func _draw()->void:
	if not is_instance_valid(panel_style) or state==null or size.x<300:
		return
	ui_targets.clear()
	var w:=size.x
	var h:=size.y
	_panel(Rect2(18,18,300,155))
	_text("GRAVENWAKE",Vector2(33,43),21,GOLD)
	_text("LV %d   /   DEPTH %d" % [state.level,state.depth],Vector2(33,63),12,MUTED)
	_bar(Rect2(33,74,210,17),health/max_health,RED)
	_text("%d/%d" % [ceili(health),roundi(max_health)],Vector2(249,88),13)
	_bar(Rect2(33,97,210,13),focus/max_focus,TEAL)
	_text("%d" % ceili(focus),Vector2(249,109),13)
	_bar(Rect2(33,118,267,5),float(state.xp)/state.xp_needed(),GOLD)
	if max_ward>0:
		_bar(Rect2(33,131,210,11),ward/max_ward,Color("#a8c7ed"))
		_text("W %d" % ceili(ward),Vector2(249,141),12)
	else:
		_text("WARD —",Vector2(33,142),11,MUTED)
	if not player_status.is_empty(): _fit_text(player_status,Vector2(33,162),13,266,Color("#e6a578"))
	else: _text("READY",Vector2(33,162),11,MUTED)
	if hit_flash>0:
		draw_rect(Rect2(1,1,w-2,h-2),Color(0.95,0.18,0.1,hit_flash*0.38),false,8)
	_panel(Rect2(w/2-130,18,260,62))
	_center_text("CLEARED  %d / %d" % [total-alive,total],Vector2(w/2,42),17,GOLD)
	_center_text("GATE OPEN" if gate_open else "CINDER RUINS",Vector2(w/2,64),12,TEAL if gate_open else MUTED)
	_button(Rect2(w-228,18,100,42),"GEAR  "+str(state.inventory.size()),"bag")
	_button(Rect2(w-121,18,103,42),"TALENTS "+str(state.points),"talents")
	_minimap(Vector2(w-100,148))
	if not target_name.is_empty():
		_panel(Rect2(w/2-122,89,244,42))
		_center_text(target_name,Vector2(w/2,107),14,GOLD if target_boss else INK)
		_bar(Rect2(w/2-107,115,214,7),target_ratio,RED)
		if not target_status.is_empty():
			_panel(Rect2(w/2-122,131,244,25))
			_center_text(target_status,Vector2(w/2,149),12,TEAL)
	for i in messages.size():
		_text(messages[i],Vector2(28,198+i*23),15,GOLD if i==0 else MUTED)
	draw_circle(joy_center,joy_radius,Color(0.055,0.08,0.11,0.65))
	draw_arc(joy_center,joy_radius,0,TAU,64,Color(0.75,0.69,0.55,0.65),2,true)
	draw_circle(joy_center+steer*46,25,Color(0.79,0.70,0.51,0.65))
	_center_text("MOVE",joy_center+Vector2(0,91),12,MUTED)
	for id in skill_centers:
		_draw_skill(id)
	if modal=="bag":
		ui_targets.clear()
		_draw_bag()
	elif modal=="talents":
		ui_targets.clear()
		_draw_talents()
	elif modal=="death":
		ui_targets.clear()
		draw_rect(Rect2(0,0,w,h),Color(0.02,0.03,0.04,0.78))
		_panel(Rect2(w/2-215,h/2-95,430,190))
		_center_text("FALLEN",Vector2(w/2,h/2-38),33,RED)
		_center_text("Return to the ruins with your gear.",Vector2(w/2,h/2+5),17,MUTED)
		_button(Rect2(w/2-100,h/2+30,200,49),"RISE AGAIN","restart")

func _minimap(center:Vector2)->void:
	draw_circle(center,75,BG)
	draw_arc(center,75,0,TAU,64,BORDER,2,true)
	draw_rect(Rect2(center-Vector2(56,51),Vector2(112,102)),Color("#37424b"),false,1.5)
	for p in minimap_enemies:
		draw_circle(center+p*2.45,2.5,RED)
	for p in minimap_loot:
		draw_circle(center+p*2.45,2.7,GOLD)
	draw_circle(center+Vector2(0,-17)*2.45,4,TEAL if gate_open else MUTED)
	draw_circle(center+minimap_player*2.45,4.5,Color.WHITE)

func _draw_skill(id:String)->void:
	var p:Vector2=skill_centers[id]
	var r:float=skill_radii[id]
	var color:Color={"arc":RED,"lance":GOLD,"dash":TEAL,"tonic":Color("#9fd093"),"rime":Color("#9ad8fb"),"storm":Color("#f0d376")}[id]
	draw_circle(p,r,Color(0.055,0.09,0.13,0.91))
	draw_arc(p,r,0,TAU,48,color,2.4,true)
	if id=="arc":
		draw_arc(p,23,-2.3,0.7,24,color,4,true)
		draw_line(p+Vector2(-13,14),p+Vector2(17,-16),color,3,true)
	elif id=="lance":
		draw_line(p+Vector2(-20,14),p+Vector2(18,-14),color,5,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(19,-20),p+Vector2(23,-3),p+Vector2(5,-14)]),color)
	elif id=="dash":
		for offset in [-9,4]:
			draw_polyline(PackedVector2Array([p+Vector2(-17+offset,-11),p+Vector2(-3+offset,0),p+Vector2(-17+offset,11)]),color,3,true)
	elif id=="rime":
		for i in 6:
			var a:=TAU*i/6
			draw_line(p,p+Vector2(cos(a),sin(a))*22,color,3,true)
		draw_circle(p,4,color)
	elif id=="storm":
		draw_polyline(PackedVector2Array([p+Vector2(4,-23),p+Vector2(-12,0),p+Vector2(5,-2),p+Vector2(-5,23)]),color,5,true)
	elif id=="tonic":
		draw_rect(Rect2(p-Vector2(9,16),Vector2(18,26)),color)
		draw_rect(Rect2(p-Vector2(5,21),Vector2(10,5)),INK)
		_center_text(str(tonics),p+Vector2(0,29),14)
	var label:= {"arc":"ARC","lance":"LANCE","dash":"STEP","tonic":"TONIC","rime":"RIME","storm":"STORM"}
	_center_text(label[id],p+Vector2(0,r+15),12,INK)
	var remaining:float=cooldowns.get(id,0.0)
	if remaining>0:
		draw_circle(p,r-3,Color(0.03,0.055,0.075,0.65))
		_center_text("%.1f" % remaining,p+Vector2(0,6),20,INK)

func _modal_background(title:String)->Rect2:
	var w:=size.x
	var h:=size.y
	draw_rect(Rect2(0,0,w,h),Color(0.015,0.025,0.035,0.86))
	var r:=Rect2(78,47,w-156,h-94)
	_panel(r)
	_text(title,r.position+Vector2(30,43),27,GOLD)
	_button(Rect2(r.end.x-101,r.position.y+20,80,40),"CLOSE","close")
	return r

func _fit_text(value:String,pos:Vector2,sz:int,width:float,color:Color=INK)->void:
	var font:=ThemeDB.fallback_font
	var label:=value
	while label.length()>1 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
		label=label.left(label.length()-2)+"…"
	_text(label,pos,sz,color)

func _draw_bag()->void:
	var r:=_modal_background("EQUIPMENT & LOOT")
	page=clampi(page,0,maxi(0,ceili(float(state.inventory.size())/8.0)-1))
	var left:=r.position.x+30
	var top:=r.position.y+85
	_text("PACK %d/%d  •  DUST %d  /  SHARDS %d  /  SIGILS %d" % [state.inventory.size(),state.CAPACITY,state.dust,state.shards,state.sigils],Vector2(left,top),14,MUTED)
	for i in 8:
		var index:=page*8+i
		var row:=Rect2(left,top+14+i*52,490,46)
		draw_style_box(small_style,row)
		if index<state.inventory.size():
			var item:Dictionary=state.inventory[index]
			var color:Color=ITEMS.COLORS[int(item.rarity)]
			draw_rect(Rect2(row.position+Vector2(6,6),Vector2(5,34)),color)
			_fit_text(item.name,row.position+Vector2(19,28),18,330,color)
			_text(str(item.slot).to_upper(),row.position+Vector2(370,28),12,MUTED)
			ui_targets.append({"rect":row,"action":"select","value":index})
			if selection==index: draw_rect(row,GOLD,false,2)
		else:
			_text("—",row.position+Vector2(20,28),14,MUTED)
	_button(Rect2(left,top+436,90,38),"PREV","previous",null,page>0)
	_text("PAGE %d / %d" % [page+1,maxi(1,ceili(float(state.inventory.size())/8.0))],Vector2(left+112,top+461),14,MUTED)
	_button(Rect2(left+400,top+436,90,38),"NEXT","next",null,(page+1)*8<state.inventory.size())
	var rx:=left+522
	_button(Rect2(rx,top-15,125,39),"LOADOUT","loadout")
	_button(Rect2(rx+136,top-15,125,39),"STATS","stats")
	if stat_view:
		_draw_stats(Vector2(rx,top+53))
	elif selection>=0 and selection<state.inventory.size():
		_draw_item(state.inventory[selection],Vector2(rx,top+52),false)
	elif equipped_slot!="" and state.equipment.has(equipped_slot):
		_draw_item(state.equipment[equipped_slot],Vector2(rx,top+52),true)
	else:
		_text("EQUIPPED",Vector2(rx,top+54),15,GOLD)
		for j in ITEMS.SLOTS.size():
			var slot:String=ITEMS.SLOTS[j]
			var item:Dictionary=state.equipment.get(slot,{})
			var row:=Rect2(rx,top+67+j*43,510,38)
			draw_style_box(small_style,row)
			_text(slot.to_upper(),row.position+Vector2(11,24),12,MUTED)
			_fit_text(item.get("name","—"),row.position+Vector2(105,24),17,383,ITEMS.COLORS[int(item.get("rarity",0))])
			if not item.is_empty(): ui_targets.append({"rect":row,"action":"select_equipped","value":slot})
		_text("Tap equipment to inspect it.",Vector2(rx,top+433),14,MUTED)

func _draw_item(item:Dictionary,start:Vector2,equipped:bool)->void:
	var rx:=start.x
	var y:=start.y
	_fit_text(item.name,start,22,500,ITEMS.COLORS[int(item.rarity)])
	var sides:=ITEMS.counts(item)
	_text("%s  •  ITEM LV %d  •  %d/%d P  %d/%d S" % [ITEMS.LABELS[int(item.rarity)].to_upper(),int(item.level),sides.prefix,ITEMS.LIMITS[int(item.rarity)],sides.suffix,ITEMS.LIMITS[int(item.rarity)]],Vector2(rx,y+23),13,MUTED)
	y+=47
	for key in item.base_stats:
		_fit_text("Base  "+ITEMS.format_stat(key,item.base_stats[key]),Vector2(rx,y),15,500,INK)
		y+=21
	for key in item.implicit:
		_fit_text("Implicit  "+ITEMS.format_stat(key,item.implicit[key]),Vector2(rx,y),15,500,TEAL)
		y+=21
	for side in ["prefix","suffix"]:
		for affix in item.affixes:
			if affix.side!=side: continue
			_fit_text("%s%d  %s" % ["P" if side=="prefix" else "S",affix.tier,ITEMS.format_stat(affix.stat,affix.value)],Vector2(rx,y),15,500,GOLD if side=="prefix" else Color("#9fcfe6"))
			y+=21
	if item.affixes.is_empty():
		_text("No explicit modifiers.",Vector2(rx,y),15,MUTED)
	var button_y:=start.y+283
	if equipped:
		_button(Rect2(rx,button_y,164,42),"UNEQUIP","unequip",ITEMS.SLOTS.find(item.slot),item.slot!="weapon" and state.inventory.size()<state.CAPACITY)
	else:
		_button(Rect2(rx,button_y,162,42),"EQUIP","equip")
		_button(Rect2(rx+174,button_y,162,42),"SALVAGE","salvage")
		_button(Rect2(rx+348,button_y,162,42),"TEMPER  5D","temper",null,state.can_craft(selection,"temper"))
		_button(Rect2(rx,button_y+50,162,42),"INSCRIBE  3D","inscribe",null,state.can_craft(selection,"inscribe"))
		_button(Rect2(rx+174,button_y+50,162,42),"REFINE  1S","refine",null,state.can_craft(selection,"refine"))
		_button(Rect2(rx+348,button_y+50,162,42),"ASCEND  1G","ascend",null,state.can_craft(selection,"ascend"))
		_fit_text("Temper rerolls • Inscribe adds • Refine rolls values • Ascend raises rarity",Vector2(rx,button_y+112),12,510,MUTED)
		_text("D: dust   S: shard   G: sigil",Vector2(rx,button_y+132),12,MUTED)

func _draw_stats(start:Vector2)->void:
	var stats:Dictionary=state.stats()
	_text("CHARACTER STATISTICS",start,16,GOLD)
	var keys:=["max_health","max_focus","power","spell_power","armor","ward","accuracy","evasion","block","crit_chance","crit_multiplier","attack_speed","cast_speed","move_speed","fire_res","frost_res","storm_res","void_res","leech","life_regen","focus_regen","penetration"]
	for i in keys.size():
		var key:String=keys[i]
		var point:=start+Vector2(260*(i%2),31+23*floori(i/2.0))
		_fit_text(STATS.label(key,float(stats[key]),false),point,15,252,INK)
	_text("ESTIMATED DAMAGE / SECOND",start+Vector2(0,303),15,GOLD)
	var ids:=["arc","lance","rime","storm"]
	for i in ids.size():
		var id:String=ids[i]
		var dps:=COMBAT.estimate(id,stats)/COMBAT.cooldown(id,stats)
		_text("%s   %.1f" % [COMBAT.SKILLS[id].name,dps],start+Vector2(260*(i%2),330+24*floori(i/2.0)),15,INK)
	_fit_text("Neutral target, one hit per use; excludes ailments, chains and focus limits.",start+Vector2(0,390),12,510,MUTED)

func _draw_talents()->void:
	var r:=_modal_background("DISCIPLINES   /   %d POINTS" % state.points)
	var origin:=Vector2(size.x/2,r.position.y+115)
	var spacing:=Vector2(315,112)
	var coords:Dictionary={}
	for node in TALENTS.NODES:
		coords[node.id]=origin+Vector2((int(node.col)-1)*spacing.x,int(node.row)*spacing.y)
	for node in TALENTS.NODES:
		for requirement in node.requires:
			draw_line(coords[requirement],coords[node.id],GOLD if node.id in state.allocated else Color("#59605e"),3,true)
	for node in TALENTS.NODES:
		var point:Vector2=coords[node.id]
		var rnode:=Rect2(point-Vector2(142,34),Vector2(284,68))
		var owned:bool=node.id in state.allocated
		var available:=TALENTS.can_allocate(node.id,state.allocated,state.points)
		draw_style_box(small_style,rnode)
		draw_rect(rnode,GOLD if owned else (TEAL if available else Color("#565f61")),false,2)
		_center_text(node.name,point+Vector2(0,-5),20,GOLD if owned else INK)
		_center_text(node.desc,point+Vector2(0,19),14,MUTED)
		if available:
			ui_targets.append({"rect":rnode,"action":"talent","value":node.id})
