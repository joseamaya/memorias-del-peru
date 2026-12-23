extends SceneTree
## Puestos de trueque y almacén del Cusco (F4 4.7, Z4): se llega andando a cada uno
## sin atravesar otro, se entra a la sombra del puesto y los cuartos son macizos.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const ERRANDS: String = "res://campaigns/01_pachacutec/data/encargos/s1_cusco.tres"
const PLAZA: Vector2 = Vector2(0.0, 10.0)
const WAIT_FRAMES: int = 900
const WALK_FRAMES: int = 300
const SAMPLE: float = 0.4
const ARRIVE: float = 1.5
const CLEARANCE: float = 0.4
## Distancia al centro del puesto con la que ya se está bajo la paja.
const UNDER_ROOF: float = 0.9

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
var _region: CampaignRegion = null
var _ok: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("trade_check")
	WorldStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	_region = world.get_region()
	var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
	var city: CuscoBlockout = null
	for _i: int in WAIT_FRAMES:
		await process_frame
		city = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
		if city != null and routes.get_link_count() > 0:
			break
	_check("la ciudad se carga", city != null)
	if city == null:
		quit(1)
		return
	for _i: int in 10:
		await physics_frame
	_check_points_free()
	_check_saved_position()
	_check_routes(routes)
	_check_rooms(world.get_world_3d().direct_space_state)
	for stall: Vector3 in CuscoTrade.STALLS:
		await _check_enter(world.get_player(), stall)
	world.queue_free()
	await process_frame
	if _ok:
		print("TRADE_OK puestos=", CuscoTrade.STALLS.size())
	quit(0 if _ok else 1)


## Anclas, encargos y costales no quedan dentro de un puesto ni de un cuarto.
func _check_points_free() -> void:
	var points: Dictionary[String, Vector2] = {}
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	for anchor: StringName in population.anchors:
		points["ancla %s" % anchor] = population.anchors[anchor]
	for errand: DailyErrand in (load(ERRANDS) as DailyErrandSet).errands:
		points["origen %s" % errand.id] = errand.from
		points["destino %s" % errand.id] = errand.to
	for title: String in points:
		_check("%s queda libre" % title, not _is_built_on(points[title], CLEARANCE))


## Una partida anterior pudo quedar donde ahora hay una tarima.
func _check_saved_position() -> void:
	for stall: Vector3 in CuscoTrade.STALLS:
		var side: Vector3 = Basis(Vector3.UP, deg_to_rad(stall.z)) * Vector3(0.0, 0.0, 1.3)
		var buried: Vector3 = _at(Vector2(stall.x + side.x, stall.y + side.z))
		var out: Vector3 = NeighborhoodLayout.step_out(buried, _region)
		_check("una partida guardada sale del puesto %s" % stall, not _is_built_on(_flat(out), 0.3))
		var above: Vector3 = buried + Vector3.UP * 2.0
		_check("quien está encima no se mueve", CuscoTrade.step_out(above, _region) == above)


func _check_routes(routes: CampaignRoutes) -> void:
	var targets: Array[Vector2] = []
	for stall: Vector3 in CuscoTrade.STALLS:
		targets.append(_front(stall, CuscoTrade.STALL_SIZE.y * 0.5 + 1.2))
	for z: float in CuscoTrade.STORE_ROWS:
		for x: float in CuscoTrade.STORE_ROOMS:
			targets.append(Vector2(x, z + CuscoTrade.ROOM.z * 0.5 + 1.2))
	for target: Vector2 in targets:
		var path: PackedVector3Array = routes.get_navmesh_path(_at(PLAZA), _at(target))
		var end: Vector2 = _flat(path[path.size() - 1]) if path.size() > 1 else Vector2.INF
		_check("se llega a %s" % target, end.distance_to(target) < ARRIVE)
		var clear: bool = true
		for index: int in range(1, path.size()):
			var steps: int = maxi(ceili(path[index - 1].distance_to(path[index]) / SAMPLE), 1)
			for step: int in steps + 1:
				var point: Vector3 = path[index - 1].lerp(path[index], float(step) / float(steps))
				clear = clear and not _is_built_on(_flat(point), 0.0)
		_check("la ruta a %s no atraviesa nada" % target, clear)


## Un rayo a la altura del pecho choca con la puerta de cada cuarto.
func _check_rooms(space: PhysicsDirectSpaceState3D) -> void:
	for z: float in CuscoTrade.STORE_ROWS:
		for x: float in CuscoTrade.STORE_ROOMS:
			var from: Vector3 = _at(Vector2(x, z + 4.0)) + Vector3.UP
			var to: Vector3 = Vector3(_origin.x + x, from.y, _origin.z + z)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
			_check("cuarto macizo en %s, %s" % [x, z], not space.intersect_ray(query).is_empty())


## Desde ladera arriba se entra andando hasta el poyo, que sí para.
func _check_enter(player: PlayerFPS, stall: Vector3) -> void:
	var start: Vector2 = _front(stall, 4.0)
	player.global_position = _at(start) + Vector3.UP * 0.3
	player.velocity = Vector3.ZERO
	var heading: Vector2 = start.direction_to(Vector2(stall.x, stall.y))
	player.global_rotation.y = atan2(-heading.x, -heading.y)
	for _i: int in 20:
		await physics_frame
	Input.action_press("move_forward")
	for _i: int in WALK_FRAMES:
		await physics_frame
		if _flat(player.global_position).distance_to(Vector2(stall.x, stall.y)) < 0.35:
			break
	for _i: int in 60:
		await physics_frame
	Input.action_release("move_forward")
	for _i: int in 10:
		await physics_frame
	var away: float = _flat(player.global_position).distance_to(Vector2(stall.x, stall.y))
	_check("se entra al puesto %s (a %.2f m)" % [stall, away], away < UNDER_ROOF)
	_check("de pie en la tarima", player.is_on_floor())


func _front(stall: Vector3, distance: float) -> Vector2:
	var ahead: Vector3 = Basis(Vector3.UP, deg_to_rad(stall.z)) * Vector3.FORWARD * distance
	return Vector2(stall.x + ahead.x, stall.y + ahead.z)


func _is_built_on(point: Vector2, margin: float) -> bool:
	for footprint: PackedVector3Array in CuscoTrade.footprints(Vector3.ZERO, margin):
		var outline: PackedVector2Array = PackedVector2Array()
		for corner: Vector3 in footprint:
			outline.append(Vector2(corner.x, corner.z))
		if Geometry2D.is_point_in_polygon(point, outline):
			return true
	return false


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x - _origin.x, point.z - _origin.z)


func _at(local: Vector2) -> Vector3:
	var x: float = _origin.x + local.x
	var z: float = _origin.z + local.y
	return Vector3(x, _region.height_at(x, z), z)


func _check(title: String, passed: bool) -> void:
	if not passed:
		_ok = false
		printerr("TRADE_FAIL ", title)
