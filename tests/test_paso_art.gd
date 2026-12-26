extends RefCounted
## El paso vestido: los montones de piedra marcan el camino sin cerrarlo, se entra
## al refugio andando y cada lugar está donde se descubre.

const LAYOUT: NeighborhoodLayout = PasoArt.LAYOUT
const POI_FILE: String = "res://campaigns/01_pachacutec/data/pois/poi_%s.tres"
## Centro del sector en la región.
const CENTER: Vector2 = Vector2(-1300.0, 100.0)
## Medio cuerpo del jugador con holgura.
const BODY: float = 0.5
## El montón más ancho.
const CAIRN: float = 0.8


func test_cairns_leave_the_ways_clear() -> bool:
	var ok: bool = not PasoArt.CAIRNS.is_empty()
	var ways: Array[PackedVector2Array] = LAYOUT.trails.duplicate()
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var route: CampaignRoute = load(path) as CampaignRoute
		var way: PackedVector2Array = PackedVector2Array()
		for point: Vector3 in route.points:
			way.append(Vector2(point.x, point.z) - CENTER)
		ways.append(way)
	for cairn: Vector2 in PasoArt.CAIRNS:
		for way: PackedVector2Array in ways:
			if _gap(cairn, way) < CAIRN + BODY:
				printerr("Paso: el montón de %s corta un camino" % cairn)
				ok = false
	return ok


func test_places_are_where_they_are_discovered() -> bool:
	var places: Dictionary[String, Vector2] = {
		"23": PasoBlockout.MIRADOR, "24": PasoBlockout.REFUGE, "30": PasoBlockout.ALTAR
	}
	var ok: bool = true
	for number: String in places:
		var poi: PoiDefinition = load(POI_FILE % number) as PoiDefinition
		var at: Vector2 = Vector2(poi.position.x, poi.position.z) - CENTER
		ok = ok and at.is_equal_approx(places[number])
	return ok


func test_shelter_opens_to_its_trail() -> bool:
	var size: Vector3 = PasoBlockout.REFUGE_SIZE
	var door: Vector2 = PasoBlockout.REFUGE - Vector2(0.0, size.z * 0.5)
	var reached: bool = false
	for trail: PackedVector2Array in LAYOUT.trails:
		reached = reached or _gap(door, trail) < PasoBlockout.RAMP.y + 1.0
	var inside: float = size.x - PasoBlockout.REFUGE_WALL * 2.0
	return reached and PasoBlockout.REFUGE_OPENING > BODY * 2.0 and inside > BODY * 4.0


func test_navigation_goes_round_shelter_and_altar() -> bool:
	var covered: int = 0
	for place: Vector3 in PasoBlockout.OBSTACLES:
		var at: Vector2 = Vector2(place.x, place.y)
		var half: Vector2 = Vector2(PasoBlockout.REFUGE_SIZE.x, PasoBlockout.REFUGE_SIZE.z) * 0.5
		if at.is_equal_approx(PasoBlockout.REFUGE) and place.z >= half.length():
			covered += 1
		elif at.distance_to(PasoBlockout.ALTAR) < place.z:
			covered += 1
	return covered == 2


func _gap(at: Vector2, line: PackedVector2Array) -> float:
	var best: float = INF
	for index: int in range(line.size() - 1):
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(
			at, line[index], line[index + 1]
		)
		best = minf(best, at.distance_to(close))
	return best
