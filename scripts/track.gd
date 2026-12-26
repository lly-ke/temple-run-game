extends Node3D

const Materials := preload("res://scripts/materials.gd")
const KEEP_BEHIND := 1
const KEEP_AHEAD := 4

var rules
var seed_value := 1
var segments := {}
var props := {}
var coin_scene_mat: StandardMaterial3D
var temple: Node3D


func setup(run_rules, run_seed: int) -> void:
	rules = run_rules
	seed_value = run_seed
	coin_scene_mat = Materials.gold()
	_load_props()
	_spawn_temple()
	_spawn_start_plaza()
	_spawn_water()
	ensure_around(0.0)


func ensure_around(distance: float) -> void:
	var current := int(floor(distance / rules.SEGMENT_LENGTH))
	for index in range(current - KEEP_BEHIND, current + KEEP_AHEAD + 1):
		if index >= 0 and not segments.has(index):
			_spawn_segment(index)
	var stale: Array = []
	for index in segments.keys():
		if int(index) < current - KEEP_BEHIND - 1:
			stale.append(index)
	for index in stale:
		segments[index].queue_free()
		segments.erase(index)


func spin_coins(delta: float) -> void:
	for coin in get_tree().get_nodes_in_group("coin"):
		if coin is Node3D and coin.visible:
			coin.rotate_y(delta * 3.2)


func _load_props() -> void:
	var names := {
		"fern": "fern.glb",
		"anthurium": "anthurium.glb",
		"calathea": "calathea.glb",
		"shrub": "shrub.glb",
		"pachira_bark": "pachira_bark.glb",
		"pachira_leaves": "pachira_leaves.glb",
		"tree_a": "tree_island_a.glb",
		"tree_b": "tree_island_b.glb",
		"tree_c": "tree_small.glb",
		"rock_a": "rock_a.glb",
		"rock_b": "rock_b.glb",
		"rock_c": "rock_c.glb",
		"rock_d": "rock_d.glb",
		"rock_face": "rock_face.glb",
		"roots": "roots.glb",
		"coin": "coin.glb",
		"torch": "torch.glb",
	}
	for key in names.keys():
		var path := "res://assets/models/%s" % names[key]
		if ResourceLoader.exists(path):
			props[key] = load(path)


func _spawn_temple() -> void:
	var path := "res://assets/models/temple.glb"
	if not ResourceLoader.exists(path):
		return
	temple = (load(path) as PackedScene).instantiate()
	# Facade faces the runner. The temple sits behind the start so the endless path stays clear.
	temple.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	temple.position = Vector3(0.0, 0.0, -12.84)
	add_child(temple)


func _spawn_start_plaza() -> void:
	var stone := Materials.pbr("stone_wall_05", 1.6, 0.08)
	var cobble := Materials.pbr("cobblestone_floor_04", 2.2, 0.4)
	_solid_box(self, Vector3(16.5, 0.5, 16.0), Vector3(0.0, -0.28, 7.2), stone)
	_solid_box(self, Vector3(4.2, 0.36, 8.0), Vector3(0.0, -0.18, 3.2), cobble)


func _spawn_water() -> void:
	var water := MeshInstance3D.new()
	water.name = "Water"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(80.0, 220.0)
	water.mesh = mesh
	water.material_override = Materials.water()
	water.position = Vector3(0.0, -3.4, -70.0)
	add_child(water)


func _spawn_segment(index: int) -> void:
	var data: Dictionary = rules.segment_for(seed_value, index)
	var root := Node3D.new()
	root.name = "Segment_%d" % index
	root.position = Vector3(0.0, 0.0, -float(index) * rules.SEGMENT_LENGTH)
	add_child(root)
	segments[index] = root

	var cobble := Materials.pbr("cobblestone_floor_04", 2.4, 0.55)
	var stone := Materials.pbr("stone_wall_05", 1.4, 0.12)
	var leaves := Materials.pbr("forest_leaves_02", 3.0)
	var mud := Materials.pbr("mud_forest", 2.6)
	var rock := Materials.pbr("mossy_rock", 1.6, 0.08)
	var wood := Materials.pbr("wood_planks", 1.2)

	var length: float = rules.SEGMENT_LENGTH
	var gap := str(data.kind) == "gap"
	if gap:
		_solid_box(root, Vector3(3.7, 0.36, 6.2), Vector3(0.0, -0.18, -3.1), cobble)
		_solid_box(root, Vector3(3.7, 0.36, 6.2), Vector3(0.0, -0.18, -12.9), cobble)
		_visual_box(root, Vector3(3.5, 0.18, 0.28), Vector3(0.0, -0.02, -6.25), stone)
		_visual_box(root, Vector3(3.5, 0.18, 0.28), Vector3(0.0, -0.02, -9.75), stone)
	else:
		_solid_box(root, Vector3(3.7, 0.36, length), Vector3(0.0, -0.18, -length * 0.5), cobble)

	_solid_box(root, Vector3(0.28, 0.34, length), Vector3(-1.95, 0.05, -length * 0.5), stone)
	_solid_box(root, Vector3(0.28, 0.34, length), Vector3(1.95, 0.05, -length * 0.5), stone)
	_solid_box(root, Vector3(5.2, 0.5, length), Vector3(-4.7, -0.42, -length * 0.5), leaves)
	_solid_box(root, Vector3(5.2, 0.5, length), Vector3(4.7, -0.42, -length * 0.5), mud)
	_solid_box(root, Vector3(3.4, 4.2, length), Vector3(-8.4, -2.3, -length * 0.5), rock)
	_solid_box(root, Vector3(3.4, 4.2, length), Vector3(8.4, -2.3, -length * 0.5), rock)

	for hazard in data.hazards:
		_spawn_hazard(root, hazard, stone, wood)
	for coin in data.coins:
		_spawn_coin(root, coin)
	_spawn_torch(root, -2.35, -3.2)
	_spawn_torch(root, 2.35, -11.4)
	_spawn_scenery(root, index)


func _spawn_hazard(root: Node3D, hazard: Dictionary, stone: Material, wood: Material) -> void:
	var kind := str(hazard.kind)
	if kind == "gap":
		return
	var lane_x: float = rules.lane_x(int(hazard.lane))
	var z := -float(hazard.z)
	if kind == "barrier":
		var area := _hazard_area(kind, Vector3(0.85, 0.72, 0.55), Vector3(lane_x, 0.36, z))
		root.add_child(area)
		_visual_box(area, Vector3(0.85, 0.72, 0.55), Vector3.ZERO, stone)
	elif kind == "overhead":
		var area := _hazard_area(kind, Vector3(1.05, 0.85, 0.4), Vector3(lane_x, 1.45, z))
		root.add_child(area)
		_visual_box(area, Vector3(1.15, 0.22, 0.38), Vector3.ZERO, wood)
		_visual_box(area, Vector3(0.12, 1.45, 0.12), Vector3(-0.48, -0.7, 0.0), stone)
		_visual_box(area, Vector3(0.12, 1.45, 0.12), Vector3(0.48, -0.7, 0.0), stone)


func _spawn_coin(root: Node3D, coin: Dictionary) -> void:
	var area := Area3D.new()
	area.add_to_group("coin")
	area.position = Vector3(rules.lane_x(int(coin.lane)), 0.72, -float(coin.z))
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.38
	shape.shape = sphere
	area.add_child(shape)
	if props.has("coin"):
		var model: Node3D = props.coin.instantiate()
		model.scale = Vector3.ONE * 1.15
		_set_shadows(model, false)
		area.add_child(model)
	else:
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.16
		cyl.bottom_radius = 0.16
		cyl.height = 0.04
		mesh.mesh = cyl
		mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mesh.material_override = coin_scene_mat
		area.add_child(mesh)
	root.add_child(area)


func _spawn_torch(root: Node3D, x: float, z: float) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(x, 0.0, z)
	root.add_child(holder)
	if props.has("torch"):
		var model: Node3D = props.torch.instantiate()
		_hide_named(model, "Flame")
		holder.add_child(model)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 2.4
	light.omni_range = 7.0
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 8.0
	var bowl_top := 0.76
	if holder.get_child_count() > 0:
		var measured := _mesh_top(holder, "Bowl")
		if measured > 0.4:
			bowl_top = measured
	light.position = Vector3(0.0, bowl_top + 0.28, 0.0)
	holder.add_child(light)
	holder.add_child(_make_flame(bowl_top))
	_set_shadows(holder, false)


func _make_flame(bowl_top: float) -> Node3D:
	var flame := Node3D.new()
	flame.name = "TorchFlame"
	flame.add_to_group("torch_flame")
	var height := 0.58
	var width := 0.26
	flame.position = Vector3(0.0, bowl_top + height * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/torch_flame.gdshader")
	mat.set_shader_parameter("phase", randf() * TAU)
	for yaw in [0.0, 90.0]:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(width, height)
		card.mesh = quad
		card.material_override = mat
		card.rotation_degrees = Vector3(0.0, yaw, 0.0)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.add_child(card)
	return flame


func _mesh_top(node: Node, token: String) -> float:
	var top := -INF
	if node is MeshInstance3D and str(node.name).contains(token):
		var mesh_node := node as MeshInstance3D
		var box := mesh_node.transform * mesh_node.get_aabb()
		var parent := mesh_node.get_parent()
		while parent is Node3D and parent != node:
			box = (parent as Node3D).transform * box
			parent = parent.get_parent()
		top = box.position.y + box.size.y
	for child in node.get_children():
		top = max(top, _mesh_top(child, token))
	return top


func _spawn_scenery(root: Node3D, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("scenery:%d:%d" % [seed_value, index])
	var trees := ["tree_a", "tree_b", "tree_c"]
	var plants := ["fern", "anthurium", "calathea", "shrub"]
	var rocks := ["rock_a", "rock_b", "rock_c", "rock_d"]
	for side in [-1.0, 1.0]:
		_instance(root, trees[rng.randi_range(0, trees.size() - 1)], Vector3(side * rng.randf_range(5.4, 7.2), -0.2, -rng.randf_range(2.0, 14.0)), rng.randf_range(0.9, 1.25), rng.randf() * TAU)
		_instance(root, plants[rng.randi_range(0, plants.size() - 1)], Vector3(side * rng.randf_range(3.1, 4.2), -0.15, -rng.randf_range(1.0, 15.0)), rng.randf_range(1.15, 1.7), rng.randf() * TAU)
		_instance(root, plants[rng.randi_range(0, plants.size() - 1)], Vector3(side * rng.randf_range(3.3, 4.6), -0.15, -rng.randf_range(1.0, 15.0)), rng.randf_range(1.0, 1.5), rng.randf() * TAU)
		if rng.randf() > 0.35:
			_instance(root, rocks[rng.randi_range(0, rocks.size() - 1)], Vector3(side * rng.randf_range(3.6, 5.4), -0.45, -rng.randf_range(1.0, 15.0)), rng.randf_range(0.7, 1.05), rng.randf() * TAU)
		if index % 2 == 0:
			_instance(root, "rock_face", Vector3(side * 9.4, -3.2, -8.0), rng.randf_range(1.1, 1.4), side * 0.8)
		if index % 3 == 1:
			_instance(root, "pachira_bark", Vector3(side * 4.8, -0.2, -7.5), 1.15, rng.randf() * TAU)
			_instance(root, "pachira_leaves", Vector3(side * 4.8, -0.2, -7.5), 1.15, rng.randf() * TAU)
		if index % 4 == 2:
			_instance(root, "roots", Vector3(side * 4.4, -0.25, -10.0), 0.7, rng.randf() * TAU)


func _set_shadows(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	for child in node.get_children():
		_set_shadows(child, enabled)


func _set_visibility(node: Node, end_distance: float) -> void:
	if node is GeometryInstance3D:
		var geo := node as GeometryInstance3D
		geo.visibility_range_end = end_distance
		geo.visibility_range_end_margin = 8.0
		geo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for child in node.get_children():
		_set_visibility(child, end_distance)


func _hide_named(node: Node, token: String) -> void:
	if str(node.name).contains(token) and node is Node3D:
		(node as Node3D).visible = false
	for child in node.get_children():
		_hide_named(child, token)


func _instance(root: Node3D, key: String, pos: Vector3, scale: float, yaw: float) -> void:
	if not props.has(key):
		return
	var node: Node3D = props[key].instantiate()
	node.position = pos
	node.scale = Vector3.ONE * scale
	node.rotation.y = yaw
	var keep_shadow := key.begins_with("tree_") or key == "rock_face"
	_set_shadows(node, keep_shadow)
	_set_visibility(node, 64.0)
	root.add_child(node)


func _hazard_area(kind: String, size: Vector3, pos: Vector3) -> Area3D:
	var area := Area3D.new()
	area.add_to_group("hazard")
	area.set_meta("kind", kind)
	area.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area


func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_visual_box(body, size, Vector3.ZERO, mat)
	parent.add_child(body)


func _visual_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = mat
	parent.add_child(mesh)
