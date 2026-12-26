extends RefCounted
## El ichu lleva cada hoja una sola vez, y no pierde ninguna por el camino.

const MODELS: Array[String] = ["pch_ichu_a.glb", "pch_ichu_b.glb"]


func test_single_sided_keeps_half_the_faces() -> bool:
	var ok: bool = true
	for source: Mesh in _tufts():
		var thin: ArrayMesh = ThinLeaf.single_sided(source)
		ok = ok and _face_count(thin) * 2 == _face_count(source)
	return ok


func test_single_sided_keeps_every_blade() -> bool:
	var ok: bool = true
	for source: Mesh in _tufts():
		var thin: ArrayMesh = ThinLeaf.single_sided(source)
		# Cada hoja tiene su punta: si faltara una, faltaría su vértice.
		var before: Dictionary[Vector3i, bool] = _corners(source)
		var after: Dictionary[Vector3i, bool] = _corners(thin)
		ok = ok and not before.is_empty() and after.size() == before.size()
	return ok


func _tufts() -> Array[Mesh]:
	return ArrabalNature._meshes(MODELS)


func _face_count(mesh: Mesh) -> int:
	var order: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	return order.size() / 3


func _corners(mesh: Mesh) -> Dictionary[Vector3i, bool]:
	var result: Dictionary[Vector3i, bool] = {}
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point: Vector3 in points:
		result[Vector3i((point * 10000.0).round())] = true
	return result
