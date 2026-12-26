extends RefCounted
## La quebrada vestida: ningún árbol corta un sendero ni el arroyo, la navegación
## rodea los andenes enteros y las rocas chocan más o menos donde se ven.

const LAYOUT: NeighborhoodLayout = QuebradaArt.LAYOUT
## Medio cuerpo del jugador con holgura.
const BODY: float = 0.5
## Lo que puede sobresalir una roca de su colisión, en parte de su tamaño.
const HULL_SLACK: float = 0.05


func test_trees_leave_trails_and_stream_clear() -> bool:
	var ok: bool = not LAYOUT.trees.is_empty()
	var stream: PackedVector2Array = PackedVector2Array(QuebradaWater.UPPER)
	for tree: Vector2 in LAYOUT.trees:
		ok = ok and _gap(tree, stream) > QuebradaWater.STREAM_WIDTH * 0.5
		for trail: PackedVector2Array in LAYOUT.trails:
			if _gap(tree, trail) < NeighborhoodLayout.TRUNK + BODY:
				printerr("Quebrada: el árbol de %s corta un sendero" % tree)
				ok = false
	return ok


func test_obstacles_cover_the_terraces() -> bool:
	var ok: bool = true
	for span: Vector2 in ContourTerraces.SPANS:
		for x: int in range(ceili(span.x), floori(span.y) + 1):
			var covered: bool = false
			for place: Vector3 in QuebradaBlockout.OBSTACLES:
				var near: bool = absf(place.y - ContourTerraces.FOOT.y) < 12.0
				covered = covered or near and absf(place.x - float(x)) <= place.z
			ok = ok and covered
	return ok


func test_water_goes_down_without_gaps() -> bool:
	var fall: Array[Vector2] = QuebradaWater.FALL
	var edge: Vector2 = QuebradaWater.UPPER.back()
	var ok: bool = edge.is_equal_approx(Vector2(QuebradaWater.FALL_X, fall[0].x))
	for index: int in range(1, fall.size()):
		ok = ok and fall[index].y < fall[index - 1].y and fall[index].x < fall[index - 1].x
	var last: Vector2 = fall.back()
	var foot: Vector2 = Vector2(QuebradaWater.FALL_X, last.x)
	ok = ok and foot.distance_to(QuebradaWater.POOL) < QuebradaWater.POOL_RADIUS + 0.5
	return ok and last.y < 0.0


func test_rock_hulls_follow_their_models() -> bool:
	var ok: bool = true
	for rock: RockPile.Rock in RockPile.Rock.values():
		var hull: PackedVector3Array = RockPile._hull(rock)
		var points: PackedVector3Array = RockPile.source(rock).get_faces()
		var size: float = RockPile.source(rock).get_aabb().size.length()
		ok = ok and hull.size() >= 8 and hull.size() <= RockPile.HULL_POINTS
		for step: int in 24:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(step) / 24.0)
			for tilt: float in [-0.6, 0.0, 0.6]:
				var toward: Vector3 = (way + Vector3.UP * tilt).normalized()
				ok = ok and _reach(points, toward) - _reach(hull, toward) < size * HULL_SLACK
	return ok


func _reach(points: PackedVector3Array, toward: Vector3) -> float:
	var far: float = -INF
	for point: Vector3 in points:
		far = maxf(far, toward.dot(point))
	return far


func _gap(at: Vector2, line: PackedVector2Array) -> float:
	var best: float = INF
	for index: int in range(line.size() - 1):
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(
			at, line[index], line[index + 1]
		)
		best = minf(best, at.distance_to(close))
	return best
