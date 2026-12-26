extends RefCounted

const ROAD_CLEAR := 2.7

static var _leaf_mats := {}
static var _pachira_mats := {}
static var _batch_meshes := {}


static func spawn_segment(root: Node3D, props: Dictionary, seed_value: int, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("scenery:%d:%d" % [seed_value, index])
	var holder := Node3D.new()
	holder.name = "Scenery"
	root.add_child(holder)
	var batches := {}
	for side in [-1.0, 1.0]:
		_fill_side(batches, props, rng, side, 16.0, false)
	_flush_batches(holder, batches)


static func spawn_plaza(parent: Node3D, props: Dictionary, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("plaza:%d" % seed_value)
	var holder := Node3D.new()
	holder.name = "Scenery"
	parent.add_child(holder)
	var batches := {}
	for side in [-1.0, 1.0]:
		_fill_side(batches, props, rng, side, 10.0, true)
	_flush_batches(holder, batches)


static func _fill_side(batches: Dictionary, props: Dictionary, rng: RandomNumberGenerator, side: float, length: float, plaza: bool) -> void:
	var trees := _available(props, ["tree_island_a", "tree_island_b", "tree_island_c"])
	var leafy := _available(props, [
		"fern", "fern_b", "fern_c", "calathea", "calathea_b", "anthurium", "anthurium_b",
	])
	var fillers := _available(props, ["bush_a", "shrub", "shrub_d", "shrub_e", "shrub_f", "shrub_g"])
	var grass := _available(props, ["grass_a"])
	var hard := _available(props, [
		"rock_a", "rock_b", "rock_c", "rock_d", "rock_e", "rock_f", "rock_g", "rock_h", "rocks_g", "boulder",
		"stump", "stump_b", "dead_trunk",
	])
	var ground_y := 0.04 if plaza else -0.14

	var tree_count := 2 if plaza else 3
	for i in tree_count:
		if trees.is_empty():
			break
		var key: String = str(trees[(i + rng.randi_range(0, trees.size() - 1)) % trees.size()])
		var z := _along(rng, i, tree_count, length, plaza)
		var x := side * rng.randf_range(6.3, 8.2)
		_place(batches, props, key, Vector3(x, ground_y - 0.05, z), _tree_scale(key, rng), rng.randf() * TAU)

	var back_count := 3 if plaza else 4
	for i in back_count:
		var key := ""
		if not trees.is_empty() and rng.randf() < 0.45:
			key = str(trees[rng.randi_range(0, trees.size() - 1)])
		elif props.has("bush_a"):
			key = "bush_a"
		elif not fillers.is_empty():
			key = str(fillers[rng.randi_range(0, fillers.size() - 1)])
		if key == "":
			break
		var z := _along(rng, i, back_count, length, plaza)
		var x := side * rng.randf_range(8.4, 9.8)
		var scale := _tree_scale(key, rng) * 0.92 if key.begins_with("tree_") else rng.randf_range(1.35, 1.75)
		_place(batches, props, key, Vector3(x, ground_y - 0.04, z), scale, rng.randf() * TAU)

	if props.has("pachira_bark") and props.has("pachira_leaves"):
		var pachira_count := 2 if plaza else 3
		for i in pachira_count:
			var z := _along(rng, i, pachira_count, length, plaza)
			var x := side * rng.randf_range(4.5, 5.8)
			var scale := rng.randf_range(1.9, 2.4)
			var yaw := rng.randf() * TAU
			_place(batches, props, "pachira_bark", Vector3(x, ground_y, z), scale, yaw)
			_place(batches, props, "pachira_leaves", Vector3(x, ground_y, z), scale, yaw)

	_scatter(batches, props, rng, side, length, plaza, leafy, 12 if plaza else 16, 3.9, 5.4, ground_y, 1.0)
	_scatter(batches, props, rng, side, length, plaza, leafy, 10 if plaza else 14, 5.3, 7.2, ground_y, 1.08)
	_scatter(batches, props, rng, side, length, plaza, leafy, 8 if plaza else 12, 7.0, 9.4, ground_y, 1.12)
	_scatter(batches, props, rng, side, length, plaza, fillers, 6 if plaza else 8, 4.6, 8.6, ground_y, 1.15)
	_scatter_grass(batches, props, rng, side, length, plaza, grass, 10 if plaza else 14, ground_y)

	var hard_count := 4 if plaza else 5
	for i in hard_count:
		if hard.is_empty():
			break
		var key: String = str(hard[rng.randi_range(0, hard.size() - 1)])
		var z := _along(rng, i, hard_count, length, plaza)
		var min_x := 5.2 if key.begins_with("rock_") or key == "boulder" or key == "rocks_g" else 4.4
		var x := side * rng.randf_range(min_x, 8.8)
		_place(batches, props, key, Vector3(x, ground_y - 0.05, z), _hard_scale(key, rng), rng.randf() * TAU)


static func _scatter(batches: Dictionary, props: Dictionary, rng: RandomNumberGenerator, side: float, length: float, plaza: bool, keys: Array, count: int, x0: float, x1: float, ground_y: float, scale_mul: float) -> void:
	if keys.is_empty():
		return
	for i in count:
		var key: String = str(keys[rng.randi_range(0, keys.size() - 1)])
		var z := _along(rng, i, count, length, plaza)
		var x := side * rng.randf_range(x0, x1)
		_place(batches, props, key, Vector3(x, ground_y, z), _under_scale(key, rng) * scale_mul, rng.randf() * TAU)


static func _scatter_grass(batches: Dictionary, props: Dictionary, rng: RandomNumberGenerator, side: float, length: float, plaza: bool, keys: Array, count: int, ground_y: float) -> void:
	if keys.is_empty():
		return
	for i in count:
		var key: String = str(keys[rng.randi_range(0, keys.size() - 1)])
		var z := _along(rng, i, count, length, plaza)
		var x := side * rng.randf_range(3.6, 8.8)
		_place(batches, props, key, Vector3(x, ground_y, z), rng.randf_range(4.2, 6.2), rng.randf() * TAU)


static func _along(rng: RandomNumberGenerator, index: int, count: int, length: float, plaza: bool) -> float:
	var t := (float(index) + rng.randf_range(0.18, 0.82)) / float(maxi(count, 1))
	if plaza:
		return lerpf(0.7, length - 0.35, t)
	return -lerpf(0.35, length - 0.25, t)


static func _tree_scale(key: String, rng: RandomNumberGenerator) -> float:
	if key == "tree_island_c":
		return rng.randf_range(1.85, 2.25)
	if key == "tree_island_b":
		return rng.randf_range(1.42, 1.72)
	if key == "tree_small":
		return rng.randf_range(1.2, 1.45)
	return rng.randf_range(1.32, 1.58)


static func _under_scale(key: String, rng: RandomNumberGenerator) -> float:
	if key.begins_with("fern"):
		return rng.randf_range(1.85, 2.35)
	if key.begins_with("calathea") or key.begins_with("anthurium"):
		return rng.randf_range(1.9, 2.45)
	if key == "bush_a":
		return rng.randf_range(1.15, 1.5)
	if key == "shrub_d":
		return rng.randf_range(2.2, 2.9)
	if key.begins_with("shrub"):
		return rng.randf_range(1.45, 1.9)
	return rng.randf_range(1.4, 1.9)


static func _hard_scale(key: String, rng: RandomNumberGenerator) -> float:
	if key == "dead_trunk":
		return rng.randf_range(0.9, 1.25)
	if key.begins_with("stump"):
		return rng.randf_range(1.0, 1.35)
	if key == "roots":
		return rng.randf_range(0.34, 0.48)
	if key == "roots_b":
		return rng.randf_range(0.9, 1.25)
	if key == "boulder":
		return rng.randf_range(0.9, 1.25)
	if key == "rock_e" or key == "rock_f":
		return rng.randf_range(3.4, 4.8)
	if key == "rocks_g":
		return rng.randf_range(1.6, 2.3)
	if key.begins_with("rock_"):
		return rng.randf_range(0.55, 0.82)
	return rng.randf_range(0.75, 1.15)


static func _available(props: Dictionary, keys: Array) -> Array:
	var found: Array = []
	for key in keys:
		if props.has(key):
			found.append(key)
	return found


static func _place(batches: Dictionary, props: Dictionary, key: String, pos: Vector3, scale: float, yaw: float) -> void:
	if key == "" or not props.has(key):
		return
	if absf(pos.x) < ROAD_CLEAR:
		pos.x = signf(pos.x) * ROAD_CLEAR
	var node: Node3D = props[key].instantiate()
	node.position = pos
	node.scale = Vector3.ONE * scale
	node.rotation.y = yaw
	_collect_meshes(node, Transform3D.IDENTITY, batches, key)
	node.free()


static func _collect_meshes(node: Node, parent_xform: Transform3D, batches: Dictionary, key: String) -> void:
	var xform := parent_xform
	if node is Node3D:
		xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			var batched := _batch_mesh(mesh_node, key)
			var batch_key := str(batched.get_instance_id())
			if not batches.has(batch_key):
				batches[batch_key] = {"mesh": batched, "xforms": []}
			(batches[batch_key].xforms as Array).append(xform)
	for child in node.get_children():
		_collect_meshes(child, xform, batches, key)


static func _flush_batches(holder: Node3D, batches: Dictionary) -> void:
	for batch_key in batches.keys():
		var entry: Dictionary = batches[batch_key]
		var xforms: Array = entry.xforms
		if xforms.is_empty():
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = entry.mesh
		multimesh.instance_count = xforms.size()
		var origins: Array = holder.get_meta("mesh_origins", [])
		for i in xforms.size():
			var xform: Transform3D = xforms[i]
			multimesh.set_instance_transform(i, xform)
			origins.append(xform.origin)
		holder.set_meta("mesh_origins", origins)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multimesh
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 80.0
		batch.visibility_range_end_margin = 8.0
		holder.add_child(batch)


static func _batch_mesh(mesh_node: MeshInstance3D, key: String) -> Mesh:
	var cache_key := "%s:%s:%s" % [mesh_node.mesh.get_instance_id(), key, mesh_node.material_override.get_instance_id() if mesh_node.material_override else 0]
	if _batch_meshes.has(cache_key):
		return _batch_meshes[cache_key]
	var batched := mesh_node.mesh.duplicate() as Mesh
	for i in batched.get_surface_count():
		var mat := mesh_node.get_active_material(i)
		if mat == null:
			mat = batched.surface_get_material(i)
		if mat is BaseMaterial3D:
			var bm := mat as BaseMaterial3D
			if key == "pachira_leaves":
				batched.surface_set_material(i, _pachira_material(bm))
			elif bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				batched.surface_set_material(i, _leaf_material(bm))
			else:
				batched.surface_set_material(i, bm)
	_batch_meshes[cache_key] = batched
	return batched


static func _leaf_material(source: BaseMaterial3D) -> BaseMaterial3D:
	var key := source.get_instance_id()
	if _leaf_mats.has(key):
		return _leaf_mats[key]
	var painted := source.duplicate() as BaseMaterial3D
	painted.cull_mode = BaseMaterial3D.CULL_DISABLED
	painted.albedo_color = Color(1.12, 1.22, 1.04)
	if painted.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		painted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		painted.alpha_scissor_threshold = 0.35
	_leaf_mats[key] = painted
	return painted


static func _pachira_material(source: BaseMaterial3D) -> BaseMaterial3D:
	var key := source.get_instance_id()
	if _pachira_mats.has(key):
		return _pachira_mats[key]
	var painted := source.duplicate() as BaseMaterial3D
	painted.albedo_color = Color(2.15, 2.35, 1.7)
	painted.cull_mode = BaseMaterial3D.CULL_DISABLED
	painted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	painted.alpha_scissor_threshold = 0.32
	_pachira_mats[key] = painted
	return painted
