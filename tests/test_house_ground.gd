extends RefCounted
## Nadie construye en una cuesta: las casas del Cusco, de la llacta, del caserío y los
## dos refugios de altura están en suelo casi llano, y aplanar el valle no toca Carmenca ni su batalla.

const CITY: Vector3 = Vector3(1200.0, 0.0, 400.0)
const TOWN: Vector3 = Vector3(300.0, 0.0, 0.0)
const MAX_DEGREES: float = 10.0
## Lo más que baja el suelo de una esquina a otra de la casa.
const MAX_DROP: float = 1.2
## Mirador, campamento y sus alrededores, donde se lucha.
const CARMENCA: Array[Vector2] = [
	Vector2(825.0, 325.0), Vector2(787.0, 307.0), Vector2(740.0, 290.0), Vector2(850.0, 330.0)
]


func test_city_houses_stand_on_gentle_ground() -> bool:
	var plans: Array[PackedVector3Array] = CuscoBlockout.house_footprints(CITY)
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for hut: Vector3 in layout.huts:
			var center: Vector3 = CITY + Vector3(hut.x, 0.0, hut.y)
			var plan: PackedVector3Array = PackedVector3Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				plan.append(center + Vector3(corner.x, 0.0, corner.y) * 1.6)
			plans.append(plan)
	return plans.size() > 50 and _all_gentle(plans, CITY)


func test_town_houses_stand_on_gentle_ground() -> bool:
	var spots: Array[Vector2] = [Vector2(LlactaBlockout.OUTER_RADIUS + 2.0, 0.0)]
	for angle: float in LlactaBlockout.OUTER_ANGLES:
		spots.append(Vector2.from_angle(deg_to_rad(angle)) * LlactaBlockout.OUTER_RADIUS)
	for angle: float in LlactaBlockout.INNER_ANGLES:
		spots.append(Vector2.from_angle(deg_to_rad(angle)) * LlactaBlockout.INNER_RADIUS)
	var plans: Array[PackedVector3Array] = []
	for spot: Vector2 in spots:
		var out: Vector2 = spot.normalized()
		var side: Vector2 = out.orthogonal() * LlactaBlockout.HOUSE_SIZE.x * 0.5
		out *= LlactaBlockout.HOUSE_SIZE.z * 0.5
		var plan: PackedVector3Array = PackedVector3Array()
		for corner: Vector2 in [out + side, out - side, -out - side, -out + side]:
			plan.append(TOWN + Vector3(spot.x + corner.x, 0.0, spot.y + corner.y))
		plans.append(plan)
	return plans.size() == 17 and _all_gentle(plans, TOWN)


func test_refuges_stand_on_gentle_ground() -> bool:
	var plans: Array[PackedVector3Array] = [
		_box_plan(Vector3(-680.0, 0.0, 405.0), QuebradaBlockout.REFUGE_SIZE),
		_box_plan(Vector3(-1298.0, 0.0, 112.0), PasoBlockout.REFUGE_SIZE),
	]
	return _all_gentle(plans, Vector3.ZERO)


func test_hamlet_houses_stand_on_gentle_ground() -> bool:
	var origin: Vector3 = CampaignRegion.SECTORS[CaserioArt.LAYOUT.sector]
	var plans: Array[PackedVector3Array] = []
	var count: int = CaserioArt.LAYOUT.homes.size() + CaserioArt.LAYOUT.huts.size()
	var first: int = CaserioArt.LAYOUT.wall_segments().size()
	# Las plantas van en orden: muros, casas y cocinas.
	plans.assign(CaserioArt.LAYOUT.footprints(origin).slice(first, first + count))
	return plans.size() == 7 and _all_gentle(plans, origin)


func test_carmenca_keeps_its_ground() -> bool:
	var ok: bool = true
	for spot: Vector2 in CARMENCA:
		ok = ok and is_zero_approx(ValleyFloor.city_share(spot.x, spot.y))
	return ok and is_equal_approx(ValleyFloor.city_share(CITY.x, CITY.z), 1.0)


func _box_plan(center: Vector3, size: Vector3) -> PackedVector3Array:
	var plan: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		plan.append(center + Vector3(corner.x * size.x, 0.0, corner.y * size.z) * 0.5)
	return plan


func _degrees(region: CampaignRegion, at: Vector3) -> float:
	var east: float = region.height_at(at.x + 3.0, at.z) - region.height_at(at.x - 3.0, at.z)
	var south: float = region.height_at(at.x, at.z + 3.0) - region.height_at(at.x, at.z - 3.0)
	return rad_to_deg(atan(Vector2(east, south).length() / 6.0))


func _all_gentle(plans: Array[PackedVector3Array], origin: Vector3) -> bool:
	var region: CampaignRegion = CampaignRegion.new()
	var ok: bool = true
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
			var spot: Vector3 = center - origin
			print("CUESTA casa %.0f, %.0f: %.0f grados" % [spot.x, spot.z, degrees])
			ok = false
	print("CUESTA construcciones=%d peor=%.1f grados" % [plans.size(), steepest])
	region.free()
	return ok
