extends RefCounted
## Comprueba el muro de blockout que sigue el terreno ([TerrainWall]).
##
## La pirca del arrabal era una caja recta sobre una ladera: quedaba enterrada
## en un extremo, a varios metros en el otro y cerraba el camino principal. La
## prueba usa una ladera sintética del 15 % para fijar las tres garantías: la
## coronación guarda su altura sobre el suelo, la base nunca flota y la
## abertura queda sin malla ni colisión.

const SLOPE: float = 0.15
const LENGTH: float = 84.0
const SIZE: Vector2 = Vector2(0.6, 1.2)
const GAP: Vector2 = Vector2(55.6, 63.6)
const TOLERANCE: float = 0.05


func test_runs_without_gaps_cover_the_wall() -> bool:
	var runs: Array[Vector2] = TerrainWall.runs(LENGTH, [])
	return runs.size() == 1 and runs[0].is_equal_approx(Vector2(0.0, LENGTH))


func test_runs_split_around_a_gap() -> bool:
	var runs: Array[Vector2] = TerrainWall.runs(LENGTH, [GAP])
	if runs.size() != 2:
		return false
	return (
		runs[0].is_equal_approx(Vector2(0.0, GAP.x))
		and runs[1].is_equal_approx(Vector2(GAP.y, LENGTH))
	)


func test_runs_merge_overlapping_and_clamp_gaps() -> bool:
	var gaps: Array[Vector2] = [Vector2(70.0, 120.0), Vector2(-5.0, 4.0), Vector2(60.0, 72.0)]
	var runs: Array[Vector2] = TerrainWall.runs(LENGTH, gaps)
	return runs.size() == 1 and runs[0].is_equal_approx(Vector2(4.0, 60.0))


func test_top_keeps_its_height_over_the_slope() -> bool:
	var wall: Node3D = _build([])
	var ok: bool = true
	var highest: float = -INF
	var lowest: float = INF
	for vertex: Vector3 in _vertices(wall):
		var over: float = vertex.y - _ground(vertex.x, vertex.z)
		highest = maxf(highest, over)
		lowest = minf(lowest, over)
	# La coronación va a 1,2 m del eje; el borde cuesta abajo sube lo que cae
	# el suelo en medio grosor.
	ok = ok and highest <= SIZE.y + SIZE.x * 0.5 * SLOPE + TOLERANCE
	ok = ok and highest >= SIZE.y - TOLERANCE
	ok = ok and lowest <= -TerrainWall.SINK + TOLERANCE
	wall.get_parent().free()
	return ok


func test_base_never_floats() -> bool:
	var wall: Node3D = _build([])
	var ok: bool = true
	for vertex: Vector3 in _vertices(wall):
		var over: float = vertex.y - _ground(vertex.x, vertex.z)
		# Solo hay dos alturas por sección: la base, hundida, y la coronación.
		if over < SIZE.y * 0.5 and over > -TerrainWall.SINK + SIZE.x * SLOPE + TOLERANCE:
			ok = false
	wall.get_parent().free()
	return ok


func test_gap_has_no_mesh_and_no_collision() -> bool:
	var wall: Node3D = _build([GAP])
	var ok: bool = true
	for vertex: Vector3 in _vertices(wall):
		if vertex.z > GAP.x + TOLERANCE and vertex.z < GAP.y - TOLERANCE:
			ok = false
	var body: StaticBody3D = wall.get_node("Body") as StaticBody3D
	for child: Node in body.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		var box: BoxShape3D = shape.shape as BoxShape3D
		var half: float = box.size.x * 0.5
		var center: float = shape.position.z
		if center + half > GAP.x + 0.2 and center - half < GAP.y - 0.2:
			ok = false
	wall.get_parent().free()
	return ok


func test_wall_is_one_mesh_and_one_body() -> bool:
	var wall: Node3D = _build([GAP])
	var meshes: int = wall.find_children("*", "MeshInstance3D", true, false).size()
	var bodies: int = wall.find_children("*", "StaticBody3D", true, false).size()
	var shapes: int = wall.get_node("Body").get_child_count()
	var expected: int = ceili(GAP.x / TerrainWall.STEP) + ceili((LENGTH - GAP.y) / TerrainWall.STEP)
	var ok: bool = meshes == 1 and bodies == 1 and shapes == expected
	ok = ok and str(wall.get_meta(&"blockout_kind")) == "Pirca"
	wall.get_parent().free()
	return ok


func test_colliders_follow_the_slope() -> bool:
	var wall: Node3D = _build([])
	var ok: bool = true
	var body: StaticBody3D = wall.get_node("Body") as StaticBody3D
	for child: Node in body.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		var box: BoxShape3D = shape.shape as BoxShape3D
		var top: Vector3 = shape.position + shape.basis.y * (box.size.y * 0.5)
		var over: float = top.y - _ground(top.x, top.z)
		if absf(over - SIZE.y) > 0.1:
			ok = false
	wall.get_parent().free()
	return ok


## Muro a lo largo de +Z sobre una ladera que sube con Z y cae con X.
func _build(gaps: Array[Vector2]) -> Node3D:
	var parent: Node3D = Node3D.new()
	return TerrainWall.build(
		parent, Vector2.ZERO, Vector2(0.0, LENGTH), SIZE, Color.GRAY, _ground, gaps
	)


func _vertices(wall: Node3D) -> PackedVector3Array:
	var instance: MeshInstance3D = wall.get_node("Mesh") as MeshInstance3D
	var arrays: Array = instance.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	return vertices


func _ground(x: float, z: float) -> float:
	return 100.0 + z * SLOPE - x * SLOPE
