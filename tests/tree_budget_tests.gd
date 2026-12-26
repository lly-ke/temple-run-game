extends SceneTree

const TREE_KEYS := ["tree_island_a", "tree_island_b", "tree_island_c"]
const MAX_TRIS := 200000

var failures := 0


func _init() -> void:
	for key in TREE_KEYS:
		var path := "res://assets/models/%s.glb" % key
		if not ResourceLoader.exists(path):
			_fail("%s is missing" % key)
			continue
		var packed = load(path)
		if packed == null:
			_fail("%s failed to load" % key)
			continue
		var node: Node = packed.instantiate()
		var tris := _tris(node)
		print("TREE_TRIS ", key, " ", tris)
		_expect(tris > 8000, "%s should still have a visible canopy, got %d tris" % [key, tris])
		_expect(tris <= MAX_TRIS, "%s should stay within the roadside triangle budget, got %d" % [key, tris])
		node.free()
	if failures == 0:
		print("TREE_BUDGET_TESTS_PASSED")
		quit(0)
	else:
		print("TREE_BUDGET_TESTS_FAILED ", failures)
		quit(1)


func _tris(n: Node) -> int:
	var tris := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			if arrays.is_empty():
				continue
			var idx = arrays[Mesh.ARRAY_INDEX]
			if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
				tris += (idx as PackedInt32Array).size() / 3
			else:
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				tris += verts.size() / 3
	for child in n.get_children():
		tris += _tris(child)
	return tris


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)
