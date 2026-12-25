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


func _is_in_house(at: Vector2, margin: float) -> bool:
	for house: NeighborhoodArt.Building in LlactaArt.houses():
		var away: Vector2 = (at - house.at).rotated(house.turn).abs()
		if away.x < house.size.x * 0.5 + margin and away.y < house.size.z * 0.5 + margin:
			return true
	return false
