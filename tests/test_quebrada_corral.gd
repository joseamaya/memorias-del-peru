extends RefCounted
## El corral de altura: se entra por la puerta y por ningún otro sitio, la
## navegación lo rodea entero y se descubre donde está.

const LAYOUT: NeighborhoodLayout = QuebradaArt.LAYOUT
const POI: PoiDefinition = preload("res://campaigns/01_pachacutec/data/pois/poi_32.tres")
## Centro del sector en la región.
const ORIGIN: Vector2 = Vector2(-700.0, 350.0)
## Hombros del jugador, con holgura a cada lado.
const PASSAGE: float = 1.2
const DIRECTIONS: int = 72


func test_the_only_way_in_is_the_gate() -> bool:
	var line: PackedVector2Array = LAYOUT.walls[0]
	var ends: Vector2 = (line[0] + line[line.size() - 1]) * 0.5
	var ok: bool = ends.distance_to(QuebradaCorral.GATE) < 0.3
	ok = (
		ok and line[0].distance_to(line[line.size() - 1]) - NeighborhoodLayout.WALL_SIZE.x > PASSAGE
	)
	for step: int in DIRECTIONS:
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / float(DIRECTIONS))
		var out: Vector2 = QuebradaCorral.CENTER + way * 12.0
		var blocked: bool = false
		for index: int in range(line.size() - 1):
			blocked = (
				blocked
				or (
					Geometry2D.segment_intersects_segment(
						QuebradaCorral.CENTER, out, line[index], line[index + 1]
					)
					!= null
				)
			)
		var to_gate: Vector2 = QuebradaCorral.CENTER.direction_to(QuebradaCorral.GATE)
		if not blocked and absf(way.angle_to(to_gate)) > 0.25:
			printerr("Corral: hueco en el muro hacia %s" % way)
			ok = false
	return ok


func test_the_trail_reaches_the_gate() -> bool:
	var reached: bool = false
	for trail: PackedVector2Array in LAYOUT.trails:
		reached = reached or trail[trail.size() - 1].distance_to(QuebradaCorral.GATE) < 0.5
	return reached


func test_navigation_goes_round_both_pens() -> bool:
	var ok: bool = LAYOUT.walls.size() == 2
	for line: PackedVector2Array in LAYOUT.walls:
		for corner: Vector2 in line:
			var covered: bool = false
			for place: Vector3 in QuebradaBlockout.OBSTACLES:
				covered = covered or corner.distance_to(Vector2(place.x, place.y)) <= place.z
			if not covered:
				printerr("Corral: el muro de %s queda fuera de los obstáculos" % corner)
				ok = false
	return ok


func test_it_is_discovered_where_it_stands() -> bool:
	var at: Vector2 = Vector2(POI.position.x, POI.position.z) - ORIGIN
	var in_reach: bool = QuebradaCorral.GATE.distance_to(at) < POI.radius
	return at.is_equal_approx(QuebradaCorral.CENTER) and in_reach
