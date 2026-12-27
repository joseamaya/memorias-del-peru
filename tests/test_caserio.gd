extends RefCounted
## El caserío del camino: ninguna casa pisa otra, las puertas y los senderos quedan
## libres, y el corral y el camino están a su alcance.

const LAYOUT: NeighborhoodLayout = CaserioArt.LAYOUT
## Hueco del corral, en coordenadas del sector.
const GATE: Vector2 = Vector2(-28.5, 30.3)
const POI: PoiDefinition = preload("res://campaigns/01_pachacutec/data/pois/poi_33.tres")
const PASO: CampaignRoute = preload(
	"res://campaigns/01_pachacutec/data/routes/r2_ruta_del_paso.tres"
)


func test_nothing_overlaps() -> bool:
	var plans: Array[PackedVector2Array] = LAYOUT.outlines(0.3)
	var solid: int = LAYOUT.wall_segments().size()
	var ok: bool = LAYOUT.homes.size() == 5
	for index: int in range(solid, plans.size()):
		for other: int in index:
			if not Geometry2D.intersect_polygons(plans[index], plans[other]).is_empty():
				printerr("Caserío: se pisan las plantas %d y %d" % [index, other])
				ok = false
	return ok


func test_doors_open_onto_free_ground() -> bool:
	var ok: bool = true
	for home: Vector3 in LAYOUT.homes:
		ok = _is_clear(home, NeighborhoodLayout.HOME_SIZE.z * 0.5) and ok
	for hut: Vector3 in LAYOUT.huts:
		ok = _is_clear(hut, NeighborhoodLayout.HUT_SIZE.z * 0.5) and ok
	return ok


func test_trails_are_not_blocked() -> bool:
	var ok: bool = true
	for trail: PackedVector2Array in LAYOUT.trails:
		for index: int in range(trail.size() - 1):
			var steps: int = maxi(ceili(trail[index].distance_to(trail[index + 1]) / 0.5), 1)
			for step: int in steps + 1:
				var at: Vector2 = trail[index].lerp(trail[index + 1], float(step) / float(steps))
				if LAYOUT.is_built_on(at, 0.4):
					printerr("Caserío: sendero cortado en %s" % at)
					ok = false
	return ok


func test_trails_reach_the_pen_and_the_road() -> bool:
	var origin: Vector3 = CampaignRegion.SECTORS[LAYOUT.sector]
	var pen: float = INF
	var road: float = INF
	for trail: PackedVector2Array in LAYOUT.trails:
		var end: Vector2 = trail[trail.size() - 1]
		pen = minf(pen, end.distance_to(GATE))
		var world: Vector2 = end + Vector2(origin.x, origin.z)
		for index: int in range(PASO.points.size() - 1):
			var from: Vector2 = Vector2(PASO.points[index].x, PASO.points[index].z)
			var to: Vector2 = Vector2(PASO.points[index + 1].x, PASO.points[index + 1].z)
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(world, from, to)
			road = minf(road, near.distance_to(world))
	print("CASERÍO sendero a %.1f m del corral y %.1f m del camino" % [pen, road])
	return pen < 1.0 and road < 2.0


## Una partida guardada aquí antes de que hubiera casas no deja a nadie encerrado.
func test_saved_position_leaves_the_house() -> bool:
	var region: CampaignRegion = CampaignRegion.new()
	var origin: Vector3 = CampaignRegion.SECTORS[LAYOUT.sector]
	var ok: bool = true
	for home: Vector3 in LAYOUT.homes + LAYOUT.huts:
		var inside: Vector3 = origin + Vector3(home.x, 0.0, home.y)
		var out: Vector3 = NeighborhoodLayout.step_out(inside, region)
		if LAYOUT.is_built_on(Vector2(out.x - origin.x, out.z - origin.z), 0.4, false):
			printerr("Caserío: encerrado en %s" % home)
			ok = false
	region.free()
	return ok


func test_it_is_discovered_from_the_yard() -> bool:
	var origin: Vector3 = CampaignRegion.SECTORS[LAYOUT.sector]
	var at: Vector2 = Vector2(POI.position.x - origin.x, POI.position.z - origin.z)
	return POI.sector == LAYOUT.sector and at.is_equal_approx(CaserioBlockout.YARD)


func _is_clear(spot: Vector3, front: float) -> bool:
	var out: Vector2 = Vector2(0.0, 1.0).rotated(-deg_to_rad(spot.z))
	for step: float in [0.7, 1.4, 2.0]:
		if LAYOUT.is_built_on(Vector2(spot.x, spot.y) + out * (front + step), 0.4):
			printerr("Caserío: puerta tapada en %s" % spot)
			return false
	return true
