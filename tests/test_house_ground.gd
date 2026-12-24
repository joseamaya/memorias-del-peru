extends RefCounted
## Nadie construye en una cuesta: las casas y las cocinas del Cusco están en
## suelo casi llano, y aplanar el valle no toca Carmenca ni su batalla.

const CITY: Vector3 = Vector3(1200.0, 0.0, 400.0)
const MAX_DEGREES: float = 10.0
## Lo más que baja el suelo de una esquina a otra de la casa.
const MAX_DROP: float = 1.2
## Mirador, campamento y sus alrededores, donde se lucha.
const CARMENCA: Array[Vector2] = [
	Vector2(825.0, 325.0), Vector2(787.0, 307.0), Vector2(740.0, 290.0), Vector2(850.0, 330.0)
]


func test_city_houses_stand_on_gentle_ground() -> bool:
	var region: CampaignRegion = CampaignRegion.new()
	var plans: Array[PackedVector3Array] = CuscoBlockout.house_footprints(CITY)
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for hut: Vector3 in layout.huts:
			var center: Vector3 = CITY + Vector3(hut.x, 0.0, hut.y)
			var plan: PackedVector3Array = PackedVector3Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				plan.append(center + Vector3(corner.x, 0.0, corner.y) * 1.6)
			plans.append(plan)
	var ok: bool = plans.size() > 50
	var steepest: float = 0.0
	for plan: PackedVector3Array in plans:
		var low: float = INF
		var high: float = -INF
		var center: Vector3 = Vector3.ZERO
		for corner: Vector3 in plan:
			var height: float = region.height_at(corner.x, corner.z)
			low = minf(low, height)
			high = maxf(high, height)
			center += corner * 0.25
		var degrees: float = _degrees(region, center)
		steepest = maxf(steepest, degrees)
		if degrees > MAX_DEGREES or high - low > MAX_DROP:
			var spot: Vector3 = center - CITY
			print("CUESTA casa %.0f, %.0f: %.0f grados" % [spot.x, spot.z, degrees])
			ok = false
	print("CUESTA construcciones=%d peor=%.1f grados" % [plans.size(), steepest])
	region.free()
	return ok


func test_carmenca_keeps_its_ground() -> bool:
	var ok: bool = true
	for spot: Vector2 in CARMENCA:
		ok = ok and is_zero_approx(ValleyFloor.city_share(spot.x, spot.y))
	return ok and is_equal_approx(ValleyFloor.city_share(CITY.x, CITY.z), 1.0)


func _degrees(region: CampaignRegion, at: Vector3) -> float:
	var east: float = region.height_at(at.x + 3.0, at.z) - region.height_at(at.x - 3.0, at.z)
	var south: float = region.height_at(at.x, at.z + 3.0) - region.height_at(at.x, at.z - 3.0)
	return rad_to_deg(atan(Vector2(east, south).length() / 6.0))
