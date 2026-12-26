extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		push_error("failed to open main scene")
		quit(1)
		return
	await process_frame
	await process_frame
	await create_timer(1.8).timeout
	_shot("/Users/llyke/Projects/temple-run-game/review/title.png")
	var main := current_scene
	if main and main.has_method("_begin_run"):
		main._begin_run()
	await create_timer(0.45).timeout
	_shot("/Users/llyke/Projects/temple-run-game/review/start.png")
	await create_timer(1.15).timeout
	_shot("/Users/llyke/Projects/temple-run-game/review/run.png")
	if main and main.get("player"):
		Input.action_press("lane_left")
		await create_timer(0.25).timeout
		Input.action_release("lane_left")
		Input.action_press("jump")
		await create_timer(0.2).timeout
		Input.action_release("jump")
	await create_timer(0.8).timeout
	_shot("/Users/llyke/Projects/temple-run-game/review/action.png")
	quit(0)


func _shot(path: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("SHOT ", path, " ", image.get_width(), "x", image.get_height())
