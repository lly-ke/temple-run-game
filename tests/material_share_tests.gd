extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var TrackScript = load("res://scripts/track.gd")
	var Scenery = load("res://scripts/scenery.gd")
	var track = TrackScript.new()
	root.add_child(track)
	track._load_props()
	var holder := Node3D.new()
	root.add_child(holder)
	Scenery.spawn_segment(holder, track.props, 17, 2)
	var shared := {}
	var counts := {"painted": 0, "batches": 0}
	_collect(holder, shared, counts)
	var painted: int = counts.painted
	_expect(counts.batches >= 8, "segment should draw roadside in shared batches, got %d" % counts.batches)
	_expect(painted >= 8, "segment should paint several leaf materials, got %d" % painted)
	var unique := shared.size()
	_expect(unique < painted, "painted leaf materials should be shared, unique %d painted %d" % [unique, painted])
	if failures == 0:
		print("MATERIAL_SHARE_TESTS_PASSED")
		quit(0)
	else:
		print("MATERIAL_SHARE_TESTS_FAILED ", failures)
		quit(1)


func _collect(n: Node, shared: Dictionary, counts: Dictionary) -> void:
	if n is MultiMeshInstance3D:
		var batch := n as MultiMeshInstance3D
		if batch.multimesh != null and batch.multimesh.mesh != null:
			counts.batches = int(counts.batches) + 1
			var mesh: Mesh = batch.multimesh.mesh
			for i in mesh.get_surface_count():
				var mat = mesh.surface_get_material(i)
				if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					counts.painted = int(counts.painted) + batch.multimesh.instance_count
					shared[mat.get_instance_id()] = true
	for child in n.get_children():
		_collect(child, shared, counts)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		print("FAIL ", message)
