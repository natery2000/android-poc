extends Control

signal reset_requested
var steer := Vector2.ZERO
var finger := -1
var mouse_steering := false
var joy_center := Vector2(112, 604)
var joy_radius := 68.0
var cargo := 0
var delivered := 0
var stages := 0
var hint := "Explore the basin and collect glowing shards."
var flash := 0.0
var map_player := Vector2.ZERO
var map_nodes: Array[Vector2] = []
var map_mask := 0
var reset_button: Button
var confirm_panel: PanelContainer

const INK := Color("#e3f1ed")
const MUTED := Color("#91a9ac")
const TEAL := Color("#63f1cc")
const AMBER := Color("#f5b76c")
const PANEL := Color(0.035, 0.09, 0.12, 0.92)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	reset_button = Button.new()
	reset_button.text = "NEW RUN"
	reset_button.custom_minimum_size = Vector2(132, 42)
	reset_button.add_theme_font_size_override("font_size", 15)
	reset_button.add_theme_color_override("font_color", INK)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color("#42606a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	reset_button.add_theme_stylebox_override("normal", style)
	reset_button.add_theme_stylebox_override("hover", style)
	reset_button.add_theme_stylebox_override("pressed", style)
	reset_button.pressed.connect(_open_confirm)
	add_child(reset_button)
	reset_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	reset_button.offset_left = -158
	reset_button.offset_right = -26
	reset_button.offset_top = 18
	reset_button.offset_bottom = 60
	confirm_panel = PanelContainer.new()
	confirm_panel.visible = false
	var confirm_style := style.duplicate() as StyleBoxFlat
	confirm_style.bg_color = Color("#142f3b")
	confirm_style.content_margin_left = 24
	confirm_style.content_margin_right = 24
	confirm_style.content_margin_top = 18
	confirm_style.content_margin_bottom = 18
	confirm_panel.add_theme_stylebox_override("panel", confirm_style)
	add_child(confirm_panel)
	confirm_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	confirm_panel.offset_left = -185
	confirm_panel.offset_right = 185
	confirm_panel.offset_top = -85
	confirm_panel.offset_bottom = 85
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	confirm_panel.add_child(column)
	var title := Label.new()
	title.text = "Start a new expedition?"
	title.add_theme_font_size_override("font_size", 23)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Your current relay progress will be cleared."
	column.add_child(subtitle)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): confirm_panel.hide())
	buttons.add_child(cancel)
	var accept := Button.new()
	accept.text = "RESET"
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accept.pressed.connect(func():
		confirm_panel.hide()
		reset_requested.emit())
	buttons.add_child(accept)

func _open_confirm() -> void:
	confirm_panel.show()
	steer = Vector2.ZERO
	finger = -1
	mouse_steering = false

func _process(delta: float) -> void:
	joy_center = Vector2(120, size.y - 112)
	flash = maxf(0.0, flash - delta)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(confirm_panel) or confirm_panel.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger < 0 and event.position.distance_to(joy_center) <= joy_radius * 1.5:
			finger = event.index
			_update_steer(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			finger = -1
			steer = Vector2.ZERO
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		_update_steer(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and finger < 0:
		if event.pressed and event.position.distance_to(joy_center) <= joy_radius * 1.5:
			mouse_steering = true
			_update_steer(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and mouse_steering:
			mouse_steering = false
			steer = Vector2.ZERO
	elif event is InputEventMouseMotion and mouse_steering and finger < 0:
		_update_steer(event.position)

func _update_steer(point: Vector2) -> void:
	steer = ((point - joy_center) / joy_radius).limit_length()
	if steer.length() < 0.12:
		steer = Vector2.ZERO

func _panel(rect: Rect2) -> void:
	draw_style_box(_style(PANEL, Color("#35515a")), rect)

func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(9)
	return s

func _text(text: String, point: Vector2, font_size: int, color: Color = INK) -> void:
	draw_string(ThemeDB.fallback_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0:
		return
	_panel(Rect2(20, 18, 320, 134))
	_text("SIGNAL FOUNDRY", Vector2(38, 48), 23)
	_text("OUTPOST  /  RELAY RECOVERY", Vector2(39, 70), 12, MUTED)
	_text("CARGO", Vector2(39, 102), 13, MUTED)
	for i in 4:
		var c := TEAL if i < cargo else Color("#29454d")
		draw_rect(Rect2(109 + i * 37, 86, 30, 18), c)
	_text("%d / 4" % cargo, Vector2(260, 102), 15, INK)
	_text("RELAY", Vector2(39, 130), 13, MUTED)
	for i in 12:
		var c := AMBER if i < delivered else Color("#29454d")
		draw_rect(Rect2(109 + i * 12, 114, 9, 16), c)
	_text("%02d/12" % delivered, Vector2(260, 130), 14)
	var center := Vector2(w - 108, 142)
	draw_circle(center, 73, PANEL)
	draw_arc(center, 73, 0, TAU, 64, Color("#527179"), 2, true)
	draw_arc(center, 52, 0, TAU, 48, Color("#25434b"), 1, true)
	draw_line(center + Vector2(-62, 0), center + Vector2(62, 0), Color("#25434b"), 1)
	draw_line(center + Vector2(0, -62), center + Vector2(0, 62), Color("#25434b"), 1)
	for i in map_nodes.size():
		if (map_mask & (1 << i)) == 0:
			draw_circle(center + map_nodes[i] * 2.6, 3.2, TEAL)
	draw_circle(center, 5.0, AMBER)
	draw_circle(center + map_player * 2.6, 4.0, Color.WHITE)
	_text("N", center + Vector2(-5, -78), 12, MUTED)
	var box_width := minf(w - 340.0, 530.0)
	var banner := Rect2((w - box_width) * 0.5 + 40, h - 87, box_width, 54)
	_panel(banner)
	_text(hint, banner.position + Vector2(16, 33), 18, TEAL if flash > 0.0 else INK)
	draw_circle(joy_center, joy_radius, Color(0.04, 0.10, 0.13, 0.65))
	draw_arc(joy_center, joy_radius, 0, TAU, 64, Color(0.5, 0.87, 0.83, 0.55), 2, true)
	draw_circle(joy_center + steer * 46, 26, Color(0.39, 0.93, 0.79, 0.65))
	_text("MOVE", joy_center + Vector2(-22, 90), 12, MUTED)
	if stages == 3:
		_panel(Rect2(w / 2.0 - 178, 18, 356, 62))
		_text("RELAY ONLINE", Vector2(w / 2.0 - 95, 57), 26, TEAL)
	else:
		_text("RELAY  %d / 3" % stages, Vector2(w / 2.0 - 60, 40), 16, AMBER)
