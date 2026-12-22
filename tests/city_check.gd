extends SceneTree
## Comprueba la ciudad habitable de la slice: el jugador aparece en el arrabal
## de Chocos-chacona, el barrio tiene sus casas y la plaza del Cusco queda
## cerca y sin obstáculos entre ambos.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 240
const MIN_ARRABAL_HOUSES: int = 10
const MAX_SPAWN_DISTANCE: float = 20.0
const MAX_PLAZA_DISTANCE: float = 200.0
const MAX_GROUND_GAP: float = 2.5
const MAIN_ROAD: String = "res://campaigns/01_pachacutec/data/routes/r1_camino_principal.tres"
## La abertura de la pirca tiene que caer sobre el camino principal.
const MAX_GATE_OFFSET: float = 1.0
## Metros desde los que se sale andando hacia la pirca.
const GATE_WALK: float = 6.0
## Metros al oeste de la pirca que demuestran el cruce. Se mide en perpendicular
## al muro: resbalar a lo largo de él no cuenta.
const GATE_CLEAR: float = 4.0
const GATE_WALK_FRAMES: int = 600


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		printerr("CITY_FAIL no scene")
		quit(1)
		return
	var world: RegionWorld = packed.instantiate() as RegionWorld
	root.add_child(world)
	var streamer: SectorStreamer = world.get_streamer()
	var loaded: bool = false
	for _i: int in SETTLE_FRAMES:
		await process_frame
		loaded = streamer.get_loaded_node(&"s1_cusco") != null
		if loaded:
			break
	var blockout: CuscoBlockout = streamer.get_loaded_node(&"s1_cusco") as CuscoBlockout
	var player: PlayerFPS = world.get_player()
	var ok: bool = loaded and blockout != null and player != null
	if not ok:
		printerr("CITY_FAIL sin sector S1 o sin jugador")
		world.queue_free()
		await process_frame
		quit(1)
		return
	for _i: int in 90:
		await physics_frame
	var local: Vector2 = blockout.get_arrabal_center()
	var arrabal: Vector3 = blockout.global_position + Vector3(local.x, 0.0, local.y)
	var spawn: Vector3 = player.global_position
	var spawn_distance: float = Vector2(spawn.x - arrabal.x, spawn.z - arrabal.z).length()
	var plaza: Vector3 = blockout.global_position
	var plaza_distance: float = Vector2(arrabal.x - plaza.x, arrabal.z - plaza.z).length()
	var ground: float = world.get_region().height_at(spawn.x, spawn.z)
	ok = ok and blockout.get_arrabal_house_count() >= MIN_ARRABAL_HOUSES
	ok = ok and arrabal.x < plaza.x - 60.0
	ok = ok and spawn_distance <= MAX_SPAWN_DISTANCE
	ok = ok and plaza_distance <= MAX_PLAZA_DISTANCE
	ok = ok and player.is_on_floor()
	ok = ok and absf(spawn.y - ground) <= MAX_GROUND_GAP
	# El camino principal sale del arrabal por la abertura oeste de la pirca: se
	# cruza andando, sin saltar. Como caja recta, el muro lo cortaba.
	var gate_local: Vector2 = blockout.get_arrabal_gate()
	var gate: Vector3 = blockout.global_position + Vector3(gate_local.x, 0.0, gate_local.y)
	var road: Array[Vector3] = _road_across(gate.x)
	var gate_offset: float = INF
	var crossed: float = 0.0
	if road.size() == 2:
		gate_offset = absf(road[0].z - gate.z)
		crossed = await _walk_through(world, player, road[0], road[1])
	ok = ok and gate_offset <= MAX_GATE_OFFSET
	ok = ok and crossed >= GATE_CLEAR
	print(
		"CITY arrabal_houses=",
		blockout.get_arrabal_house_count(),
		" spawn_distance=",
		snappedf(spawn_distance, 0.1),
		" plaza_distance=",
		snappedf(plaza_distance, 0.1),
		" houses=",
		blockout.get_house_count(),
		" grounded=",
		player.is_on_floor(),
		" ground_gap=",
		snappedf(spawn.y - ground, 0.01),
		" gate_offset=",
		snappedf(gate_offset, 0.1),
		" gate_crossed=",
		snappedf(crossed, 0.1)
	)
	world.queue_free()
	await process_frame
	if ok:
		print("CITY_OK")
	else:
		printerr("CITY_FAIL")
	quit(0 if ok else 1)


## Punto donde el camino principal cruza la coordenada X de la pirca y rumbo
## del tramo hacia el oeste. Vacío si el camino no la cruza.
func _road_across(wall_x: float) -> Array[Vector3]:
	var route: CampaignRoute = load(MAIN_ROAD) as CampaignRoute
	if route == null:
		return []
	for index: int in range(route.points.size() - 1):
		var from: Vector3 = route.points[index]
		var to: Vector3 = route.points[index + 1]
		if (from.x - wall_x) * (to.x - wall_x) > 0.0:
			continue
		var weight: float = (wall_x - from.x) / (to.x - from.x)
		var heading: Vector3 = (
			(from - to).normalized() if from.x < to.x else (to - from).normalized()
		)
		return [from.lerp(to, weight), heading]
	return []


## Cruza la pirca por el camino, de dentro a fuera, solo con «avanzar».
## Devuelve los metros que queda al oeste del muro, o 0 si no pasó.
func _walk_through(
	world: RegionWorld, player: PlayerFPS, crossing: Vector3, heading: Vector3
) -> float:
	var start: Vector3 = crossing - heading * GATE_WALK
	start.y = world.get_region().height_at(start.x, start.z) + 0.3
	world.place_player(start, atan2(-heading.x, -heading.z))
	for _i: int in 30:
		await physics_frame
	Input.action_press(&"move_forward")
	var beyond: float = 0.0
	for _i: int in GATE_WALK_FRAMES:
		await physics_frame
		beyond = crossing.x - player.global_position.x
		if beyond >= GATE_CLEAR:
			break
	Input.action_release(&"move_forward")
	return maxf(beyond, 0.0)
