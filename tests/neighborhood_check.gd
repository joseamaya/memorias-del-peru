extends SceneTree
## Los barrios en el mundo: a cada casa, cocina y ancla se llega andando desde la
## plaza sin atravesar un muro, y los muros y las cocinas tienen colisión.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const ORIGIN: Vector3 = Vector3(1200.0, 0.0, 400.0)
const ARRIVE: float = 1.5
const SAMPLE: float = 0.4
## Lo que una ruta puede rozar el borde de un huerto: media celda del navmesh.
## Se recortan sin margen porque entre huerto y casa no sobra sitio.
const GARDEN_EDGE: float = 0.25
const WAIT_FRAMES: int = 600

var _region: CampaignRegion = null
var _routes: CampaignRoutes = null
var _failures: int = 0
var _paths: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("neighborhood_check")
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	world.first_person = false
	root.add_child(world)
	world.autowalk = false
	world.set_target_position(ORIGIN)
	_region = world.get_region()
	_routes = world.get_node("Routes") as CampaignRoutes
	var blockout: CuscoBlockout = null
	for _i: int in WAIT_FRAMES:
		await process_frame
		blockout = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
		if blockout != null and _routes.get_link_count() > 0:
			break
	if blockout == null:
		_fail("la ciudad no carga")
	else:
		for _i: int in 5:
			await physics_frame
		for layout: NeighborhoodLayout in NeighborhoodLayout.all():
			_check_paths(layout)
			_check_solids(layout, world.get_world_3d().direct_space_state)
			_check_saved_position(layout)
	world.queue_free()
	await process_frame
	if _failures == 0 and _paths > 0:
		print("NEIGHBORHOOD_OK rutas=", _paths)
	else:
		printerr("NEIGHBORHOOD_FAIL fallos=", _failures)
	quit(0 if _failures == 0 and _paths > 0 else 1)


func _check_paths(layout: NeighborhoodLayout) -> void:
	var targets: Dictionary[String, Vector2] = {}
	for house: Vector2 in layout.houses:
		targets["casa %s" % house] = house + Vector2(0.0, 3.6)
	for hut: Vector3 in layout.huts:
		var front: Vector2 = Vector2(0.0, 3.0).rotated(-deg_to_rad(hut.z))
		targets["cocina %s" % hut] = Vector2(hut.x, hut.y) + front
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	for anchor: StringName in population.anchors:
		targets["ancla %s" % anchor] = population.anchors[anchor]
	for title: String in targets:
		var goal: Vector3 = _at(targets[title])
		var path: PackedVector3Array = _routes.get_navmesh_path(_at(Vector2(0.0, 10.0)), goal)
		if title == "ancla plaza":
			continue
		if path.size() < 2:
			_fail("sin ruta a %s" % title)
			continue
		var end: Vector3 = path[path.size() - 1]
		if Vector2(end.x - goal.x, end.z - goal.z).length() > ARRIVE:
			_fail("la ruta a %s se queda corta" % title)
		_check_clear(layout, path, title)
		_check_pits(path, title)
		_paths += 1


func _check_clear(layout: NeighborhoodLayout, path: PackedVector3Array, title: String) -> void:
	for index: int in range(1, path.size()):
		var steps: int = maxi(ceili(path[index - 1].distance_to(path[index]) / SAMPLE), 1)
		for step: int in steps + 1:
			var point: Vector3 = path[index - 1].lerp(path[index], float(step) / float(steps))
			var spot: Vector2 = Vector2(point.x - ORIGIN.x, point.z - ORIGIN.z)
			for garden: Rect2 in layout.gardens:
				if garden.grow(-GARDEN_EDGE).has_point(spot):
					_fail("la ruta a %s pisa un huerto" % title)
					return
			if layout.is_built_on(spot, 0.2, false):
				_fail("la ruta a %s atraviesa un muro" % title)
				return


## Los vecinos rodean los fosos de las cuatro entradas.
func _check_pits(path: PackedVector3Array, title: String) -> void:
	for index: int in range(1, path.size()):
		var steps: int = maxi(ceili(path[index - 1].distance_to(path[index]) / SAMPLE), 1)
		for step: int in steps + 1:
			var point: Vector3 = path[index - 1].lerp(path[index], float(step) / float(steps))
			if DefenseWorks.is_pit(Vector2(point.x - ORIGIN.x, point.z - ORIGIN.z), -0.3):
				_fail("la ruta a %s pisa un foso" % title)
				return


## Un rayo a la altura del pecho choca con cada muro y cada cocina.
func _check_solids(layout: NeighborhoodLayout, space: PhysicsDirectSpaceState3D) -> void:
	var probes: Array[PackedVector2Array] = []
	for segment: PackedVector2Array in layout.wall_segments():
		var side: Vector2 = segment[0].direction_to(segment[1]).orthogonal() * 1.2
		var middle: Vector2 = (segment[0] + segment[1]) * 0.5
		probes.append(PackedVector2Array([middle - side, middle + side]))
	for hut: Vector3 in layout.huts:
		var out: Vector2 = Vector2(0.0, 2.4).rotated(-deg_to_rad(hut.z))
		probes.append(PackedVector2Array([Vector2(hut.x, hut.y) + out, Vector2(hut.x, hut.y)]))
	for probe: PackedVector2Array in probes:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			_at(probe[0]) + Vector3.UP * 0.8, _at(probe[1]) + Vector3.UP * 0.8
		)
		if space.intersect_ray(query).is_empty():
			_fail("sin colisión en %s" % probe[1])


func _check_saved_position(layout: NeighborhoodLayout) -> void:
	var wall: PackedVector2Array = layout.wall_segments()[0]
	var inside: Vector3 = _at((wall[0] + wall[1]) * 0.5)
	var out: Vector3 = NeighborhoodLayout.step_out(inside, _region)
	var local: Vector2 = Vector2(out.x - ORIGIN.x, out.z - ORIGIN.z)
	if layout.is_built_on(local, 0.4, false) or out.y < _region.height_at(out.x, out.z):
		_fail("una partida guardada en un muro sigue dentro")
	var free: Vector3 = _at(Vector2(0.0, 10.0))
	if NeighborhoodLayout.step_out(free, _region) != free:
		_fail("se mueve a quien no está en un muro")


func _at(local: Vector2) -> Vector3:
	var x: float = ORIGIN.x + local.x
	var z: float = ORIGIN.z + local.y
	return Vector3(x, _region.height_at(x, z), z)


func _fail(reason: String) -> void:
	_failures += 1
	printerr("NEIGHBORHOOD_FAIL ", reason)
