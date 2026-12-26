extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		_fail("main scene failed to open")
		_finish()
		return

	await process_frame
	await process_frame
	var main := current_scene
	if main == null or main.player == null or main.hud == null:
		_fail("main scene did not build the player and hud")
		_finish()
		return

	root.size = Vector2i(1179, 2556)
	await process_frame
	await process_frame
	await process_frame

	var view := main.get_viewport().get_visible_rect().size
	_expect(view.y > view.x, "portrait window should produce a tall viewport, got %s" % view)
	var hint_y: float = main.hud.hint.get_global_rect().position.y
	_expect(hint_y > view.y * 0.62, "title hint should stay in the lower part of a tall screen, y=%s height=%s" % [hint_y, view.y])
	_expect(main.hud.hint.get_global_rect().end.y <= view.y + 1.0, "title hint should stay inside the screen")

	main.hud.set_touch_controls(true)
	await process_frame
	var title_hint: String = main.hud.hint.text
	_expect(title_hint.contains("点击屏幕"), "H5 title hint should say to tap the screen, got %s" % title_hint)
	_expect(title_hint.contains("左滑") and title_hint.contains("右滑"), "H5 title hint should mention left and right swipes, got %s" % title_hint)
	_expect(title_hint.contains("上滑") and title_hint.contains("下滑"), "H5 title hint should mention up and down swipes, got %s" % title_hint)
	_expect(not title_hint.contains("空格"), "H5 title hint should not keep the keyboard start prompt, got %s" % title_hint)
	var touch_bar: Node = main.hud.get_node_or_null("TouchBar")
	_expect(touch_bar == null or not touch_bar.visible, "H5 should not show the bottom lane, jump, and slide buttons")

	main.hud.show_paused(0, 0, 0.0)
	_expect(main.hud.hint.text.contains("点击屏幕继续"), "H5 pause hint should say tap the screen to continue, got %s" % main.hud.hint.text)
	main.hud.show_dead("hit", 0, 0, 0.0)
	_expect(main.hud.hint.text.contains("点击屏幕重新开始"), "H5 death hint should say tap the screen to restart, got %s" % main.hud.hint.text)
	main.hud.show_title()
	await process_frame

	await _tap_mouse(main, Vector2(view.x * 0.5, view.y * 0.55))
	_expect(main.state == "running", "a click on the title screen should start the run")

	await _wait_until_grounded(main)
	var lane_before := int(main.run.lane)
	await _swipe(main, Vector2(view.x * 0.62, view.y * 0.55), Vector2(view.x * 0.28, view.y * 0.55))
	_expect(int(main.run.lane) == lane_before - 1, "swipe left should move one lane left")

	await _wait_until_grounded(main)
	await _swipe(main, Vector2(view.x * 0.5, view.y * 0.62), Vector2(view.x * 0.5, view.y * 0.28))
	await process_frame
	_expect(not main.player.is_on_floor() or main.player.velocity.y > 1.0, "swipe up should jump")

	await _wait_until_grounded(main)
	await _swipe(main, Vector2(view.x * 0.5, view.y * 0.32), Vector2(view.x * 0.5, view.y * 0.68))
	await process_frame
	_expect(main.player.sliding, "swipe down should slide")

	_finish()


func _tap_mouse(main: Node, pos: Vector2) -> void:
	_send_mouse(main, pos, true)
	await process_frame
	_send_mouse(main, pos, false)
	await process_frame
	await process_frame


func _send_mouse(main: Node, pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	main.get_viewport().push_input(event)


func _tap_screen(main: Node, pos: Vector2) -> void:
	_send_touch(main, pos, true)
	await process_frame
	_send_touch(main, pos, false)
	await process_frame
	await process_frame


func _swipe(main: Node, from: Vector2, to: Vector2) -> void:
	_send_touch(main, from, true)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to
	drag.relative = to - from
	main.get_viewport().push_input(drag)
	await process_frame
	_send_touch(main, to, false)
	await physics_frame
	await physics_frame
	await process_frame


func _send_touch(main: Node, pos: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = pressed
	touch.position = pos
	main.get_viewport().push_input(touch)


func _wait_until_grounded(main: Node) -> void:
	for _i in 90:
		if main.player.is_on_floor() and not main.player.sliding:
			return
		await physics_frame
	_fail("player did not land in time")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("MOBILE_TESTS_PASSED")
		quit(0)
	else:
		print("MOBILE_TESTS_FAILED ", failures)
		quit(1)
