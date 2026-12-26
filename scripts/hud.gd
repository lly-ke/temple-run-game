extends CanvasLayer

var title: Label
var hint: Label
var stats: Label
var banner: Label
var font: Font


func _ready() -> void:
	font = load("res://assets/fonts/NotoSansSC-Regular.otf")
	if font == null:
		var system_font := SystemFont.new()
		system_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "STHeiti"])
		font = system_font
	title = _label(42, Vector2(0, 36))
	hint = _label(20, Vector2(0, 620))
	stats = _label(22, Vector2(28, 24))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stats.set_anchors_preset(Control.PRESET_TOP_LEFT)
	stats.offset_left = 28
	stats.offset_top = 22
	stats.offset_right = 520
	banner = _label(28, Vector2(0, 500))
	show_title()


func show_title() -> void:
	title.text = "神庙逃亡"
	hint.text = "空格开始\nA / D 或左右方向键换道    W 或空格跳跃    S 或下方向键滑铲    Esc 暂停"
	banner.text = ""
	stats.text = ""
	title.visible = true
	hint.visible = true


func show_running(score: int, coins: int, distance: float) -> void:
	title.visible = false
	hint.visible = false
	banner.text = ""
	stats.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]


func show_paused(score: int, coins: int, distance: float) -> void:
	title.visible = true
	hint.visible = true
	title.text = "已暂停"
	hint.text = "按 Esc 或空格继续"
	banner.text = ""
	stats.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]


func show_dead(reason: String, score: int, coins: int, distance: float) -> void:
	title.visible = true
	hint.visible = true
	title.text = "掉进深渊了" if reason == "fall" else "撞上障碍了"
	hint.text = "按 R 再跑一局"
	banner.text = "分数 %d    金币 %d    距离 %d 米" % [score, coins, int(distance)]
	stats.text = ""


func _label(size: int, pos: Vector2) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.02, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = pos.y
	label.offset_bottom = pos.y + 90
	add_child(label)
	return label
