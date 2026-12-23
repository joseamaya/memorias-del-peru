extends RefCounted
## [MeshPile] une mallas sin perder caras, sitio ni orientación.


func test_joined_boxes_keep_place_and_faces() -> bool:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(2.0, 1.0, 4.0)
	var pile: MeshPile = MeshPile.new()
	pile.add(MeshPile.arrays_of(box))
	var turned: Transform3D = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.0, 0.0, 0.0))
	pile.add(MeshPile.arrays_of(box), turned)
	var mesh: ArrayMesh = pile.to_mesh()
	var bounds: AABB = mesh.get_aabb()
	var ok: bool = mesh.get_faces().size() == box.get_faces().size() * 2
	ok = ok and bounds.position.is_equal_approx(Vector3(-1.0, -0.5, -2.0))
	return ok and bounds.end.is_equal_approx(Vector3(12.0, 0.5, 2.0))


func test_normals_turn_with_the_piece() -> bool:
	var plane: PlaneMesh = PlaneMesh.new()
	var pile: MeshPile = MeshPile.new()
	pile.add(plane.get_mesh_arrays(), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.UP * 5.0))
	var normals: PackedVector3Array = pile.to_arrays()[Mesh.ARRAY_NORMAL]
	var ok: bool = normals.size() > 0
	for normal: Vector3 in normals:
		ok = ok and normal.distance_to(Vector3.BACK) < 0.001
	return ok


func test_pieces_without_index_can_be_joined() -> bool:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var pile: MeshPile = MeshPile.new()
	pile.add(arrays)
	pile.add(arrays, Transform3D(Basis.IDENTITY, Vector3.UP))
	var indices: PackedInt32Array = pile.to_arrays()[Mesh.ARRAY_INDEX]
	return indices == PackedInt32Array([0, 1, 2, 3, 4, 5])
