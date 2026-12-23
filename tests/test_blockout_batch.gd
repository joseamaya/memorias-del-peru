extends RefCounted
## Fusión de la estática del blockout (F4 4.2.12): menos mallas a la vista con la
## misma geometría, el mismo color y las mismas colisiones.

const RED: Color = Color(0.8, 0.2, 0.1)


func _spawn() -> Node3D:
	var root: Node3D = Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	root.position = Vector3(500.0, 10.0, -300.0)
	return root


func _visible_meshes(root: Node3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.visible:
			result.append(mesh)
	return result


func _box(root: Node3D, at: Vector3, color: Color = RED) -> Node3D:
	var turned: Basis = Basis(Vector3.UP, PI * 0.5)
	return BlockoutKit.add_box(root, Vector3(4.0, 2.0, 1.0), at, color, true, turned, "Casa")


func test_merges_near_pieces_and_keeps_shape() -> bool:
	var root: Node3D = _spawn()
	_box(root, Vector3(0.0, 1.0, 0.0))
	_box(root, Vector3(10.0, 1.0, 0.0), Color.BLUE)
	var merged: int = BlockoutBatch.merge(root)
	var meshes: Array[MeshInstance3D] = _visible_meshes(root)
	var ok: bool = merged == 2 and meshes.size() == 1
	# Giradas un cuarto de vuelta: 1 m en X y 4 m en Z.
	var box: AABB = meshes[0].get_aabb()
	ok = ok and box.is_equal_approx(AABB(Vector3(-0.5, 0.0, -2.0), Vector3(11.0, 2.0, 4.0)))
	var colors: PackedColorArray = meshes[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	ok = ok and absf(colors[0].r - RED.r) < 0.01 and absf(colors[0].g - RED.g) < 0.01
	ok = ok and root.find_children("*", "StaticBody3D", true, false).size() == 2
	root.free()
	return ok


func test_far_pieces_stay_apart() -> bool:
	var root: Node3D = _spawn()
	_box(root, Vector3.ZERO)
	_box(root, Vector3(BlockoutBatch.CELL * 1.2, 0.0, 0.0))
	BlockoutBatch.merge(root)
	var ok: bool = _visible_meshes(root).size() == 2
	root.free()
	return ok


func test_leaves_special_pieces_alone() -> bool:
	var root: Node3D = _spawn()
	var kept: Node3D = _box(root, Vector3.ZERO)
	var dark: Node3D = _box(root, Vector3(5.0, 0.0, 0.0))
	var flat: MeshInstance3D = dark.get_child(0) as MeshInstance3D
	(flat.material_override as StandardMaterial3D).shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)
	var floor_piece: Node3D = _box(root, Vector3(9.0, 0.0, 0.0))
	(floor_piece.get_child(0) as MeshInstance3D).cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	var keep: Array[Node] = [kept]
	var ok: bool = BlockoutBatch.merge(root, keep) == 0 and _visible_meshes(root).size() == 3
	root.free()
	return ok
