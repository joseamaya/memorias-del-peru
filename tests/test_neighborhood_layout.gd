extends RefCounted
## El trazado de los barrios no estorba a lo que ya se juega: anclas, puertas,
## encargos, pircas de misión y bultos de fase quedan libres.

const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const ERRANDS: String = "res://campaigns/01_pachacutec/data/encargos/s1_cusco.tres"
const WALLS: String = "res://campaigns/01_pachacutec/data/pircas/s1_cusco.tres"
## Hueco mínimo para que pase una persona con holgura.
const CLEARANCE: float = 0.9


func test_layouts_load_and_dress_real_houses() -> bool:
	var layouts: Array[NeighborhoodLayout] = NeighborhoodLayout.all()
	var ok: bool = layouts.size() == NeighborhoodLayout.PATHS.size()
	var centers: Array[Vector2] = []
	for footprint: PackedVector3Array in CuscoBlockout.house_footprints(Vector3.ZERO):
		var middle: Vector3 = (footprint[0] + footprint[2]) * 0.5
		centers.append(Vector2(middle.x, middle.z))
	for layout: NeighborhoodLayout in layouts:
		ok = ok and layout.id != &"" and CampaignRegion.SECTORS.has(layout.sector)
		ok = ok and layout.houses.size() > 0
		for house: Vector2 in layout.houses:
			ok = ok and house in centers
		for index: int in layout.smoke:
			ok = ok and index < layout.houses.size()
	return ok


func test_gameplay_points_stay_free() -> bool:
	var points: Dictionary[String, Vector2] = {}
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	for anchor: StringName in population.anchors:
		points["ancla %s" % anchor] = population.anchors[anchor]
	for errand: DailyErrand in (load(ERRANDS) as DailyErrandSet).errands:
		points["origen %s" % errand.id] = errand.from
		points["destino %s" % errand.id] = errand.to
	for wall: WallRepair in (load(WALLS) as WallRepairSet).walls:
		for step: int in 5:
			points["pirca %s %d" % [wall.id, step]] = wall.from.lerp(wall.to, float(step) / 4.0)
	var ok: bool = points.size() > 20
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for title: String in points:
			if layout.is_built_on(points[title], CLEARANCE):
				printerr("Barrio %s: sin sitio en %s" % [layout.id, title])
				ok = false
	return ok


func test_doors_and_houses_stay_free() -> bool:
	var ok: bool = true
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for house: Vector2 in layout.houses:
			for x: float in [-2.75, 0.0, 2.75]:
				for z: float in [-2.0, 0.0, 2.0, 3.2]:
					if layout.is_built_on(house + Vector2(x, z), 0.4):
						printerr("Barrio %s: muro encima de la casa %s" % [layout.id, house])
						ok = false
		for hut: Vector3 in layout.huts:
			var front: Vector2 = Vector2(0.0, 2.4).rotated(-deg_to_rad(hut.z))
			ok = ok and not layout.is_built_on(Vector2(hut.x, hut.y) + front, 0.3)
	return ok


func test_trails_do_not_cross_walls() -> bool:
	var ok: bool = true
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for trail: PackedVector2Array in layout.trails:
			for index: int in range(trail.size() - 1):
				var steps: int = maxi(ceili(trail[index].distance_to(trail[index + 1]) / 0.5), 1)
				for step: int in steps + 1:
					var point: Vector2 = trail[index].lerp(
						trail[index + 1], float(step) / float(steps)
					)
					if layout.is_built_on(point, 0.4):
						printerr("Barrio %s: sendero cortado en %s" % [layout.id, point])
						ok = false
	return ok


func test_saved_position_leaves_the_wall() -> bool:
	var ok: bool = true
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		var spots: Array[Vector2] = []
		for segment: PackedVector2Array in layout.wall_segments():
			spots.append_array([segment[0], (segment[0] + segment[1]) * 0.5])
		for hut: Vector3 in layout.huts:
			spots.append(Vector2(hut.x, hut.y))
		for spot: Vector2 in spots:
			var free: Vector2 = layout.nearest_free(spot)
			ok = ok and not layout.is_built_on(free, 0.4, false) and free.distance_to(spot) < 4.0
		var yard: Vector2 = Vector2(layout.yards[0].x, layout.yards[0].y)
		ok = ok and layout.nearest_free(yard) == yard
	return ok


## Estos puntos están a 170 m de la pirca del taller y salían como metidos en ella.
func test_far_points_are_not_inside_a_wall() -> bool:
	var ok: bool = true
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		for point: Vector2 in [
			Vector2(-100.052040, -89.060944),
			Vector2(-100.047653, -89.060242),
			Vector2(-100.051208, -89.060806)
		]:
			ok = ok and not layout.is_built_on(point, 0.2)
	return ok
