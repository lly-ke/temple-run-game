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
	var coins := get_nodes_in_group("coin")
	_expect(coins.size() > 0, "the opening path should have coins")
	if coins.is_empty():
		_finish()
		return

	var mesh := _first_mesh(coins[0])
	_expect(mesh != null, "coin should have a visible mesh")
	if mesh == null:
		_finish()
		return

	var box := _world_aabb(mesh)
	_expect(box.size.y > 0.32 and box.size.y < 0.52, "coin should be smaller than the old disc but still readable, height %.3f" % box.size.y)
	_expect(box.size.x > 0.32 and box.size.x < 0.52, "coin should face the runner at a smaller size, width %.3f" % box.size.x)
	_expect(box.size.z < box.size.y * 0.35, "coin should face the camera instead of turning edge-on, depth %.3f height %.3f" % [box.size.z, box.size.y])

	_expect(mesh.material_override == null, "coin should keep its struck gold material instead of a flat paint override")
	var mat := mesh.get_active_material(0)
	_expect(mat is BaseMaterial3D, "coin should use a visible gold material")
	if mat is BaseMaterial3D:
		var gold := mat as BaseMaterial3D
		_expect(gold.albedo_texture != null, "coin should use a detailed gold color texture")
		_expect(gold.normal_enabled and gold.normal_texture != null, "coin should keep the struck relief normal map")
		_expect(gold.metallic >= 0.8 and gold.metallic_texture != null, "coin should stay metallic gold")
		_expect(gold.roughness_texture != null, "coin should keep its polished and recessed roughness")
		_expect(gold.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL, "coin should use lit metal shading")
		_expect(not gold.emission_enabled, "coin should not glow into a pale blob")

	_expect(coins[0].get_node_or_null("CoinRim") == null, "coin should use its own reeded edge instead of a dark outline ring")

	if main.track:
		main.track.spin_coins(0.4)
		var spun := _world_aabb(mesh)
		_expect(spun.size.z < spun.size.y * 0.35 and spun.size.x > 0.32, "spinning coin should keep facing the camera, depth %.3f width %.3f" % [spun.size.z, spun.size.x])

	_finish()


func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _first_mesh(child)
		if found:
			return found
	return null


func _world_aabb(mesh: MeshInstance3D) -> AABB:
	var local := mesh.get_aabb()
	var xf := mesh.global_transform
	var points: Array[Vector3] = []
	for x in [local.position.x, local.end.x]:
		for y in [local.position.y, local.end.y]:
			for z in [local.position.z, local.end.z]:
				points.append(xf * Vector3(x, y, z))
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("COIN_TESTS_PASSED")
		quit(0)
	else:
		print("COIN_TESTS_FAILED ", failures)
		quit(1)
