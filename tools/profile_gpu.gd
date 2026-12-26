extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		push_error("failed to open main scene")
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	await process_frame
	await create_timer(2.0).timeout
	await _sample("title")
	var main := current_scene
	if main and main.has_method("_begin_run"):
		main._begin_run()
	await create_timer(2.2).timeout
	await _sample("run")
	quit(0)


func _sample(label: String) -> void:
	var fps_sum := 0.0
	var draw_sum := 0.0
	var prim_sum := 0.0
	var frame_ms_sum := 0.0
	var frame_ms_max := 0.0
	var frames := 90
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		var frame_ms := float(now - last) / 1000.0
		last = now
		frame_ms_sum += frame_ms
		frame_ms_max = maxf(frame_ms_max, frame_ms)
		fps_sum += Performance.get_monitor(Performance.TIME_FPS)
		draw_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var frame_ms_avg := frame_ms_sum / frames
	print("PROFILE ", label)
	print("  fps_avg ", fps_sum / frames, " fps_from_frame ", 1000.0 / frame_ms_avg)
	print("  frame_ms_avg ", frame_ms_avg, " frame_ms_max ", frame_ms_max)
	print("  draw_avg ", draw_sum / frames, " prim_avg ", prim_sum / frames)
	print("  video_mb ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	print("  texture_mb ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
	print("  objects ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	print("  lights ", _count(root, "light"), " shadow_casters ", _count(root, "shadow"))
	print("  meshes ", _count(root, "mesh"))
	print("  process_ms ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)


func _count(n: Node, kind: String) -> int:
	var hit := false
	if kind == "light" and n is Light3D:
		hit = true
	elif kind == "mesh" and n is MeshInstance3D:
		hit = true
	elif kind == "shadow" and n is GeometryInstance3D and (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		hit = true
	var count := 1 if hit else 0
	for child in n.get_children():
		count += _count(child, kind)
	return count
