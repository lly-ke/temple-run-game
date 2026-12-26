extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var font := load("res://assets/fonts/NotoSansSC-Regular.otf") as Font
	if font == null:
		_fail("game font failed to load")
		_finish()
		return
	font.fallbacks = []

	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		_fail("main scene failed to open")
		_finish()
		return
	await process_frame
	await process_frame
	var main := current_scene
	if main == null or main.hud == null:
		_fail("main scene did not build the hud")
		_finish()
		return

	await process_frame
	_expect(main.hud.fps != null and main.hud.fps.visible, "frame rate label should stay visible")
	_expect(str(main.hud.fps.text).begins_with("帧率 "), "frame rate label should show the current FPS, got %s" % main.hud.fps.text)

	var shown := ""
	for touch in [false, true]:
		main.hud.set_touch_controls(touch)
		main.hud.show_title()
		shown += _hud_text(main.hud)
		main.hud.show_paused(12, 3, 40.0)
		shown += _hud_text(main.hud)
		main.hud.show_dead("hit", 12, 3, 40.0)
		shown += _hud_text(main.hud)
		main.hud.show_dead("fall", 12, 3, 40.0)
		shown += _hud_text(main.hud)

	var missing := ""
	for i in shown.length():
		var code := shown.unicode_at(i)
		if code <= 32:
			continue
		if not font.has_char(code) and not missing.contains(shown[i]):
			missing += shown[i]
	_expect(missing.is_empty(), "game font is missing glyphs shown on screen: %s" % missing)
	_finish()


func _hud_text(hud: Node) -> String:
	var text := ""
	for label_name in ["title", "hint", "stats", "banner", "fps"]:
		var label = hud.get(label_name)
		if label:
			text += str(label.text)
	if hud.pause_button:
		text += str(hud.pause_button.text)
	return text


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("FONT_TESTS_PASSED")
		quit(0)
	else:
		print("FONT_TESTS_FAILED ", failures)
		quit(1)
