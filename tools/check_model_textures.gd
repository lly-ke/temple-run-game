extends SceneTree

func _init() -> void:
	var failures := 0
	var checks := {
		"res://assets/models/rock_a.glb": ["rock_moss_set_01"],
		"res://assets/models/anthurium.glb": ["anthurium_botany_01"],
		"res://assets/models/tree_island_a.glb": ["island_tree_01"],
		"res://assets/models/temple.glb": ["mossy_sandstone", "stone_wall_05"],
		"res://assets/models/torch.glb": ["stone_wall_05"],
	}
	for path in checks.keys():
		var packed = load(path)
		if packed == null:
			print("FAIL load ", path)
			failures += 1
			continue
		var node = packed.instantiate()
		var found := {}
		_collect(node, found)
		for mat_name in checks[path]:
			var tex = found.get(mat_name)
			if tex == null:
				print("FAIL ", path, " ", mat_name, " missing albedo")
				failures += 1
			else:
				print("OK ", path, " ", mat_name, " ", tex)
		node.free()
	if failures == 0:
		print("MODEL_TEXTURES_OK")
		quit(0)
	else:
		print("MODEL_TEXTURES_FAILED ", failures)
		quit(1)


func _collect(n: Node, found: Dictionary) -> void:
	if n is MeshInstance3D:
		var mesh: Mesh = n.mesh
		var count := mesh.get_surface_count() if mesh else 0
		for i in count:
			var mat = n.get_active_material(i)
			if mat == null and mesh:
				mat = mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				found[mat.resource_name] = (mat as BaseMaterial3D).albedo_texture
	for child in n.get_children():
		_collect(child, found)
