extends Control
const KILN=preload("res://scripts/models/kiln.gd")
signal audio_requested
var audio_enabled:=true
var sable_info:Dictionary={}
var map_sable:=Vector2(INF,INF)
var kiln_present:=false
var toast_time:=0.0
signal kiln_requested(index:int,line:int,family:int,item_id:String)
signal anneal_requested(index:int,line:int,item_id:String)
signal exchange_requested(index:int,source:int,target:int,grade:int,item_id:String)
var kiln_remaining:Array=[0,0,0]
var map_kiln:Dictionary={}
var kiln_line:=-1
var kiln_family:=0
var kiln_item_id:=""
const ITEMS = preload("res://scripts/models/items.gd")
const TALENTS = preload("res://scripts/models/talents.gd")
const COMBAT = preload("res://scripts/models/combat.gd")
const STATS = preload("res://scripts/models/stats.gd")
const BOOK=preload("res://scripts/models/skillbook.gd")
const MAPS=preload("res://scripts/models/maps.gd")
const DUNGEONS=preload("res://scripts/models/dungeons.gd")
signal ability_requested(id: String)
signal inventory_action(action: String,index: int)
signal talent_requested(id: String)
signal talent_refund_requested(id:String)
signal skill_bind_requested(index:int,id:String)
signal support_requested(skill:String,support:String)
var skill_slot:=0
var talent_sel:="origin"
signal restart_requested
signal map_requested(tier:int,route:int)
signal home_requested(confirm:bool)
signal teleport_end_requested
signal menu_requested
signal profile_requested(slot:int,reset:bool)
signal oath_requested(action:String,index:int)
signal exalt_requested(skill:String)
var loom_info:Dictionary={}
var fault_info:Dictionary={}
var map_loom:=Vector2(INF,INF)
var map_fault:=Vector2(INF,INF)
var exalt_target:=""
var display_font:Font
var header_font:Font
var oath_info:Dictionary={}
var map_oath:=Vector2(INF,INF)
var map_hunt:Array[Vector2]=[]
var quarry_pos:=Vector2(INF,INF)
var hunt_info:Dictionary={}
var in_hideout:=true
var in_arena:=false
var arena_kind:="bellkeeper"
var area_level:=0
var near_portal:=false
var map_selection:=1
var cache_page:=0
var active_slot:=0
var confirm_slot:=-1
var profile_rows:Array=[]
var menu_return:=""
var loading_message:="Preparing the ruins…"
var compare_mode:=false
var compare_report:Dictionary={}
var compare_page:=0
var talent_group:="all"
var bulk_rarity:=-1
var salvage_item_id:=""
var route_selection:=0
var map_tiles:Dictionary={}
var map_outline:=PackedVector2Array()
var map_fault_paths:Array=[]
var seen_tiles:Dictionary={}
var map_gate:=Vector2(0,-17)
var zone_name:="The Broken Court"
var route_name:="Charted"
var required:=18
var boss_defeated:=false

const INK:=Color("#e8e1d1")
const MUTED:=Color("#aaa89e")
const GOLD:=Color("#d3b17b")
const TEAL:=Color("#81d7ce")
const RED:=Color("#db6e58")
const BG:=Color(0.052,0.057,0.058,0.96)
const BORDER:=Color("#726249")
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
var can_teleport_end:=false
var ui_targets: Array[Dictionary]=[]
# Export-specific feature preserves the existing Android touch layout.
var desktop_controls:=OS.has_feature("desktop_build")
const DESKTOP_KEYS:={"arc":"1","lance":"2","rime":"3","storm":"4","dash":"SPACE","tonic":"Q"}
var skill_centers: Dictionary={}
var skill_radii:={"arc":55.0,"lance":48.0,"dash":43.0,"tonic":39.0,"rime":43.0,"storm":43.0}
var panel_style: StyleBoxFlat
var small_style: StyleBoxFlat
var hit_flash:=0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	display_font=ThemeDB.fallback_font
	var serif:=SystemFont.new()
	serif.font_names=PackedStringArray(["Noto Serif","Droid Serif","Liberation Serif","DejaVu Serif","serif"])
	header_font=serif if serif.get_rids().size()>0 else display_font
	panel_style=_style(BG,BORDER,2)
	small_style=_style(Color("#24292b"),Color("#6e644f"),2)
	get_window().focus_exited.connect(_clear_pointer_input)

func _style(fill:Color,edge:Color,radius:int)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=edge
	s.set_border_width_all(1)
	s.shadow_color=Color(0,0,0,0.35)
	s.shadow_size=2
	s.set_corner_radius_all(radius)
	return s

func note(message:String)->void:
	messages.push_front(message)
	toast_time=3.8
	if messages.size()>3:
		messages.pop_back()

func _process(delta:float)->void:
	_layout_controls()
	hit_flash=maxf(0,hit_flash-delta*3)
	toast_time=maxf(0,toast_time-delta)
	queue_redraw()

func _layout_controls()->void:
	joy_center=Vector2(118,size.y-111)
	if desktop_controls:
		var ids:=["arc","lance","rime","storm","dash","tonic"]
		for i in ids.size():
			skill_centers[ids[i]]=Vector2(size.x/2.0+(i-2.5)*80.0,size.y-57)
			skill_radii[ids[i]]=33.0
	else:
		skill_centers={"arc":Vector2(size.x-97,size.y-107),"lance":Vector2(size.x-228,size.y-100),"dash":Vector2(size.x-150,size.y-224),"tonic":Vector2(size.x-303,size.y-213),"rime":Vector2(size.x-93,size.y-346),"storm":Vector2(size.x-228,size.y-344)}
		skill_radii={"arc":55.0,"lance":48.0,"dash":43.0,"tonic":39.0,"rime":43.0,"storm":43.0}

func _clear_pointer_input()->void:
	finger=-100
	steer=Vector2.ZERO
	held.clear()

func _input(event:InputEvent)->void:
	if desktop_controls and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F11:
		var window:=get_window()
		window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		_clear_pointer_input()
		get_viewport().set_input_as_handled()
		return
	if modal=="loading":
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_I:
			_toggle("bag")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_K:
			_toggle("skills")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_T:
			_toggle("talents")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_M and modal=="":
			menu_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_ESCAPE and modal!="" and modal!="death":
			_close_modal()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.canceled:
			_release(event.index)
			return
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
	if modal in ["death","bulk","single_salvage","return_confirm","loading","menu","reset_slot","auto","exalt_confirm","kiln"]: return
	modal="" if modal==which else which
	if OS.is_debug_build() and modal=="bag": print("GRAVENWAKE_BAG")
	if OS.is_debug_build() and modal=="skills": print("GRAVENWAKE_SKILLBOOK")
	if OS.is_debug_build() and modal=="talents": print("GRAVENWAKE_TREE")
	if OS.is_debug_build() and modal=="oath": print("GRAVENWAKE_OATH_PANEL")
	if OS.is_debug_build() and modal=="maps": print("GRAVENWAKE_MAP_PANEL")
	steer=Vector2.ZERO;finger=-100;held.clear()
	selection=-1
	equipped_slot=""
	stat_view=false
	compare_report.clear()
	compare_mode=false

func _close_modal()->void:
	if modal in ["bulk","single_salvage","auto","kiln"]: modal="bag"
	elif modal=="reset_slot": modal="menu"
	elif modal=="exalt_confirm": modal="skills"
	elif modal=="menu": modal=menu_return
	else: modal=""
	held.clear()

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
	if modal=="loading": return true
	for t in ui_targets:
		if t.rect.has_point(point):
			var action:String=t.action
			match action:
				"bag","talents","skills","oath","maps": _toggle(action)
				"home": home_requested.emit(false)
				"teleport_end": teleport_end_requested.emit()
				"home_confirm": home_requested.emit(true)
				"map_select": map_selection=int(t.value)
				"map_enter": map_requested.emit(map_selection,route_selection)
				"oath_action": oath_requested.emit(str(t.value),-1)
				"oath_claim": oath_requested.emit("claim",int(t.value))
				"cache_prev": cache_page=maxi(0,cache_page-1)
				"cache_next": cache_page+=1
				"close": _close_modal()
				"menu": menu_requested.emit()
				"audio": audio_requested.emit()
				"switch_slot": profile_requested.emit(int(t.value),false)
				"reset_choose": confirm_slot=int(t.value);modal="reset_slot"
				"reset_confirm": profile_requested.emit(confirm_slot,true)
				"auto_menu": modal="auto"
				"kiln_open":
					if in_hideout and selection>=0 and selection<state.inventory.size() and int(state.inventory[selection].rarity) in [1,2,3]:
						kiln_item_id=state.inventory[selection].id
						kiln_line=0 if not state.inventory[selection].affixes.is_empty() else -1
						kiln_family=0
						modal="kiln"
						held.clear()
				"kiln_line": kiln_line=int(t.value)
				"kiln_family": kiln_family=int(t.value)
				"kiln_craft": kiln_requested.emit(selection,kiln_line,kiln_family,kiln_item_id)
				"anneal": anneal_requested.emit(selection,kiln_line,kiln_item_id)
				"kiln_exchange": exchange_requested.emit(selection,int(t.value[0]),kiln_family,int(t.value[1]),kiln_item_id)

				"auto_toggle": inventory_action.emit("auto",int(t.value))
				"compare":
					compare_mode=not compare_mode;compare_page=0;compare_report.clear()
					if OS.is_debug_build() and compare_mode: print("GRAVENWAKE_COMPARE")
				"compare_prev": compare_page=maxi(0,compare_page-1)
				"compare_next": compare_page+=1
				"salvage_choose":
					if selection>=0 and selection<state.inventory.size() and not state.is_locked(state.inventory[selection].id):
						salvage_item_id=state.inventory[selection].id
						modal="single_salvage"
						if OS.is_debug_build(): print("GRAVENWAKE_SALVAGE_CONFIRM")
				"salvage_confirm":
					if selection>=0 and selection<state.inventory.size() and state.inventory[selection].id==salvage_item_id:
						inventory_action.emit("salvage",selection)
					modal="bag";selection=-1;equipped_slot="";compare_report.clear();salvage_item_id=""
				"bulk_choose":
					bulk_rarity=int(t.value);modal="bulk"
				"bulk_confirm":
					inventory_action.emit("bulk",bulk_rarity)
					modal="bag";selection=-1;equipped_slot="";stat_view=false;page=0
				"lock":
					if selection>=0: inventory_action.emit("lock",selection)
				"route_select": route_selection=int(t.value)
				"previous": page=maxi(0,page-1);selection=-1
				"next": page=mini(maxi(0,ceili(float(state.inventory.size())/8.0)-1),page+1);selection=-1
				"select":
					selection=int(t.value);equipped_slot="";stat_view=false;compare_report.clear();compare_page=0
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
						compare_report.clear();compare_page=0
						if action in ["equip","salvage"]: selection=-1
				"talent_select": talent_sel=str(t.value)
				"talent_focus":
					talent_sel=str(t.value)
					talent_group=TALENTS.find(talent_sel).group
				"talent_group":
					talent_group=str(t.value)
					if talent_group!="all" and TALENTS.find(talent_sel).group!=talent_group:
						var nodes:Array=TALENTS.NODES.filter(func(n):return n.group==talent_group)
						var available:Array=nodes.filter(func(n):return TALENTS.can_allocate(n.id,state.allocated,1))
						talent_sel=available[0].id if not available.is_empty() else nodes[0].id
				"talent":talent_requested.emit(str(t.value))
				"refund":talent_refund_requested.emit(str(t.value))
				"skill_slot":skill_slot=int(t.value)
				"skill_bind":skill_bind_requested.emit(skill_slot,str(t.value))
				"support":support_requested.emit(str(state.loadout[skill_slot]),str(t.value))
				"exalt_choose": exalt_target=str(state.loadout[skill_slot]); modal="exalt_confirm"; held.clear()
				"exalt_confirm": exalt_requested.emit(exalt_target)
				"restart":restart_requested.emit()
			return true
	if modal!="":
		return true
	if not desktop_controls and finger==-100 and point.distance_to(joy_center)<=joy_radius*1.6:
		finger=index
		_update_steer(point)
		return true
	if in_hideout: return false
	for id in skill_centers:
		if point.distance_to(skill_centers[id])<=float(skill_radii[id])+9:
			held[index]=id
			ability_requested.emit(id)
			return true
	return false

func _text(value:String,pos:Vector2,sz:int,color:Color=INK)->void:
	draw_string(display_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _center_text(value:String,pos:Vector2,sz:int,color:Color=INK)->void:
	var width:=display_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	_text(value,pos-Vector2(width/2.0,0),sz,color)

func _panel(r:Rect2)->void:
	draw_style_box(panel_style,r)
	if r.size.x>220 and r.size.y>50:
		draw_rect(r.grow(-4),Color("#343732"),false,1)
		for corner in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var at:=r.get_center()+Vector2(corner.x*(r.size.x*0.5-4),corner.y*(r.size.y*0.5-4))
			draw_line(at,at-Vector2(corner.x*13,0),GOLD.darkened(0.30),2)
			draw_line(at,at-Vector2(0,corner.y*13),GOLD.darkened(0.30),2)


func _button(r:Rect2,label:String,action:String,value:Variant=null,enabled:=true)->void:
	draw_style_box(small_style,r)
	if enabled: draw_line(r.position+Vector2(3,3),Vector2(r.end.x-3,r.position.y+3),Color("#9d8763").darkened(0.35),1)
	_center_text(label,r.get_center()+Vector2(0,6),15,INK if enabled else MUTED)
	if enabled:
		ui_targets.append({"rect":r,"action":action,"value":value})

func _bar(r:Rect2,ratio:float,color:Color)->void:
	draw_rect(r,Color("#111416"))
	var width:=r.size.x*clampf(ratio,0,1)
	draw_rect(Rect2(r.position,Vector2(width,r.size.y)),color.darkened(0.18))
	draw_rect(Rect2(r.position,Vector2(width,maxf(1,r.size.y*0.25))),color.lightened(0.08))
	draw_rect(r,Color("#615746"),false,1)

func _draw()->void:
	if not is_instance_valid(panel_style) or state==null or size.x<300:
		return
	ui_targets.clear()
	var w:=size.x
	var h:=size.y
	if modal=="loading":
		_draw_loading()
		return
	_panel(Rect2(18,18,300,155))
	draw_string(header_font,Vector2(33,43),str(state.level),HORIZONTAL_ALIGNMENT_LEFT,-1,24,GOLD)
	var location:="REFUGE" if in_hideout else ("AREA LV %d" % area_level if in_arena else "MAP T%d  /  AREA LV %d" % [state.map_tier,area_level])
	_fit_text(location,Vector2(76,41),12,267,MUTED)
	_bar(Rect2(33,74,210,17),health/max_health,RED)
	_text("%d/%d" % [ceili(health),roundi(max_health)],Vector2(249,88),13)
	_bar(Rect2(33,97,210,13),focus/max_focus,TEAL)
	_text("%d" % ceili(focus),Vector2(249,109),13)
	_bar(Rect2(33,118,267,5),float(state.xp)/state.xp_needed(),GOLD)
	if max_ward>0:
		_bar(Rect2(33,131,210,11),ward/max_ward,Color("#a8c7ed"))
		_text("W %d" % ceili(ward),Vector2(249,141),12)

	if not player_status.is_empty(): _fit_text(player_status,Vector2(33,162),13,266,Color("#e6a578"))

	if hit_flash>0:
		draw_rect(Rect2(1,1,w-2,h-2),Color(0.95,0.18,0.1,hit_flash*0.38),false,8)
	_panel(Rect2(w/2-130,18,260,62))
	var wave:int=oath_info.get("stage",0)
	var remaining:int=oath_info.get("remaining",0)
	var warning:float=oath_info.get("countdown",0)
	var objective_header:="CLEARED  %d / %d" % [total-alive,total]
	if in_hideout: objective_header="HEARTHSTONE REFUGE"
	elif in_arena: objective_header="BLACK RELIQUARY" if arena_kind=="sable" else ("WINTER COURT" if arena_kind=="hart" else (("UNWOVEN VAULT" if arena_kind=="threadless" else "BELFRY")+"  •  %d/3" % (int(oath_info.get("phase",0))+1)))
	elif warning>0: objective_header="VOW %d  •  %.1fs" % [wave,warning]
	elif remaining>0: objective_header="OATH %d  •  %d FOES" % [wave,remaining]
	_center_text(objective_header,Vector2(w/2,42),17,GOLD)
	var objective:="FULL CLEAR" if can_teleport_end else ("RETURN OPEN" if gate_open else ("RETURN OPENS AT %d" % required if boss_defeated else "GUARDIAN + %d REQUIRED" % required))
	if in_hideout: objective="TIER %d / 16 UNLOCKED" % state.map_unlocked
	elif in_arena and arena_kind=="sable": objective="RETURN OPEN" if gate_open else ("BREAK THE WARDS" if int(oath_info.get("seal",0))>0 else "SABLE REGENT")
	elif in_arena: objective="WALK INTO PORTAL" if gate_open else ("AVOID THE FROST" if arena_kind=="hart" else ("BREAK BOTH TETHERS" if arena_kind=="threadless" and int(oath_info.get("seal",0))>0 else ("AVOID VOID STORMS" if arena_kind=="threadless" else ("BREAK BOTH SEALS" if int(oath_info.get("seal",0))>0 else "DEFEAT THE BELLKEEPER"))))
	elif wave>0 and remaining==0 and not oath_info.get("banked",false): objective="OATH READY TO BANK"
	_center_text(objective,Vector2(w/2,64),12,TEAL if gate_open or in_hideout else MUTED)
	_button(Rect2(330,18,85,42),"MENU","menu")
	_button(Rect2(421,18,83,42),"LEAGUES","oath")
	if not in_hideout: _button(Rect2(w-502,18,156,42),"HOME","home")
	_button(Rect2(w-335,18,100,42),"SKILLS","skills")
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
	if toast_time>0 and not messages.is_empty():
		_fit_text(messages[0],Vector2(28,191),14,365,GOLD)
	if desktop_controls:
		_text("WASD / ARROWS  ·  MOVE",Vector2(31,h-25),13,MUTED)
	else:
		draw_circle(joy_center,joy_radius,Color(0.055,0.08,0.11,0.65))
		draw_arc(joy_center,joy_radius,0,TAU,64,Color(0.75,0.69,0.55,0.65),2,true)
		draw_circle(joy_center+steer*46,25,Color(0.79,0.70,0.51,0.65))
	if not in_hideout:
		for id in skill_centers: _draw_skill(id)
	if modal=="":
		if in_hideout:
			_button(Rect2(w/2-143,h-118,286,61),"OPEN WAYGATE","maps")
		else: _draw_context(w,h-88.0 if desktop_controls else h)

	if modal=="bag":
		ui_targets.clear()
		_draw_bag()
	elif modal=="talents":
		ui_targets.clear()
		_draw_talents()
	elif modal=="skills":
		ui_targets.clear()
		_draw_skills()
	elif modal=="kiln":
		ui_targets.clear()
		_draw_kiln()
	elif modal=="bulk":
		ui_targets.clear()
		_draw_bulk()
	elif modal=="single_salvage":
		ui_targets.clear()
		_draw_single_salvage()
	elif modal=="maps":
		ui_targets.clear()
		_draw_maps()
	elif modal=="return_confirm":
		ui_targets.clear()
		_draw_return_confirm()
	elif modal=="oath":
		ui_targets.clear()
		_draw_oath()
	elif modal=="exalt_confirm":
		ui_targets.clear()
		_draw_exalt_confirm()
	elif modal=="auto":
		ui_targets.clear()
		_draw_auto()
	elif modal=="menu":
		ui_targets.clear()
		_draw_menu()
	elif modal=="reset_slot":
		ui_targets.clear()
		_draw_reset()
	elif modal=="death":
		ui_targets.clear()
		draw_rect(Rect2(0,0,w,h),Color(0.02,0.03,0.04,0.78))
		_panel(Rect2(w/2-215,h/2-95,430,190))
		_center_text("FALLEN",Vector2(w/2,h/2-38),33,RED)
		_center_text("Return to the refuge. Gear is retained.",Vector2(w/2,h/2+5),17,MUTED)
		_button(Rect2(w/2-205,h/2+30,195,49),"RETURN HOME","restart")
		_button(Rect2(w/2+10,h/2+30,195,49),"CHARACTERS","menu")

func _draw_context(w:float,h:float)->void:
	var info:=oath_info
	var stage:int=info.get("stage",0)
	var remaining:int=info.get("remaining",0)
	var warning:float=info.get("countdown",0)
	if not in_arena:
		var y:=233.0
		if sable_info.get("present",false):
			_panel(Rect2(w-279,y,253,28))
			_center_text("Procession  "+("✓" if sable_info.get("done",false) else "%d/3" % int(sable_info.get("stage",0))),Vector2(w-152,y+19),13,Color("#d8b184"))
			y+=31
		if kiln_present:
			_panel(Rect2(w-279,y,253,35))
			_text("BLACK KILN",Vector2(w-267,y+14),11,Color("#e1a05c"))
			for family in 3:
				var px:=w-267+family*80
				var left:int=kiln_remaining[family]
				_text(KILN.FAMILIES[family]+" "+("✓" if left==0 else str(left)),Vector2(px,y+29),12,KILN.COLORS[family])
			y+=38
		if hunt_info.get("present",false):
			_panel(Rect2(w-279,y,253,28))
			var hunt_text:="Pale Hunt  %d/3" % int(hunt_info.get("traces",0))
			if hunt_info.get("quarry",false): hunt_text="Quarry revealed"
			elif hunt_info.get("done",false): hunt_text="Quarry slain"
			_center_text(hunt_text,Vector2(w-152,y+19),13,Color("#a5d5e4"))
			y+=31
		if fault_info.get("present",false):
			_panel(Rect2(w-279,y,253,28))
			_center_text("Gravefault sealed" if fault_info.get("done",false) else "Gravefault  %d/3" % int(fault_info.get("stage",0)),Vector2(w-152,y+19),13,Color("#a6c88c"))
		if loom_info.get("active",false):
			_panel(Rect2(w/2-145,h-160,290,41))
			var loom_wave:int=loom_info.get("wave",0)
			var loom_foes:int=loom_info.get("remaining",0)
			var loom_text:="Charging loom" if loom_info.get("near",false) else "Return to loom to charge"
			if loom_foes>0: loom_text="Wave %d / 2 • %d guardians left" % [loom_wave,loom_foes]
			_center_text(loom_text,Vector2(w/2,h-142),14,Color("#d9b8f1"))
			_bar(Rect2(w/2-126,h-134,252,6),float(loom_info.get("progress",0)),Color("#b58cdc"))
		if warning>0:
			_panel(Rect2(w/2-168,h-154,336,55))
			_center_text("VOW %d ARRIVES IN %.1fs" % [stage,warning],Vector2(w/2,h-120),20,GOLD)
		elif loom_info.get("near",false) and not loom_info.get("active",false) and not loom_info.get("done",false):
			if loom_info.get("ready",false):
				_button(Rect2(w/2-202,h-118,196,62),"WEAVE  /  1 THREAD","oath_action","loom_normal")
				_button(Rect2(w/2+6,h-118,196,62),"OVERCHARGE  /  2","oath_action","loom_risk")
			else:
				_panel(Rect2(w/2-204,h-116,408,53))
				_center_text(str(loom_info.get("blocked","Loom unavailable")),Vector2(w/2,h-82),15,MUTED)
		elif stage==0 and info.get("near",false) and not info.get("banked",false) and not loom_info.get("active",false):
			var ready:bool=info.get("safe",false) and info.get("save_ok",false) and state.can_begin_oath()
			if ready: _button(Rect2(w/2-128,h-118,256,62),"RING OATH BELL","oath_action","start")
			else:
				_panel(Rect2(w/2-143,h-112,286,48))
				var msg:="BELL SPENT" if state.oath_attempted==state.expedition else ("CLEAR NEARBY FOES" if not info.get("safe",false) else "CACHE NEEDS SPACE")
				_center_text(msg,Vector2(w/2,h-82),15,MUTED)
		elif stage>0 and remaining==0 and not info.get("banked",false) and not loom_info.get("active",false):
			_button(Rect2(w/2-208,h-118,200,62),"BANK %d SEALS" % state.OATH_SEALS[stage-1],"oath_action","bank")
			_button(Rect2(w/2+8,h-118,200,62),"NEXT VOW","oath_action","escalate",stage<3 and info.get("safe",false))
			_center_text("Bank now or risk the reward on another vow.",Vector2(w/2,h-129),13,GOLD)
	if can_teleport_end and not near_portal:
		_button(Rect2(w/2-139,h-190,278,52),"TELEPORT TO END","teleport_end")
	if near_portal and gate_open:
		_center_text("Walk into portal",Vector2(w/2,h-93),18,TEAL)

func _minimap(center:Vector2)->void:
	draw_circle(center,75,BG)
	draw_arc(center,75,0,TAU,64,BORDER,2,true)
	var scale:=3.1 if not in_hideout and not in_arena else 7.5
	var world_scale:=scale/2.0
	if map_tiles.is_empty():
		draw_rect(Rect2(center-Vector2(56,51),Vector2(112,102)),Color("#37424b"),false,1.5)
	else:
		if not map_outline.is_empty():
			var outline:=PackedVector2Array()
			for at in map_outline: outline.append(center+at*world_scale)
			draw_colored_polygon(outline,Color("#36322b"))
			outline.append(outline[0])
			draw_polyline(outline,Color("#766d5b"),1.5,true)
		for tile in map_tiles:
			var point:=center+Vector2(tile.x,tile.y)*scale
			if map_outline.is_empty():
				draw_rect(Rect2(point-Vector2.ONE*scale*0.46,Vector2.ONE*scale*0.92),Color("#9d9277") if seen_tiles.has(tile) or in_hideout else Color("#36322b"))
			elif seen_tiles.has(tile): draw_circle(point,scale*0.47,Color("#9d9277"))
	for path in map_fault_paths:
		var points:=PackedVector2Array()
		for at in path: points.append(center+Vector2(at.x,at.z)*world_scale)
		if points.size()>1: draw_polyline(points,Color("#97c684"),2.0,true)
	for p in minimap_enemies: draw_circle(center+p*world_scale,2.2,RED)
	for p in minimap_loot: draw_circle(center+p*world_scale,2.6,GOLD)
	draw_circle(center+map_gate*world_scale,4,TEAL if gate_open or in_hideout else MUTED)
	if is_finite(map_sable.x):
		var p:=center+map_sable*world_scale
		draw_arc(p,5.5,0,TAU,20,Color("#e6b075"),2.3,true)
		draw_circle(p,2.5,Color("#e6b075"))
	for family in map_kiln:
		var at:Vector2=map_kiln[family]
		var p:=center+at*world_scale
		draw_colored_polygon(PackedVector2Array([p+Vector2(-5,4),p+Vector2(0,-6),p+Vector2(5,4)]),KILN.COLORS[family])
	if is_finite(map_oath.x) and seen_tiles.has(Vector2i(roundi(map_oath.x/2),roundi(map_oath.y/2))):
		var p:=center+map_oath*world_scale
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(5,0),p+Vector2(0,5),p+Vector2(-5,0)]),GOLD if state.oath_attempted!=state.expedition else MUTED)
	for at in map_hunt:
		if seen_tiles.has(Vector2i(roundi(at.x/2),roundi(at.y/2))):
			var p:=center+at*world_scale
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0)]),Color("#a5d5e4"))
	if is_finite(map_loom.x):
		var p:=center+map_loom*world_scale
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(5,0),p+Vector2(0,5),p+Vector2(-5,0)]),Color("#bd9be2"))
	if is_finite(map_fault.x):
		var p:=center+map_fault*world_scale
		draw_arc(p,5,0,TAU,18,Color("#97c684"),2,true)
	if is_finite(quarry_pos.x): draw_arc(center+quarry_pos*world_scale,6,0,TAU,20,Color("#b9edff"),2.5,true)
	draw_circle(center+minimap_player*world_scale,4.0,Color.WHITE)

func _draw_skill(id:String)->void:
	var p:Vector2=skill_centers[id]
	var r:float=skill_radii[id]
	var actual:String=state.action_skill(id)
	var color:Color={"arc":RED,"lance":GOLD,"dash":TEAL,"tonic":Color("#9fd093"),"rime":Color("#9ad8fb"),"storm":Color("#f0d376"),"barbs":Color("#aac797"),"gloam":Color("#c1a0e3"),"maul":Color("#c1b09a"),"cinder":Color("#df8d59"),"fault":Color("#d1ac86"),"censer":Color("#e6ad74"),"stormglass":Color("#8ccdf7"),"kilnspite":Color("#ffab5b"),"blackhail":Color("#9eb8eb"),"sunshard":Color("#ffb465")}[actual]
	draw_circle(p,r+3,Color("#14191a"))
	draw_circle(p,r,Color("#242b2d"))
	draw_arc(p,r,0,TAU,48,Color("#8a7653"),2.2,true)
	draw_arc(p,r-5,0,TAU,48,color.darkened(0.3),1.5,true)
	if is_held(id): draw_arc(p,r+3,0,TAU,48,color,3.5,true)
	if actual in ["arc","maul"]:
		draw_arc(p,23,-2.3,0.7,24,color,4,true)
		draw_line(p+Vector2(-13,14),p+Vector2(17,-16),color,3,true)
	elif actual=="kilnspite":
		for i in 3:
			var angle:=-0.35+0.35*i
			var tip:=Vector2(19,-17).rotated(angle)
			var tail:=Vector2(-13,15).rotated(angle)
			var side:=Vector2(4,4).rotated(angle)
			draw_colored_polygon(PackedVector2Array([p+tail-side,p+tail+side,p+tip]),color)
			draw_line(p+tail,p+tip,color.lightened(0.60),1.6,true)
	elif actual in ["lance","barbs","gloam"]:
		draw_line(p+Vector2(-20,14),p+Vector2(18,-14),color,5,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(19,-20),p+Vector2(23,-3),p+Vector2(5,-14)]),color)
	elif actual=="dash":
		for offset in [-9,4]:
			draw_polyline(PackedVector2Array([p+Vector2(-17+offset,-11),p+Vector2(-3+offset,0),p+Vector2(-17+offset,11)]),color,3,true)
	elif actual in ["rime","cinder","blackhail"]:
		for i in 6:
			var a:=TAU*i/6
			draw_line(p,p+Vector2(cos(a),sin(a))*22,color,3,true)
		draw_circle(p,4,color)
	elif actual=="fault":
		draw_polyline(PackedVector2Array([p+Vector2(-20,19),p+Vector2(-7,5),p+Vector2(1,7),p+Vector2(0,-5),p+Vector2(19,-21)]),color,4,true)
		draw_line(p+Vector2(0,-5),p+Vector2(-13,-13),color,2,true)
	elif actual=="censer":
		draw_arc(p,19,0,TAU,32,color,3,true)
		draw_arc(p,10,0,TAU,24,color,2,true)
		draw_circle(p,4,color)
	elif actual=="stormglass":
		for i in 3:
			var at:=p+Vector2(cos(TAU*i/3),sin(TAU*i/3))*15
			draw_circle(at,6,color)
			draw_line(p,at,color,2,true)
	elif actual in ["storm","sunshard"]:
		draw_polyline(PackedVector2Array([p+Vector2(4,-23),p+Vector2(-12,0),p+Vector2(5,-2),p+Vector2(-5,23)]),color,5,true)
	elif actual=="tonic":
		draw_rect(Rect2(p-Vector2(9,16),Vector2(18,26)),color)
		draw_rect(Rect2(p-Vector2(5,21),Vector2(10,5)),INK)
		_center_text(str(tonics),p+Vector2(0,29),14)
	var short:String=BOOK.active_def(actual).get("short","STEP" if actual=="dash" else "TONIC")
	_center_text(short,p+Vector2(0,r+15),12,INK)
	if desktop_controls:
		_center_text(DESKTOP_KEYS[id],p+Vector2(0,-r-7),13,GOLD)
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
	draw_string(header_font,r.position+Vector2(30,43),title,HORIZONTAL_ALIGNMENT_LEFT,-1,28,GOLD)
	draw_line(r.position+Vector2(30,54),Vector2(r.end.x-122,r.position.y+54),BORDER,1)
	_button(Rect2(r.end.x-101,r.position.y+20,80,40),"CLOSE","close")
	return r

func _fit_text(value:String,pos:Vector2,sz:int,width:float,color:Color=INK)->void:
	var font:=display_font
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
			_fit_text(item.name,row.position+Vector2(19,28),18,315 if selection==index else 330,color)
			if selection==index:
				var locked:bool=state.is_locked(item.id)
				var salvage_rect:=Rect2(row.end.x-140,row.position.y+5,134,36)
				_button(salvage_rect,"LOCKED" if locked else "SALVAGE…","salvage_choose",null,not locked)
				draw_rect(salvage_rect,GOLD if locked else RED,false,1.5)
				draw_rect(row,GOLD,false,2)
			else:
				_text(("LOCK • " if state.is_locked(item.id) else "")+str(item.slot).to_upper(),row.position+Vector2(365,28),11,GOLD if state.is_locked(item.id) else MUTED)
			ui_targets.append({"rect":row,"action":"select","value":index})
		else:
			_text("—",row.position+Vector2(20,28),14,MUTED)
	_button(Rect2(left,top+432,90,32),"PREV","previous",null,page>0)
	_text("PAGE %d / %d" % [page+1,maxi(1,ceili(float(state.inventory.size())/8.0))],Vector2(left+112,top+454),14,MUTED)
	_button(Rect2(left+400,top+432,90,32),"NEXT","next",null,(page+1)*8<state.inventory.size())
	_button(Rect2(left+259,top+432,130,32),"AUTO "+("OFF" if state.auto_salvage.is_empty() else str(state.auto_salvage.size())+" ON"),"auto_menu")
	for r_index in 4:
		var summary:Dictionary=state.bulk_summary(r_index)
		var button:=Rect2(left+r_index*123,top+483,119,42)
		_button(button,"%s %d" % [ITEMS.LABELS[r_index],summary.count],"bulk_choose",r_index,summary.count>0)
		draw_rect(Rect2(button.position+Vector2(8,7),Vector2(3,28)),ITEMS.COLORS[r_index])
	_text("BULK SALVAGE — EXACT RARITY",Vector2(left,top+476),11,MUTED)
	var rx:=left+522
	_button(Rect2(rx,top-15,125,39),"LOADOUT","loadout")
	_button(Rect2(rx+136,top-15,125,39),"STATS","stats")
	if stat_view:
		_draw_stats(Vector2(rx,top+53))
	elif selection>=0 and selection<state.inventory.size():
		var protected:bool=state.is_locked(state.inventory[selection].id)
		_button(Rect2(rx+275,top-15,115,39),"UNLOCK" if protected else "LOCK","lock")
		_button(Rect2(rx+400,top-15,110,39),"ROLLS" if compare_mode else "COMPARE","compare")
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
	_text("UNIQUE  •  iLvl %d  •  FIXED, CANNOT CRAFT" % int(item.level) if int(item.rarity)==4 else "%s  •  iLvl %d (max T%d)  •  %d/%d P  %d/%d S" % [ITEMS.LABELS[int(item.rarity)].to_upper(),int(item.level),ITEMS.display_tier(ITEMS.max_tier(int(item.level))),sides.prefix,ITEMS.LIMITS[int(item.rarity)],sides.suffix,ITEMS.LIMITS[int(item.rarity)]],Vector2(rx,y+23),13,MUTED)
	if compare_mode and not equipped:
		_draw_comparison(item,start+Vector2(0,43))
	else:
		_draw_rolls(item,Vector2(rx,y+47))
	var button_y:=start.y+283
	if equipped:
		_button(Rect2(rx,button_y,164,42),"UNEQUIP","unequip",ITEMS.SLOTS.find(item.slot),item.slot!="weapon" and state.inventory.size()<state.CAPACITY)
	else:
		_button(Rect2(rx,button_y,336,42),"EQUIP","equip")
		_button(Rect2(rx+348,button_y,162,42),"TEMPER  5D","temper",null,state.can_craft(selection,"temper"))
		_button(Rect2(rx,button_y+50,162,42),"INSCRIBE  3D","inscribe",null,state.can_craft(selection,"inscribe"))
		_button(Rect2(rx+174,button_y+50,162,42),"REFINE  1S","refine",null,state.can_craft(selection,"refine"))
		_button(Rect2(rx+348,button_y+50,162,42),"ASCEND  1G","ascend",null,state.can_craft(selection,"ascend"))
		_button(Rect2(rx,button_y+100,336,38),"BLACK KILN  ·  RECAST A LINE","kiln_open",null,in_hideout and int(item.rarity) in [1,2,3])
		_text("D: dust  S: shard  G: sigil",Vector2(rx+350,button_y+123),11,MUTED)
		if not in_hideout: _text("Kiln available in refuge.",Vector2(rx,button_y+151),12,MUTED)

func _draw_kiln()->void:
	var r:=_modal_background("BLACK KILN")
	if selection<0 or selection>=state.inventory.size() or state.inventory[selection].id!=kiln_item_id: return
	var item:Dictionary=state.inventory[selection]
	var x:=r.position.x+30
	var y:=r.position.y+88
	var rx:=x+540
	_fit_text(item.name,Vector2(x,y),24,500,ITEMS.COLORS[item.rarity])
	_text("iLvl %d  ·  max T%d  ·  choose one modifier or vacant slot" % [item.level,ITEMS.display_tier(ITEMS.max_tier(item.level))],Vector2(x,y+26),13,MUTED)
	var lines:Array=[]
	for i in item.affixes.size(): lines.append(i)
	var counts:=ITEMS.counts(item)
	for side in ["prefix","suffix"]:
		if counts[side]<ITEMS.LIMITS[item.rarity]: lines.append(-1 if side=="prefix" else -2)
	if kiln_line not in lines and not lines.is_empty(): kiln_line=lines[0]
	for i in lines.size():
		var index:int=lines[i]
		var rect:=Rect2(x,y+42+i*46,510,42)
		var label:="Vacant prefix" if index==-1 else "Vacant suffix"
		if index>=0:
			var affix:Dictionary=item.affixes[index]
			label=("%s T%d  " % ["P" if affix.side=="prefix" else "S",ITEMS.display_tier(affix.tier)])+ITEMS.format_stat(affix.stat,affix.value)
		draw_style_box(small_style,rect)
		_fit_text(label,rect.position+Vector2(12,26),16,485,GOLD if index==kiln_line else INK)
		if index==kiln_line: draw_rect(rect,GOLD,false,2)
		ui_targets.append({"rect":rect,"action":"kiln_line","value":index})
	var ready:bool=in_hideout and oath_info.get("save_ok",false)
	var anneal:=ITEMS.anneal_cost(item,kiln_line)
	_text("ANNEAL SELECTED AFFIX",Vector2(x,y+350),17,GOLD)
	_text("Sigils %d  ·  Shards %d" % [state.sigils,state.shards],Vector2(x,y+374),14,MUTED)
	var anneal_label:="Select an affix below its tier cap"
	if not anneal.is_empty():
		anneal_label="T%d → T%d  ·  %d sigils / %d shards" % [ITEMS.display_tier(anneal.tier-1),ITEMS.display_tier(anneal.tier),anneal.sigils,anneal.shards]
	_button(Rect2(x,y+389,510,48),anneal_label,"anneal",null,ready and state.can_anneal(selection,kiln_line))
	_fit_text("Same affix, one tier stronger. Other lines untouched.",Vector2(x,y+458),12,510,MUTED)
	_text("Choose a mark family",Vector2(rx,y),22,GOLD)
	var cost:=KILN.cost(item.level)
	var grade:=KILN.required_heat(item.level)
	_text("Heat: %s or hotter · %d marks per recast" % [KILN.HEATS[grade],cost],Vector2(rx,y+24),14,MUTED)
	for family in 3:
		var rect:=Rect2(rx,y+42+family*65,500,60)
		draw_style_box(small_style,rect)
		_text(KILN.FAMILIES[family],rect.position+Vector2(12,25),20,KILN.COLORS[family])
		var wallet:Array=state.kiln_marks[family]
		_text("Ash %d  ·  Iron %d  ·  Obsidian %d" % wallet,rect.position+Vector2(12,47),13,MUTED)
		var available:=KILN.available(state.kiln_marks,family,item.level)
		_text("%d usable" % available,rect.position+Vector2(379,28),14,GOLD if available>=cost else MUTED)
		if kiln_family==family: draw_rect(rect,KILN.COLORS[family],false,2)
		ui_targets.append({"rect":rect,"action":"kiln_family","value":family})
	var pool:=ITEMS.kiln_pool(item,kiln_line,kiln_family)
	_text("%d favored modifiers  •  75%% family" % pool.size(),Vector2(rx,y+255),16,GOLD)
	for i in mini(pool.size(),2):
		var def:Dictionary=pool[i]
		_fit_text("• "+ITEMS.STAT_LABELS[def.stat],Vector2(rx,y+278+i*19),13,485,INK)
	if pool.size()>2: _text("…and %d others" % (pool.size()-2),Vector2(rx,y+315),12,MUTED)
	var exchange_row:=0
	for source in 3:
		if source==kiln_family: continue
		var exchange_grade:=KILN.exchange_heat(state.kiln_marks,source,item.level)
		var label:="2 %s → 1 %s" % [KILN.FAMILIES[source],KILN.FAMILIES[kiln_family]]
		if exchange_grade>=0: label+=" (%s)" % KILN.HEATS[exchange_grade]
		_button(Rect2(rx+exchange_row*255,y+333,245,44),label,"kiln_exchange",[source,exchange_grade],ready and exchange_grade>=0)
		exchange_row+=1
	_button(Rect2(rx,y+389,500,48),"RECAST  ·  %d %s MARKS" % [cost,KILN.FAMILIES[kiln_family]],"kiln_craft",null,in_hideout and oath_info.get("save_ok",false) and state.can_kiln(selection,kiln_line,kiln_family))
	_fit_text("25% off-family if available; tier and value remain random.",Vector2(rx,y+458),12,500,MUTED)

func _draw_rolls(item:Dictionary,start:Vector2)->void:
	var rx:=start.x
	var y:=start.y
	for key in item.base_stats:
		_fit_text("Base  "+ITEMS.format_stat(key,item.base_stats[key]),Vector2(rx,y),15,500,INK)
		y+=21
	for key in item.implicit:
		_fit_text("Implicit  "+ITEMS.format_stat(key,item.implicit[key]),Vector2(rx,y),15,500,TEAL)
		y+=21
	for side in ["prefix","suffix"]:
		for affix in item.affixes:
			if affix.side!=side: continue
			var roll:=ITEMS.roll_info(affix)
			_fit_text("%s T%d  +%s %s" % ["P" if side=="prefix" else "S",ITEMS.display_tier(int(affix.tier)),roll.current,ITEMS.STAT_LABELS[affix.stat]],Vector2(rx,y),14,318,GOLD if side=="prefix" else Color("#9fcfe6"))
			_fit_text("FIXED" if roll.fixed else roll.range,Vector2(rx+319,y),12,135,MUTED)
			_bar(Rect2(rx+457,y-10,51,6),float(roll.quality),TEAL if not roll.fixed else GOLD)
			y+=21
	if item.affixes.is_empty():
		_text("No explicit modifiers.",Vector2(rx,y),15,MUTED)

func _delta_color(value:float)->Color:
	return TEAL if value>0.0001 else (RED if value< -0.0001 else MUTED)

func _draw_comparison(item:Dictionary,start:Vector2)->void:
	if compare_report.is_empty(): compare_report=state.compare_item(item)
	if compare_report.is_empty(): return
	var rx:=start.x
	var y:=start.y
	var current:Dictionary=compare_report.equipped
	_fit_text("Replace: "+str(current.get("name","empty "+str(item.slot)+" slot")),start,13,510,GOLD)
	_text("ONE-TARGET DPS",Vector2(rx,y+22),12,MUTED)
	_text("NOW",Vector2(rx+236,y+22),11,MUTED)
	_text("IF EQUIPPED",Vector2(rx+320,y+22),11,MUTED)
	_text("CHANGE",Vector2(rx+425,y+22),11,MUTED)
	for i in compare_report.skills.size():
		var row:Dictionary=compare_report.skills[i]
		var pos:=Vector2(rx,y+41+i*18)
		_fit_text(COMBAT.SKILLS[row.id].name,pos,13,228)
		_text("%.1f" % row.before,pos+Vector2(237,0),13)
		_text("%.1f" % row.after,pos+Vector2(320,0),13)
		_text("%+.1f" % row.delta,pos+Vector2(425,0),13,_delta_color(row.delta))
	var changes:Array=compare_report.changes
	var pages:=maxi(1,ceili(float(changes.size())/5.0))
	compare_page=clampi(compare_page,0,pages-1)
	_text("CHANGED CHARACTER STATS",Vector2(rx,y+116),12,GOLD)
	if changes.is_empty(): _text("No stat changes",Vector2(rx,y+143),13,MUTED)
	for i in range(compare_page*5,mini(changes.size(),compare_page*5+5)):
		var row:Dictionary=changes[i]
		var pos:=Vector2(rx,y+139+(i-compare_page*5)*17)
		_fit_text(STATS.LABELS[row.key],pos,12,225)
		var factor:=100.0 if row.key in STATS.RATIOS else 1.0
		var suffix:="%" if row.key in STATS.RATIOS else ""
		_text("%.1f%s" % [float(row.before)*factor,suffix],pos+Vector2(236,0),12)
		_text("%.1f%s" % [float(row.after)*factor,suffix],pos+Vector2(320,0),12)
		_text("%+.1f%s" % [float(row.delta)*factor,suffix],pos+Vector2(425,0),12,_delta_color(row.delta))
	if pages>1:
		_button(Rect2(rx+299,y+96,56,29),"<","compare_prev",null,compare_page>0)
		_text("%d/%d" % [compare_page+1,pages],Vector2(rx+375,y+116),12,MUTED)
		_button(Rect2(rx+434,y+96,56,29),">","compare_next",null,compare_page<pages-1)
	_fit_text("DPS: first hit, neutral target; excludes focus limits, chains and ailments.",Vector2(rx,y+226),11,510,MUTED)

func _draw_stats(start:Vector2)->void:
	var stats:Dictionary=state.stats()
	_text("CHARACTER STATISTICS",start,16,GOLD)
	var keys:=["max_health","max_focus","power","spell_power","armor","ward","accuracy","evasion","block","crit_chance","crit_multiplier","attack_speed","cast_speed","move_speed","fire_res","frost_res","storm_res","void_res","leech","life_regen","focus_regen","penetration","projectile_speed_inc","duration_inc","projectile_count","pierce_count","chain_count","spell_crit_chance"]
	for i in keys.size():
		var key:String=keys[i]
		var point:=start+Vector2(260*(i%2),31+20*floori(i/2.0))
		_fit_text(STATS.label(key,float(stats[key]),false),point,15,252,INK)
	_text("ESTIMATED DAMAGE / SECOND",start+Vector2(0,327),15,GOLD)
	var ids:Array=state.loadout
	for i in ids.size():
		var id:String=ids[i]
		var plan:Dictionary=state.skill_profile(id,stats)
		var dps:=COMBAT.estimate_plan(plan)/float(plan.cooldown)
		_text("%s   %.1f" % [COMBAT.SKILLS[id].name,dps],start+Vector2(260*(i%2),350+22*floori(i/2.0)),15,INK)
	_fit_text("Neutral target, one hit per use; excludes ailments, chains and focus limits.",start+Vector2(0,404),12,510,MUTED)

func _draw_skills()->void:
	var r:=_modal_background("GRIMOIRE & SUPPORT LINKS")
	var x:=r.position.x+30
	var y:=r.position.y+76
	var width:=r.size.x-60
	var slot_width:float=(width-27)/4.0
	for i in 4:
		var id:String=state.loadout[i]
		var slot:=Rect2(x+i*(slot_width+9),y,slot_width,48)
		_button(slot,"%d  %s" % [i+1,COMBAT.SKILLS[id].name],"skill_slot",i)
		if skill_slot==i: draw_rect(slot,GOLD,false,2)
	y+=75
	_text("LEARNED DISCIPLINES",Vector2(x,y),15,GOLD)
	_text("TAP TO ASSIGN / SWAP",Vector2(x+240,y),12,MUTED)
	for i in BOOK.ACTIVE.size():
		var def:Dictionary=BOOK.ACTIVE[i]
		var id:String=def.id
		var owned:bool=BOOK.learned(id,state.level)
		var row:=Rect2(x,y+15+i*33,440,31)
		draw_style_box(small_style,row)
		_fit_text(COMBAT.SKILLS[id].name,row.position+Vector2(12,19),17,268,INK if owned else MUTED)
		_fit_text(def.desc,row.position+Vector2(12,29),11,300,MUTED)
		_text("RANK %d" % state.skill_rank(id) if owned else "LEVEL %d" % def.level,row.position+Vector2(349,25),12,GOLD if owned else MUTED)
		if id==state.loadout[skill_slot]: draw_rect(row,GOLD,false,2)
		if owned: ui_targets.append({"rect":row,"action":"skill_bind","value":id})
	var rx:=x+465
	var skill:String=state.loadout[skill_slot]
	var rank:int=state.skill_rank(skill)
	var plan:Dictionary=state.skill_profile(skill)
	var linked:Array=state.skill_links(skill)
	var cap:int=state.socket_count(skill)
	_fit_text(COMBAT.SKILLS[skill].name+"  /  RANK "+str(plan.rank),Vector2(rx,y),22,570,GOLD)
	_bar(Rect2(rx,y+12,250,7),1.0 if rank==10 else float(state.skill_xp(skill))/BOOK.rank_needed(rank),GOLD)
	_text("MAX" if rank==10 else "%d/%d XP" % [state.skill_xp(skill),BOOK.rank_needed(rank)],Vector2(rx+260,y+20),11,MUTED)
	_text("Mastery %d/10   +%d bonus   Links %d/%d" % [rank,plan.rank-rank,linked.size(),cap],Vector2(rx,y+36),14,MUTED)
	_text("Focus %.1f  •  Cooldown %.2fs  •  Avg. hit %.1f" % [plan.cost,plan.cooldown,COMBAT.estimate_plan(plan)],Vector2(rx,y+57),15,INK)
	if skill in ["storm","sunshard"]:
		_text("Targets %d  •  Hop damage %.0f%%  •  Range %.1f" % [int(plan.chain)+1,float(plan.hop_factor)*100.0,plan.range],Vector2(rx,y+79),14,MUTED)
	elif skill=="fault":
		_text("Reach %.1f   •   Width %.1f   •   Up to 8 targets" % [plan.range,float(plan.wave_width)*2],Vector2(rx,y+79),14,MUTED)
	elif skill=="stormglass":
		_text("Motes %d  •  Speed %.1f  •  Life %.1fs  •  Pierce %d  •  Chain %d" % [plan.projectiles,plan.velocity,plan.duration,plan.pierce+1,plan.chain],Vector2(rx,y+79),13,MUTED)
	elif skill in ["censer","blackhail"]:
		_text("%d pulses   •   Radius %.1f   •   %.2fs interval" % [plan.pulses,plan.field_radius,plan.pulse_interval],Vector2(rx,y+79),14,MUTED)
	else:
		_text("Shots %d  /  Pierce %d  /  Chain %d  /  Range %.1f" % [plan.projectiles,plan.pierce,plan.chain,plan.range],Vector2(rx,y+79),14,MUTED)
	_text("SUPPORTS — TAP TO LINK / UNLINK",Vector2(rx,y+107),14,GOLD)
	for i in BOOK.SUPPORTS.size():
		var support:Dictionary=BOOK.SUPPORTS[i]
		var col:=i%2
		var row:=floori(i/2.0)
		var rect:=Rect2(rx+col*285,y+118+row*34,275,32)
		var owned:bool=int(support.level)<=state.level
		var eligible:bool=BOOK.eligible(skill,support.id,state.level)
		var linked_here:bool=support.id in linked
		draw_style_box(small_style,rect)
		var color:=GOLD if linked_here else (INK if eligible else MUTED)
		_text(support.name,rect.position+Vector2(9,17),15,color)
		_fit_text(support.desc,rect.position+Vector2(9,29),11,255,color)
		if not owned: _text("LV "+str(support.level),rect.position+Vector2(223,17),11,MUTED)
		elif not eligible: _text("—",rect.position+Vector2(249,17),13,MUTED)
		if linked_here: draw_rect(rect,GOLD,false,2)
		if eligible and (linked_here or linked.size()<cap): ui_targets.append({"rect":rect,"action":"support","value":support.id})
	_fit_text("Fourth link: clear T16, mastery 8, defeat Threadless twice.",Vector2(rx,y+438),12,360,MUTED)
	_text("Binding Pages from Threadless: %d / 2" % state.sigil_pages,Vector2(rx,y+457),12,GOLD)
	if state.exalted_skill!="":
		_fit_text("Bound: "+COMBAT.SKILLS[state.exalted_skill].name,Vector2(rx+260,y+457),12,250,TEAL)
	else:
		_button(Rect2(rx+366,y+427,194,36),"BIND FOURTH LINK","exalt_choose",null,in_hideout and state.can_exalt(skill))

func _draw_exalt_confirm()->void:
	var r:=_modal_background("BIND THE FOURTH LINK")
	var x:=r.get_center().x
	_center_text(COMBAT.SKILLS[exalt_target].name,Vector2(x,220),29,GOLD)
	_center_text("Spend two Binding Pages to open a permanent fourth support socket.",Vector2(x,286),17,INK)
	_center_text("Only one skill per character can ever receive this distinction.",Vector2(x,321),17,RED)
	_button(Rect2(x-260,435,240,55),"CANCEL","close")
	_button(Rect2(x+20,435,240,55),"INSCRIBE","exalt_confirm",null,in_hideout and state.can_exalt(exalt_target))

# All disciplines use one real graph; the overview is a miniature of every
# connected node, not a second decorative tree. Selecting a miniature jumps
# to that exact talent. Focus view exposes the modifiers without extra taps.
func _draw_talents()->void:
	var r:=_modal_background("PASSIVES     %d POINTS" % state.points)
	var groups:=["iron","veil","trail","elements","weave","occult"]
	var titles:Dictionary={"iron":"Martial","veil":"Caster","trail":"Mobility","elements":"Elements","weave":"Projectiles","occult":"Occult"}
	var colors:Dictionary={"core":GOLD,"iron":Color("#d3a17a"),"veil":Color("#a6bcde"),"trail":Color("#b0c998"),"elements":Color("#e2a992"),"weave":Color("#92c3e0"),"occult":Color("#d2b2e7")}
	var tab_width:=(r.size.x-52.0)/8.0
	var tabs:=["all"]+groups
	for i in tabs.size():
		var group:String=tabs[i]
		var rect:=Rect2(r.position.x+24+i*tab_width,r.position.y+65,tab_width-5,41)
		_button(rect,"OVERVIEW" if group=="all" else titles[group].to_upper(),"talent_group",group)
		if talent_group==group: draw_rect(rect,GOLD,false,2)
	_button(Rect2(r.position.x+24+7*tab_width,r.position.y+65,tab_width-5,41),"RESOLVE","talent_select","origin")
	var bottom:=r.end.y-83
	if talent_group=="all":
		# A compact, accurate graph of all six disciplines. Each panel is also
		# a large touch target; each tiny node can be inspected directly.
		var panel_w:=(r.size.x-66.0)/3.0
		var panel_h:=(bottom-(r.position.y+116)-10.0)/2.0
		for i in groups.size():
			var group:String=groups[i]
			var area:=Rect2(r.position.x+23+(i%3)*(panel_w+10),r.position.y+116+floori(float(i)/3)*(panel_h+10),panel_w,panel_h)
			_panel(area)
			var hue:Color=colors[group]
			var nodes:Array=TALENTS.NODES.filter(func(n):return n.group==group)
			var owned:int=nodes.filter(func(n):return n.id in state.allocated).size()
			_text(titles[group],area.position+Vector2(11,19),15,hue)
			_text("%d/%d" % [owned,nodes.size()],Vector2(area.end.x-56,area.position.y+19),13,MUTED)
			var positions:Dictionary={}
			for node in nodes:
				var lane:int=int(node.col)%3
				positions[node.id]=Vector2(area.position.x+(lane+0.5)*panel_w/3,area.position.y+32+(float(node.row)-1.0)*(panel_h-45)/8)
			for node in nodes:
				var p:Vector2=positions[node.id]
				for req in node.requires+node.any:
					if positions.has(req):
						draw_line(positions[req],p,GOLD if node.id in state.allocated and req in state.allocated else Color("#514c42"),1.6,true)
			for node in nodes:
				var p:Vector2=positions[node.id]
				var allocated:bool=node.id in state.allocated
				var available:bool=TALENTS.can_allocate(node.id,state.allocated,1)
				var tone:Color=GOLD if allocated else (hue if available else Color("#6a6760"))
				draw_circle(p,6.0 if node.major else 4.0,tone.darkened(0.42))
				draw_arc(p,6.0 if node.major else 4.0,0,TAU,14,tone,1.2,true)
				if allocated: draw_circle(p,2.4,GOLD)
				if node.id==talent_sel: draw_arc(p,9,0,TAU,20,TEAL,2,true)
				ui_targets.append({"rect":Rect2(p-Vector2(14,8),Vector2(28,16)),"action":"talent_focus","value":node.id})
			# The full card always opens a discipline.
			ui_targets.append({"rect":area,"action":"talent_group","value":group})
	else:
		var nodes:Array=TALENTS.NODES.filter(func(n):return n.group==talent_group)
		var hue:Color=colors[talent_group]
		var card_w:=(r.size.x-88.0)/3.0
		var coords:Dictionary={}
		var top:=r.position.y+184
		var row_h:=(bottom-top-18)/7.0
		var x0:=r.position.x+24
		for i in 3:
			var x:=x0+i*(card_w+20)
			_text(str(TALENTS.GROUPS[talent_group][i]).to_upper(),Vector2(x+34,top-30),15,hue)
			# The three roots link back to the common Resolve node.
			draw_line(Vector2(x+16,top-21),Vector2(x+16,top),GOLD if "origin" in state.allocated else BORDER,2,true)
		for node in nodes:
			var lane:int=int(node.col)%3
			coords[node.id]=Vector2(x0+lane*(card_w+20)+16,top+(float(node.row)-1.0)*row_h)
		for node in nodes:
			var p:Vector2=coords[node.id]
			for req in node.requires+node.any:
				if not coords.has(req): continue
				var q:Vector2=coords[req]
				var both:bool=node.id in state.allocated and req in state.allocated
				var tone:Color=GOLD if both else (hue.darkened(0.10) if node.id==talent_sel or req==talent_sel else Color("#544b40"))
				if absf(q.x-p.x)<1: draw_line(q,p,tone,3 if both else 1.6,true)
				else:
					# Route lateral prerequisite through the gutter between rows.
					var mid_y:=(p.y+q.y)*0.5
					draw_polyline(PackedVector2Array([q,Vector2(q.x,mid_y),Vector2(p.x,mid_y),p]),tone,2.5 if both else 1.5,true)
		for node in nodes:
			var p:Vector2=coords[node.id]
			var allocated:bool=node.id in state.allocated
			var available:bool=TALENTS.can_allocate(node.id,state.allocated,1)
			var tone:Color=GOLD if allocated else (hue if available else Color("#77726a"))
			var card:=Rect2(p-Vector2(15,20),Vector2(card_w,40))
			draw_rect(card,Color("#302b20") if allocated else (Color("#202923") if available else Color("#1b1e1f")))
			if node.id==talent_sel: draw_rect(card,TEAL,false,2)
			elif available: draw_rect(card,tone.darkened(0.38),false,1)
			draw_circle(p,11,tone.darkened(0.6))
			draw_arc(p,11,0,TAU,26,tone,2 if allocated or node.major else 1.2,true)
			if node.major:
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(5,0),p+Vector2(0,6),p+Vector2(-5,0)]),tone)
			else: draw_circle(p,4,tone)
			_fit_text(node.name,p+Vector2(22,-3),16,card_w-46,INK if available or allocated else MUTED)
			_fit_text(node.desc,p+Vector2(22,13),12,card_w-46,tone if available or allocated else MUTED)
			ui_targets.append({"rect":card,"action":"talent_select","value":node.id})
	var selected:=TALENTS.find(talent_sel)
	if selected.is_empty(): selected=TALENTS.find("origin")
	var y:=r.end.y-76
	_panel(Rect2(r.position.x+22,y-5,r.size.x-44,69))
	var x:=r.position.x+40
	_fit_text(selected.name+"  ·  "+selected.desc,Vector2(x,y+19),17,r.size.x-414,GOLD)
	var status:="Allocated" if selected.id in state.allocated else ("Available" if TALENTS.can_allocate(selected.id,state.allocated,state.points) else ("Need a point" if TALENTS.can_allocate(selected.id,state.allocated,1) else "Requires"))
	var missing:Array[String]=[]
	for req in selected.requires:
		if req not in state.allocated: missing.append(TALENTS.find(req).name)
	if not selected.any.is_empty() and not selected.any.any(func(req):return req in state.allocated):
		var options:Array[String]=[]
		for req in selected.any: options.append(TALENTS.find(req).name)
		missing.append(" or ".join(options))
	if not missing.is_empty(): status+=": "+", ".join(missing)
	_fit_text(status,Vector2(x,y+42),15,r.size.x-414,TEAL if selected.id in state.allocated or TALENTS.can_allocate(selected.id,state.allocated,state.points) else MUTED)
	_button(Rect2(r.end.x-342,y+11,154,42),"REFUND 1D","refund",selected.id,state.dust>=1 and TALENTS.can_refund(selected.id,state.allocated))
	_button(Rect2(r.end.x-176,y+11,154,42),"ALLOCATE","talent",selected.id,TALENTS.can_allocate(selected.id,state.allocated,state.points))

func _draw_oath()->void:
	var r:=_modal_background("LEAGUES & PINNACLES")
	var x:=r.position.x+30
	var y:=r.position.y+84
	var save_ok:bool=oath_info.get("save_ok",false)
	var left:=Rect2(x,y,505,500)
	_panel(left)
	var rows:=[
		["Sable Procession",Color("#d8b184"),"%d seals  /  %d wins" % [state.sable_marks,state.sable_boss_wins],"BLACK RELIQUARY  ·  4 SEALS","sable",state.can_begin_sable()],
		["Sepulchral Loom",Color("#c9a9ec"),"%d threads  /  %d pages" % [state.loom_threads,state.sigil_pages],"UNWOVEN VAULT  ·  6 THREADS","threadless",state.can_begin_threadless()],
		["Bellkeeper’s Oath",GOLD,"%d seals  /  %d wins" % [state.oath_seals,state.pinnacle_wins],"BELFRY  ·  18 SEALS","enter",state.can_begin_pinnacle()],
		["Pale Hunt",Color("#a5d5e4"),"%d marks  /  %d wins" % [state.hunt_marks,state.hart_wins],"WINTER COURT  ·  4 MARKS","hart",state.can_begin_hart()]
	]
	for i in rows.size():
		var row:Array=rows[i];var yy:=y+i*109
		_text(row[0],Vector2(x+17,yy+24),19,row[1])
		_fit_text(row[2],Vector2(x+17,yy+45),14,470,MUTED)
		_button(Rect2(x+17,yy+51,471,40),row[3],"oath_action",row[4],in_hideout and save_ok and row[5])
		draw_line(Vector2(x+17,yy+103),Vector2(x+488,yy+103),BORDER)
	_fit_text("Gravefault  %d sealed  ·  Kiln  %d cleared" % [state.fault_wins,state.kiln_clears],Vector2(x+17,y+468),14,470,MUTED)
	var rx:=x+525
	_panel(Rect2(rx,y,535,500))
	_text("LEAGUE CACHE  %d / %d" % [state.oath_cache.size(),state.CACHE_CAPACITY],Vector2(rx+16,y+31),22,GOLD)
	_text("Bag space: %d  •  Bypasses auto-salvage" % (state.CAPACITY-state.inventory.size()),Vector2(rx+16,y+57),13,MUTED)
	cache_page=clampi(cache_page,0,maxi(0,ceili(float(state.oath_cache.size())/8)-1))
	_button(Rect2(rx+244,y+73,181,32),"CLAIM ALL","oath_action","claim_all",save_ok and not state.oath_cache.is_empty() and state.inventory.size()<state.CAPACITY)
	_button(Rect2(rx+432,y+73,39,32),"‹","cache_prev",null,cache_page>0)
	_button(Rect2(rx+477,y+73,39,32),"›","cache_next",null,(cache_page+1)*8<state.oath_cache.size())
	_text("PAGE %d" % (cache_page+1),Vector2(rx+16,y+97),13,MUTED)
	for i in 8:
		var index:=cache_page*8+i
		if index>=state.oath_cache.size(): break
		var item:Dictionary=state.oath_cache[index]
		var row:=Rect2(rx+16,y+114+i*44,503,40)
		draw_style_box(small_style,row)
		_fit_text(item.name,row.position+Vector2(9,17),15,350,ITEMS.COLORS[item.rarity])
		_text("Item Lv %d • %s" % [item.level,ITEMS.LABELS[item.rarity]],row.position+Vector2(9,32),11,MUTED)
		_button(Rect2(row.end.x-104,row.position.y+2,100,36),"CLAIM","oath_claim",index,save_ok and state.inventory.size()<state.CAPACITY)

func _draw_auto()->void:
	var r:=_modal_background("AUTO-SALVAGE")
	var x:=r.position.x+45
	_text("Choose exact rarities to salvage on pickup.",Vector2(x,r.position.y+95),21,GOLD)
	_text("Only newly collected ground loot is affected. Your existing bag and equipped items are safe.",Vector2(x,r.position.y+125),16,MUTED)
	for i in 4:
		var rect:=Rect2(x,r.position.y+150+i*76,r.size.x-90,64)
		draw_style_box(small_style,rect)
		var enabled:bool=i in state.auto_salvage
		_text(ITEMS.LABELS[i],rect.position+Vector2(20,38),20,ITEMS.COLORS[i])
		var value:Dictionary=state.salvage_value(i)
		_text("+%d dust   +%d shards   +%d sigils" % [value.dust,value.shards,value.sigils],rect.position+Vector2(225,39),15,MUTED)
		_button(Rect2(rect.end.x-181,rect.position.y+9,160,46),"ON  ✓" if enabled else "OFF","auto_toggle",i)
		if enabled: draw_rect(rect,TEAL,false,2)
	_text("CAUTION: every new item of an enabled rarity is destroyed, even a potential upgrade.",Vector2(x,r.end.y-115),16,RED)
	_text("Unique items are always protected from auto and bulk salvage.",Vector2(x,r.end.y-86),15,MUTED)
	_button(Rect2(r.end.x-255,r.end.y-66,210,45),"BACK TO GEAR","close")

func _draw_loading()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#191812"))
	var center:=size*0.5
	_center_text("GRAVENWAKE",center+Vector2(0,-62),32,GOLD)
	_center_text(loading_message,center+Vector2(0,0),23,INK)
	_center_text("Loading — please wait",center+Vector2(0,40),16,MUTED)
	# Deliberate indeterminate acknowledgement, not a fake percent.
	draw_line(center+Vector2(-145,58),center+Vector2(145,58),BORDER,3)
	draw_line(center+Vector2(-60,58),center+Vector2(60,58),GOLD,3)

func _draw_menu()->void:
	var r:=_modal_background("CHARACTERS")
	var x:=r.position.x+35

	for i in profile_rows.size():
		var data:Dictionary=profile_rows[i]
		var rect:=Rect2(x,r.position.y+118+i*125,r.size.x-70,111)
		draw_style_box(small_style,rect)
		var active:=i==active_slot
		if active: draw_rect(rect,GOLD,false,2)
		_text("CHARACTER %d%s" % [i+1,"  •  ACTIVE" if active else ""],rect.position+Vector2(18,31),19,GOLD if active else INK)
		var status:String=data.status
		var details:="Empty save slot" if status=="empty" else ("Save unreadable" if status=="invalid" else "LEVEL %d   /   TIER %d UNLOCKED   /   REFUGE" % [data.get("level",1),data.get("map_unlocked",1)])
		_text(details,rect.position+Vector2(18,72),17,RED if status=="invalid" else MUTED)
		_button(Rect2(rect.end.x-225,rect.position.y+33,205,48),"NEW CHARACTER" if status=="empty" else ("CONTINUE" if active else "LOAD CHARACTER"),"switch_slot",i,status!="invalid")
		if status!="empty": _button(Rect2(rect.end.x-414,rect.position.y+33,175,48),"RESET SLOT","reset_choose",i)
	_button(Rect2(x,r.end.y-75,182,47),"SOUND  "+("ON" if audio_enabled else "OFF"),"audio")
	_button(Rect2(r.end.x-258,r.end.y-75,222,47),"RETURN TO GAME","close")
	if not messages.is_empty() and (messages[0].begins_with("Could not") or messages[0].begins_with("Cannot")): _fit_text(messages[0],Vector2(x,r.end.y-37),13,r.size.x-300,RED)

func _draw_reset()->void:
	var r:=_modal_background("RESET CHARACTER")
	var x:=r.get_center().x
	_center_text("Permanently replace character %d?" % (confirm_slot+1),Vector2(x,236),28,RED)
	_center_text("All gear, levels, talents and currency in that slot will be lost.",Vector2(x,292),17,MUTED)
	_center_text("Other character slots will not change.",Vector2(x,332),17,TEAL)
	_button(Rect2(x-260,435,240,55),"CANCEL","close")
	_button(Rect2(x+20,435,240,55),"RESET & START NEW","reset_confirm")

func _draw_single_salvage()->void:
	var r:=_modal_background("SALVAGE ITEM")
	if selection<0 or selection>=state.inventory.size(): return
	var item:Dictionary=state.inventory[selection]
	if item.id!=salvage_item_id: return
	var x:=r.get_center().x
	_center_text("Destroy this item?",Vector2(x,210),28,RED)
	_center_text(item.name,Vector2(x,260),23,ITEMS.COLORS[int(item.rarity)])
	var value:Dictionary=state.salvage_value(int(item.rarity))
	_panel(Rect2(x-305,315,610,90))
	_center_text("RECOVERED MATERIALS",Vector2(x,344),14,GOLD)
	_center_text("+%d dust     +%d shards     +%d sigils" % [value.dust,value.shards,value.sigils],Vector2(x,380),21)
	_center_text("Salvaged gear cannot be recovered.",Vector2(x,466),15,RED)
	_button(Rect2(x-260,508,245,56),"CANCEL","close")
	_button(Rect2(x+15,508,245,56),"SALVAGE ITEM","salvage_confirm",null,not state.is_locked(item.id))

func _draw_bulk()->void:
	var r:=_modal_background("BULK SALVAGE")
	if bulk_rarity<0 or bulk_rarity>=ITEMS.LABELS.size(): return
	var summary:Dictionary=state.bulk_summary(bulk_rarity)
	var x:=r.get_center().x
	_center_text("%d %s items" % [summary.count,ITEMS.LABELS[bulk_rarity]],Vector2(x,212),31,ITEMS.COLORS[bulk_rarity])
	_center_text("Only unlocked items of this exact rarity, across every pack page.",Vector2(x,259),18,MUTED)
	_center_text("Equipped and locked items are protected.",Vector2(x,294),18,TEAL)
	_panel(Rect2(x-320,326,640,96))
	_center_text("RECOVERED MATERIALS",Vector2(x,355),15,GOLD)
	_center_text("+%d dust       +%d shards       +%d sigils" % [summary.dust,summary.shards,summary.sigils],Vector2(x,389),22)
	_center_text("Salvaged items cannot be recovered.",Vector2(x,465),15,RED)
	_button(Rect2(x-260,508,245,56),"CANCEL","close")
	_button(Rect2(x+15,508,245,56),"SALVAGE %d" % summary.count,"bulk_confirm",null,summary.count>0)

func _draw_maps()->void:
	var r:=_modal_background("WAYGATE  /  EXPEDITION CHARTS")
	var x:=r.position.x+30
	var y:=r.position.y+88
	_text("%d / 16 tiers unlocked  •  %d completed" % [state.map_unlocked,state.completed_tiers.size()],Vector2(x,y),18,GOLD)
	_text("Tier = area level • Layout independent of tier • Elite +1 / Guardian +2",Vector2(x+550,y),14,MUTED)
	map_selection=clampi(map_selection,1,MAPS.MAX_TIER)
	for i in MAPS.MAX_TIER:
		var tier:=i+1
		var rect:=Rect2(x+(i%4)*269,y+17+floori(i/4.0)*75,253,69)
		var unlocked:bool=tier<=state.map_unlocked
		var available:bool=state.can_begin_map(tier,route_selection)
		draw_style_box(small_style,rect)
		if map_selection==tier: draw_rect(rect,TEAL,false,2)
		elif tier in state.completed_tiers: draw_rect(rect,GOLD,false,1)
		_text("T%02d" % tier,rect.position+Vector2(10,21),19,GOLD if available else MUTED)
		_text("AREA LV %d" % tier,rect.position+Vector2(76,21),13,INK if unlocked else MUTED)
		var count:="UNLIMITED" if tier==1 else ("%d CHARTS" % state.chart_count(tier) if unlocked else "LOCKED")
		_text(count,rect.position+Vector2(10,46),13,TEAL if available else MUTED)
		if tier in state.completed_tiers: _text("CLEARED",rect.position+Vector2(168,46),12,GOLD)
		ui_targets.append({"rect":rect,"action":"map_select","value":tier})
	var ry:=y+327
	_text("CHOOSE RISK",Vector2(x,ry),15,GOLD)
	for i in DUNGEONS.ROUTES.size():
		var route:Dictionary=DUNGEONS.ROUTES[i]
		var rect:=Rect2(x+i*359,ry+13,345,73)
		draw_style_box(small_style,rect)
		if route_selection==i: draw_rect(rect,GOLD,false,2)
		_text(route.name.to_upper(),rect.position+Vector2(12,22),17,GOLD if route_selection==i else INK)
		_text("Life ×%.2f  •  Damage ×%.2f" % [route.health,route.damage],rect.position+Vector2(12,45),13,MUTED)
		_text("Loot ×%.2f  •  XP ×%.2f" % [route.loot,route.xp],rect.position+Vector2(12,62),13,TEAL)
		ui_targets.append({"rect":rect,"action":"route_select","value":i})
	var next:=r.end.y-71
	_panel(Rect2(x,next-8,1060,64))
	var theme:=DUNGEONS.map_theme(state.run_seed,state.expedition+1)
	_fit_text("T%d — %s" % [map_selection,theme.biome.name],Vector2(x+14,next+14),18,655,GOLD)
	var can:bool=state.can_begin_map(map_selection,route_selection) and oath_info.get("save_ok",false)
	var detail:="Black Kiln 100% • Loom 40% • Oath 35% • Hunt 45% • Gravefault 35%" if can else ("Complete the previous tier first." if map_selection>state.map_unlocked else "No charts available; run a lower tier.")
	_fit_text(detail,Vector2(x+14,next+38),13,650,MUTED)
	_button(Rect2(x+706,next,340,49),"ENTER PORTAL  /  T%d" % map_selection,"map_enter",null,can)

func _draw_return_confirm()->void:
	var r:=_modal_background("RETURN TO REFUGE")
	var x:=r.get_center().x
	_center_text("Leave this encounter?",Vector2(x,226),28,GOLD)
	_center_text("Uncollected ground loot and unfinished league rewards stay behind.",Vector2(x,292),17,MUTED)
	_center_text("Consumed maps and pinnacle entry costs are not refunded.",Vector2(x,329),17,MUTED)
	_button(Rect2(x-260,435,240,55),"STAY","close")
	_button(Rect2(x+20,435,240,55),"RETURN HOME","home_confirm")
