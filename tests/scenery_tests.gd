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
	if main == null or main.track == null:
		_fail("main scene did not build the track")
		_finish()
		return

	_check_track(main.track, "first run")
	var first_marks := _marks(main.track)

	main.track.queue_free()
	await process_frame
	var TrackScript = load("res://scripts/track.gd")
	var again = TrackScript.new()
	main.add_child(again)
	again.setup(main.rules, main.seed_value)
	await process_frame
	_check_track(again, "same seed")
	var second_marks := _marks(again)
	_expect(first_marks == second_marks, "the same seed should rebuild the same roadside")

	_finish()


func _check_track(track: Node, label: String) -> void:
	_expect(_batch_count(track) > 0, "%s roadside should be drawn in batches" % label)
	var left_plaza := 0
	var right_plaza := 0
	for pos in _prop_positions(track):
		if pos.z > 0.4 and pos.z < 12.0:
			if pos.x < -2.2:
				left_plaza += 1
			elif pos.x > 2.2:
				right_plaza += 1
	_expect(left_plaza >= 4, "%s start plaza left side should have roadside props, got %d" % [label, left_plaza])
	_expect(right_plaza >= 4, "%s start plaza right side should have roadside props, got %d" % [label, right_plaza])

	for index in range(0, 4):
		var segment := track.get_node_or_null("Segment_%d" % index)
		_expect(segment != null, "%s missing Segment_%d" % [label, index])
		if segment == null:
			continue
		var left := 0
		var right := 0
		for pos in _prop_positions(segment):
			_expect(absf(pos.x) > 2.2, "%s roadside prop entered the road at x=%.2f" % [label, pos.x])
			if pos.x < 0.0:
				left += 1
			else:
				right += 1
		_expect(left >= 10, "%s Segment_%d left side should look filled, got %d props" % [label, index, left])
		_expect(right >= 10, "%s Segment_%d right side should look filled, got %d props" % [label, index, right])


func _marks(track: Node) -> PackedStringArray:
	var marks := PackedStringArray()
	for pos in _prop_positions(track):
		marks.append("%.2f,%.2f,%.2f" % [pos.x, pos.y, pos.z])
	marks.sort()
	return marks


func _prop_positions(root: Node) -> Array:
	var found: Array = []
	_collect_positions(root, found)
	return found


func _collect_positions(node: Node, found: Array) -> void:
	# Headless dummy renderer reads MultiMesh transforms back as identity.
	# Spawn records the mesh origins that were written into each batch.
	if node is Node3D and node.has_meta("mesh_origins"):
		var holder := node as Node3D
		for origin in holder.get_meta("mesh_origins"):
			var pos: Vector3 = holder.global_transform * (origin as Vector3)
			if absf(pos.x) > 2.2 and pos.y > -4.5:
				found.append(pos)
	for child in node.get_children():
		_collect_positions(child, found)


func _batch_count(node: Node) -> int:
	var count := 0
	if node is MultiMeshInstance3D:
		count += 1
	for child in node.get_children():
		count += _batch_count(child)
	return count


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _finish() -> void:
	if failures == 0:
		print("SCENERY_TESTS_PASSED")
		quit(0)
	else:
		print("SCENERY_TESTS_FAILED ", failures)
		quit(1)
