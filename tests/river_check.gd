extends SceneTree
## Río a su paso por el Cusco: el agua se apoya en el cauce, ningún vecino la
## cruza fuera de los vados y el jugador los pasa andando en los dos sentidos.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const WAIT_FRAMES: int = 900
const SAMPLE: float = 0.2
## Medio ancho del agua, sin las orillas mojadas.
const WATER_HALF: float = 4.4
const ARRIVAL: float = 2.5
## Lo más que el agua puede quedar por encima del fondo.
const MAX_DEPTH: float = 0.45
## Rodeo admitido frente a la línea recta. Sin cerrar el río ya eran 44 m, por las
## casas y la acequia; con los vados, 54. Con el navmesh a la altura real del
## suelo (PR 113) son 52 y 61.
const MAX_DETOUR: float = 70.0
const CROSSING_SECONDS: float = 12.0

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
var _fords: Array[Vector3] = CuscoRiver.fords()
var _ok: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("river_check")
	WorldStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
	for _i: int in WAIT_FRAMES:
		await physics_frame
		if routes.get_link_count() > 0 and world.get_population() != null:
			break
	_check("tres pasos", _fords.size() == 3)
	_check_water(world.get_region())
	_check_paths(world, routes)
	await _check_player(world)
	print("RIVER_OK" if _ok else "RIVER_FAIL")
	world.queue_free()
	await process_frame
	quit(0 if _ok else 1)


## A nivel en ladera, el agua quedaba un metro por encima de la orilla baja.
func _check_water(region: CampaignRegion) -> void:
	var arrays: Array = region.get_water_mesh().mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var deepest: float = 0.0
	var buried: int = 0
	for index: int in range(0, vertices.size(), 2):
		for share: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var point: Vector3 = vertices[index].lerp(vertices[index + 1], share)
			var depth: float = point.y - region.height_at(point.x, point.z)
			deepest = maxf(deepest, depth)
			buried += 1 if depth <= 0.0 else 0
	print("RIVER hondo_max=%.2f bajo_tierra=%d" % [deepest, buried])
	_check("el agua se apoya en el cauce", deepest <= MAX_DEPTH and buried == 0)


func _check_paths(world: RegionWorld, routes: CampaignRoutes) -> void:
	var anchors: Array[Vector2] = []
	anchors.assign((load(POPULATION) as PopulationDefinition).anchors.values())
	var crossed: int = 0
	var wet: int = 0
	var lost: int = 0
	var detour: float = 0.0
	for from: Vector2 in anchors:
		for to: Vector2 in anchors:
			if from == to:
				continue
			var path: PackedVector3Array = routes.get_navmesh_path(_at(world, from), _at(world, to))
			if path.is_empty() or _flat(path[path.size() - 1]).distance_to(to) > ARRIVAL:
				lost += 1
				continue
			wet += 1 if _is_wet(path) else 0
			if _side(from) != _side(to):
				crossed += 1
				detour = maxf(detour, _length(path) - from.distance_to(to))
	print("RIVER cruzan=%d por_el_agua=%d sin_llegar=%d rodeo=%.0f" % [crossed, wet, lost, detour])
	_check("los vecinos cruzan por los vados", crossed > 0 and wet == 0 and lost == 0)
	_check("sin grandes rodeos", detour <= MAX_DETOUR)


## Anda de orilla a orilla por el centro de cada vado, de ida y de vuelta.
func _check_player(world: RegionWorld) -> void:
	var player: PlayerFPS = world.get_player()
	for ford: Vector3 in _fords:
		var across: Vector2 = CuscoRiver.heading(ford.x).orthogonal()
		for way: float in [-1.0, 1.0]:
			var start: Vector2 = Vector2(ford.x, ford.y) - across * way * 8.0
			var goal: Vector2 = Vector2(ford.x, ford.y) + across * way * 8.0
			player.global_position = _at(world, start) + Vector3.UP * 1.2
			player.velocity = Vector3.ZERO
			player.rotation.y = atan2(-across.x * way, -across.y * way)
			for _i: int in 30:
				await physics_frame
			Input.action_press("move_forward")
			var lowest: float = INF
			var arrived: bool = false
			for _i: int in int(CROSSING_SECONDS * Engine.physics_ticks_per_second):
				await physics_frame
				var here: Vector2 = _flat(player.global_position)
				if here.distance_to(Vector2(ford.x, ford.y)) < 3.0:
					var feet: float = player.global_position.y - _at(world, here).y
					lowest = minf(lowest, feet)
				if here.distance_to(goal) < 1.5:
					arrived = true
					break
			Input.action_release("move_forward")
			print("RIVER vado x=%.0f sentido=%.0f altura=%.2f" % [ford.x, way, lowest])
			_check("se cruza el vado de x=%.0f" % ford.x, arrived)


func _is_wet(path: PackedVector3Array) -> bool:
	for index: int in range(1, path.size()):
		var steps: int = maxi(ceili(path[index - 1].distance_to(path[index]) / SAMPLE), 1)
		for step: int in steps + 1:
			var point: Vector3 = path[index - 1].lerp(path[index], float(step) / float(steps))
			if CuscoRiver.is_wet(_flat(point), WATER_HALF, _fords):
				return true
	return false


func _side(at: Vector2) -> bool:
	return at.y < CuscoRiver.axis_at(at.x).y


func _length(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, path.size()):
		total += _flat(path[index - 1]).distance_to(_flat(path[index]))
	return total


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x - _origin.x, point.z - _origin.z)


func _at(world: RegionWorld, spot: Vector2) -> Vector3:
	var x: float = _origin.x + spot.x
	var z: float = _origin.z + spot.y
	return Vector3(x, world.get_region().height_at(x, z), z)


func _check(title: String, passed: bool) -> void:
	if not passed:
		_ok = false
		printerr("RIVER_FALLO ", title)
