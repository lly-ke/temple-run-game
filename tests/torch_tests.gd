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

	var torches: Array = []
	_collect_torches(main.track, torches)
	_expect(torches.size() >= 2, "the opening path should have torches")

	for holder in torches:
		var bowl_top := _named_top(holder, "Bowl")
		_expect(bowl_top > 0.4, "torch bowl should stand above the path")
		_expect(not _has_sphere_flame(holder), "torch flame should not be a round ball")
		var flame := _flame_node(holder)
		_expect(flame != null, "torch should have a flame sitting on the bowl")
		if flame == null:
			continue
		var box := _world_aabb(flame)
		var gap := box.position.y - bowl_top
		_expect(gap > -0.08 and gap < 0.08, "flame should sit on the bowl, gap was %.3f" % gap)
		_expect(box.size.y > box.size.x * 1.35, "flame should be taller than it is wide")
		_expect(box.size.y > 0.28, "flame should be tall enough to read as fire")

	_finish()


func _collect_torches(node: Node, out: Array) -> void:
	if node is Node3D and _has_torch_model(node):
		out.append(node)
	for child in node.get_children():
		_collect_torches(child, out)


func _has_torch_model(node: Node) -> bool:
	var has_light := false
	var has_bowl := false
	for child in node.get_children():
		if child is OmniLight3D:
			has_light = true
		if _named_top(child, "Bowl") > 0.0:
			has_bowl = true
	return has_light and has_bowl


func _has_sphere_flame(node: Node) -> bool:
	if node is MeshInstance3D and (node as MeshInstance3D).visible:
		var mesh := (node as MeshInstance3D).mesh
		if mesh is SphereMesh:
			return true
	for child in node.get_children():
		if _has_sphere_flame(child):
			return true
	return false


func _flame_node(holder: Node) -> Node3D:
	for child in holder.get_children():
		if child is Node3D and child.is_in_group("torch_flame"):
			return child
	return null


func _named_top(node: Node, token: String) -> float:
	var top := -INF
	if node is MeshInstance3D and str(node.name).contains(token) and (node as Node3D).visible:
		var box := _world_aabb(node)
		top = box.position.y + box.size.y
	for child in node.get_children():
		top = max(top, _named_top(child, token))
	return top if top > -INF else -1.0


func _world_aabb(node: Node) -> AABB:
	var acc := AABB()
	var has := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh and (node as Node3D).visible:
		acc = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		has = true
	for child in node.get_children():
		if child is Node3D and not (child as Node3D).visible:
			continue
		var child_box := _world_aabb(child)
		if child_box.size != Vector3.ZERO:
			acc = child_box if not has else acc.merge(child_box)
			has = true
	return acc if has else AABB()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("ALL_TORCH_TESTS_PASSED")
		quit(0)
	else:
		print("TORCH_TESTS_FAILED ", failures)
		quit(1)
