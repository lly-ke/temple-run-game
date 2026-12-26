extends Node3D

const Materials := preload("res://scripts/materials.gd")
const Scenery := preload("res://scripts/scenery.gd")
const KEEP_BEHIND := 1
const KEEP_AHEAD := 4

var rules
var seed_value := 1
var segments := {}
var props := {}
var coin_scene_mat: StandardMaterial3D
var temple: Node3D
var _side_leaf_mat: StandardMaterial3D


func setup(run_rules, run_seed: int) -> void:
	rules = run_rules
	seed_value = run_seed
	coin_scene_mat = Materials.gold()
	_load_props()
	_spawn_temple()
	_spawn_start_plaza()
	Scenery.spawn_plaza(self, props, seed_value)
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
			coin.rotate_z(delta * 2.6)


func _load_props() -> void:
	var names := {
		"fern": "fern.glb",
		"fern_b": "fern_b.glb",
		"fern_c": "fern_c.glb",
		"anthurium": "anthurium.glb",
		"anthurium_b": "anthurium_b.glb",
		"calathea": "calathea.glb",
		"calathea_b": "calathea_b.glb",
		"shrub": "shrub.glb",
		"shrub_b": "shrub_b.glb",
		"shrub_c": "shrub_c.glb",
		"shrub_d": "shrub_d.glb",
		"shrub_e": "shrub_e.glb",
		"shrub_f": "shrub_f.glb",
		"shrub_g": "shrub_g.glb",
		"bush_a": "bush_a.glb",
		"bush_b": "bush_b.glb",
		"flower_a": "flower_a.glb",
		"weed": "weed.glb",
		"grass_a": "grass_a.glb",
		"grass_b": "grass_b.glb",
		"moss": "moss.glb",
		"moss_b": "moss_b.glb",
		"moss_tall": "moss_tall.glb",
		"pachira_bark": "pachira_bark.glb",
		"pachira_leaves": "pachira_leaves.glb",
		"tree_island_a": "tree_island_a.glb",
		"tree_island_b": "tree_island_b.glb",
		"tree_small": "tree_small.glb",
		"tree_island_c": "tree_island_c.glb",
		"rock_a": "rock_a.glb",
		"rock_b": "rock_b.glb",
		"rock_c": "rock_c.glb",
		"rock_d": "rock_d.glb",
		"rock_e": "rock_e.glb",
		"rock_f": "rock_f.glb",
		"rock_g": "rock_g.glb",
		"rock_h": "rock_h.glb",
		"boulder": "boulder.glb",
		"rocks_g": "rocks_g.glb",
		"rock_face": "rock_face.glb",
		"rock_face_b": "rock_face_b.glb",
		"roots": "roots.glb",
		"roots_b": "roots_b.glb",
		"stump": "stump.glb",
		"stump_b": "stump_b.glb",
		"dead_trunk": "dead_trunk.glb",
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
	var leaves := _side_leaves()
	_visual_box(self, Vector3(6.1, 0.08, 16.0), Vector3(-5.15, -0.01, 7.2), leaves)
	_visual_box(self, Vector3(6.1, 0.08, 16.0), Vector3(5.15, -0.01, 7.2), leaves)


func _side_leaves() -> StandardMaterial3D:
	if _side_leaf_mat == null:
		_side_leaf_mat = Materials.pbr("forest_leaves_02", 1.7).duplicate() as StandardMaterial3D
		_side_leaf_mat.albedo_color = Color(0.86, 0.98, 0.78)
	return _side_leaf_mat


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
	var leaves := _side_leaves()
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
	_solid_box(root, Vector3(11.2, 0.5, length), Vector3(-7.5, -0.42, -length * 0.5), leaves)
	_solid_box(root, Vector3(11.2, 0.5, length), Vector3(7.5, -0.42, -length * 0.5), leaves)

	for hazard in data.hazards:
		_spawn_hazard(root, hazard, stone, wood)
	for coin in data.coins:
		_spawn_coin(root, coin)
	_spawn_torch(root, -2.35, -3.2)
	_spawn_torch(root, 2.35, -11.4)
	Scenery.spawn_segment(root, props, seed_value, index)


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
	area.position = Vector3(rules.lane_x(int(coin.lane)), 0.92, -float(coin.z))
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.24
	shape.shape = sphere
	area.add_child(shape)
	if props.has("coin"):
		var model: Node3D = props.coin.instantiate()
		# The struck coin is authored at 3 cm and already faces the runner.
		model.scale = Vector3.ONE * (0.42 / 0.03)
		_set_shadows(model, false)
		area.add_child(model)
	else:
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.21
		cyl.bottom_radius = 0.21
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
