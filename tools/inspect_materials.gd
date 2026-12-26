extends SceneTree

func _init() -> void:
	for path in [
		"res://assets/models/fern.glb",
		"res://assets/models/tree_island_a.glb",
		"res://assets/models/rock_a.glb",
		"res://assets/models/temple.glb",
		"res://assets/models/torch.glb",
		"res://assets/models/shrub.glb",
	]:
		print("FILE ", path, " exists ", ResourceLoader.exists(path))
		var packed = load(path)
		if packed == null:
			print("  LOAD FAILED")
			continue
		var node = packed.instantiate()
		_dump(node, 0)
		if path.ends_with("temple.glb"):
			print("  TEMPLE_AABB ", _aabb(node, Transform3D.IDENTITY))
		node.free()
	quit()


func _dump(n: Node, depth: int) -> void:
	if n is MeshInstance3D:
		var mesh: Mesh = n.mesh
		var count := mesh.get_surface_count() if mesh else 0
		print("  MESH ", n.name, " surfaces ", count)
		for i in count:
			var mat = n.get_active_material(i)
			if mat == null and mesh:
				mat = mesh.surface_get_material(i)
			print("    surf ", i, " mat ", mat)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				print("      albedo_tex ", bm.albedo_texture, " color ", bm.albedo_color, " transparency ", bm.transparency)
	for child in n.get_children():
		_dump(child, depth + 1)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var local := xf
	if n is Node3D:
		local = xf * (n as Node3D).transform
	var acc := AABB()
	var has := false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		acc = local * (n as MeshInstance3D).get_aabb()
		has = true
	for child in n.get_children():
		var child_box := _aabb(child, local)
		if child_box.size != Vector3.ZERO:
			acc = child_box if not has else acc.merge(child_box)
			has = true
	return acc if has else AABB()
