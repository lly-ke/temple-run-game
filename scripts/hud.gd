extends CanvasLayer

signal touch_pause

var title: Label
var hint: Label
var stats: Label
var banner: Label
var fps: Label
var font: Font
var pause_button: Button
var touch_hints := false
var _fps_shown := -1


func _ready() -> void:
	font = load("res://assets/fonts/NotoSansSC-Regular.otf")
	if font == null:
		var system_font := SystemFont.new()
		system_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "STHeiti"])
		font = system_font
	title = _label(42)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = 24
	title.offset_right = -24
	title.offset_top = 28
	title.offset_bottom = 110
	hint = _label(20)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 24
	hint.offset_right = -24
	hint.offset_top = -220
	hint.offset_bottom = -88
	stats = _label(22)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	stats.offset_left = 28
	stats.offset_top = 22
	stats.offset_right = 640
	stats.offset_bottom = 64
	banner = _label(28)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.offset_left = -280
	banner.offset_right = 280
	banner.offset_top = -24
	banner.offset_bottom = 48
	fps = _label(20)
	fps.name = "FpsLabel"
	fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_build_touch_controls()
	show_title()
	show_fps(roundi(Engine.get_frames_per_second()))


func _process(_delta: float) -> void:
	show_fps(roundi(Engine.get_frames_per_second()))


func show_fps(value: int) -> void:
	if fps == null or value == _fps_shown:
		return
	_fps_shown = value
	fps.text = "帧率 %d" % value


func show_title() -> void:
	title.text = "神庙逃亡"
	hint.text = _title_hint()
	banner.text = ""
	stats.text = ""
	title.visible = true
	hint.visible = true
	_set_pause_label("暂停")
	if is_inside_tree():
		fit_to_view(get_viewport().get_visible_rect().size)


func show_running(score: int, coins: int, distance: float) -> void:
	title.visible = false
	hint.visible = false
	banner.text = ""
	stats.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]
	_set_pause_label("暂停")
	if stats:
		stats.offset_top = 22
		stats.offset_bottom = 64
	if is_inside_tree():
		_place_fps(get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x)


func show_paused(score: int, coins: int, distance: float) -> void:
	title.visible = true
	hint.visible = true
	title.text = "已暂停"
	hint.text = "点击屏幕继续" if touch_hints else "按 Esc 或空格继续"
	banner.text = ""
	stats.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]
	_set_pause_label("继续")
	if is_inside_tree():
		fit_to_view(get_viewport().get_visible_rect().size)


func show_dead(reason: String, score: int, coins: int, distance: float) -> void:
	title.visible = true
	hint.visible = true
	title.text = "掉进深渊了" if reason == "fall" else "撞上障碍了"
	hint.text = "点击屏幕重新开始" if touch_hints else "按 R 再跑一局"
	banner.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]
	stats.text = ""
	_set_pause_label("暂停")
	if is_inside_tree():
		fit_to_view(get_viewport().get_visible_rect().size)


func set_touch_controls(enabled: bool) -> void:
	touch_hints = enabled
	if pause_button:
		pause_button.visible = enabled
	if title and title.text == "神庙逃亡":
		hint.text = _title_hint()
	elif title and title.text == "已暂停":
		hint.text = "点击屏幕继续" if touch_hints else "按 Esc 或空格继续"
	elif hint and (title.text == "掉进深渊了" or title.text == "撞上障碍了"):
		hint.text = "点击屏幕重新开始" if touch_hints else "按 R 再跑一局"
	if is_inside_tree():
		fit_to_view(get_viewport().get_visible_rect().size)


func fit_to_view(view: Vector2) -> void:
	var portrait := view.y > view.x
	var title_size := 56 if portrait else 42
	var hint_size := 28 if portrait else 20
	var stats_size := 28 if portrait else 22
	title.add_theme_font_size_override("font_size", title_size)
	hint.add_theme_font_size_override("font_size", hint_size)
	stats.add_theme_font_size_override("font_size", stats_size)
	banner.add_theme_font_size_override("font_size", 34 if portrait else 28)
	if fps:
		fps.add_theme_font_size_override("font_size", 26 if portrait else 20)
		_place_fps(portrait)
	if portrait:
		hint.offset_top = -250
		hint.offset_bottom = -48
	else:
		hint.offset_top = -180
		hint.offset_bottom = -36
	if title.visible and title.text == "神庙逃亡":
		hint.text = _title_hint()
	if pause_button:
		pause_button.offset_left = -168 if portrait else -132
		pause_button.offset_top = 18
		pause_button.offset_bottom = 86 if portrait else 68
		pause_button.add_theme_font_size_override("font_size", 28 if portrait else 22)
	if stats:
		var stats_top := 96.0 if portrait and title.visible else 22.0
		stats.offset_top = stats_top
		stats.offset_bottom = stats_top + 42.0


func _place_fps(portrait: bool) -> void:
	if fps == null:
		return
	var top := 22.0
	if touch_hints:
		top = 94.0 if portrait else 76.0
	elif portrait and stats and stats.text != "":
		top = stats.offset_bottom + 6.0
	fps.offset_left = -220.0 if portrait else -180.0
	fps.offset_right = -20.0
	fps.offset_top = top
	fps.offset_bottom = top + (40.0 if portrait else 32.0)


func _title_hint() -> String:
	if touch_hints:
		return "点击屏幕开始\n左滑、右滑换道\n上滑跳跃，下滑滑铲"
	return "空格开始\nA / D 或左右方向键换道    W 或空格跳跃    S 或下方向键滑铲    Esc 暂停"


func _build_touch_controls() -> void:
	pause_button = _touch_button("暂停", func() -> void: touch_pause.emit())
	pause_button.name = "PauseButton"
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -132
	pause_button.offset_right = -16
	pause_button.offset_top = 16
	pause_button.offset_bottom = 68
	pause_button.visible = false
	add_child(pause_button)


func _touch_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(72, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	return button


func _set_pause_label(text: String) -> void:
	if pause_button:
		pause_button.text = text


func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.02, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label
