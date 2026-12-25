extends RefCounted
## El aspecto de la llacta respeta la maqueta: cada casa tapa su colisión y mira a
## la plaza, y ni la calle ni los telares se meten en una casa.

const STEP: float = 0.5


func test_houses_cover_their_boxes_and_face_the_plaza() -> bool:
	var houses: Array[NeighborhoodArt.Building] = LlactaArt.houses()
	var ok: bool = houses.size() == 17
	for house: NeighborhoodArt.Building in houses:
		var model: Vector3 = CuscoBlockout.HOUSE_SIZE * house.grow
		ok = ok and absf(model.x - house.size.x) < 0.2 and absf(model.z - house.size.z) < 0.2
		var door: Vector3 = Basis(Vector3.UP, house.turn) * Vector3.BACK
		ok = ok and Vector2(door.x, door.z).dot(-house.at.normalized()) > 0.99
	return ok


func test_lanes_stay_out_of_houses() -> bool:
	var ok: bool = true
	for lane: PackedVector2Array in LlactaArt.lanes():
		for index: int in range(lane.size() - 1):
			var steps: int = maxi(ceili(lane[index].distance_to(lane[index + 1]) / STEP), 1)
			for step: int in steps + 1:
				var at: Vector2 = lane[index].lerp(lane[index + 1], float(step) / float(steps))
				if _is_in_house(at, 0.0):
					printerr("Llacta: la calle entra en una casa en %s" % at)
					ok = false
	return ok


func test_looms_stand_in_the_open() -> bool:
	var ok: bool = true
	for loom: Vector3 in LlactaArt.LOOMS:
		ok = ok and not _is_in_house(Vector2(loom.x, loom.y), 0.8)
	return ok


## El centro opaco no pierde suelo ni llega al borde roto, donde se ve la hierba.
func test_plaza_core_is_solid_and_rim_blends() -> bool:
	var radius: float = LlactaBlockout.PLAZA_RADIUS
	var flat: Callable = func(_x: float, _z: float) -> float: return 0.0
	var plaza: MeshInstance3D = MeshInstance3D.new()
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		BlockoutKit.disk_arrays(radius, 0.1, flat, 64, 8, Vector2(5.0, -3.0))
	)
	plaza.mesh = mesh
	var before: int = mesh.surface_get_array_len(0)
	SurfaceMaterials.cover_plaza(plaza, Vector2(5.0, -3.0), radius)
	var split: ArrayMesh = plaza.mesh as ArrayMesh
	var ok: bool = split.get_surface_count() == 2
	ok = ok and split.surface_get_array_len(0) + split.surface_get_array_len(1) == before
	var core: PackedVector3Array = split.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ok = ok and not core.is_empty()
	for point: Vector3 in core:
		var reach: float = Vector2(point.x, point.z).distance_to(Vector2(5.0, -3.0))
		ok = ok and reach <= radius - SurfaceMaterials.PLAZA_RIM + 0.01
	plaza.free()
	return ok


func _is_in_house(at: Vector2, margin: float) -> bool:
	for house: NeighborhoodArt.Building in LlactaArt.houses():
		var away: Vector2 = (at - house.at).rotated(house.turn).abs()
		if away.x < house.size.x * 0.5 + margin and away.y < house.size.z * 0.5 + margin:
			return true
	return false
