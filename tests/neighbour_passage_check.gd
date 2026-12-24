extends SceneTree
## Ningún vecino parado tapona un paso del Cusco: en cada fase, jornada y hora,
## el jugador puede rodearlo. También a los que están dentro de su casa.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
const HOURS: Array[int] = [6, 7, 10, 13, 16, 18, 20, 22]
const DAYS: int = 3
const CELL: float = 0.2
## Medio lado de la zona que se mira alrededor de cada vecino, en celdas.
const REACH: int = 20
## Un hueco menor de medio metro cuadrado no es un sitio al que ir.
const POCKET: int = 13
const PLAYER_RADIUS: float = 0.35
const PLAYER_HEIGHT: float = 1.75
## Escalón y pendiente que el jugador sube sin que cuenten como pared.
const STEP: float = 0.45
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var _steps: CheckSteps = CheckSteps.new()
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _free: Dictionary[Vector2i, bool] = {}
var _done: Dictionary[String, bool] = {}
var _region: CampaignRegion = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("neighbour_passage_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = PLAYER_HEIGHT - STEP
	_query.shape = capsule
	_query.collision_mask = 1
	var world: RegionWorld = await _spawn()
	if world != null:
		_region = world.get_region()
		for phase: StringName in [WorldPhases.PAZ, WorldPhases.NOTICIA, WorldPhases.GUERRA]:
			WorldPhases.advance_to(phase)
			for day: int in range(1, DAYS + 1):
				for hour: int in HOURS:
					await _check_hour(world, "%s día %d, %d h" % [phase, day, hour], day, hour)
		await _check_rooms(world)
		world.queue_free()
		await process_frame
	WorldStateService.instance().clear()
	print("PASSAGE puestos=%d" % _done.size())
	_steps.check("hay vecinos que mirar", _done.size() > 30)
	var ok: bool = _steps.is_ok()
	_steps.report("PASSAGE")
	quit(0 if ok else 1)


func _check_hour(world: RegionWorld, title: String, day: int, hour: int) -> void:
	var director: NpcDirector = world.get_population().get_director()
	WorldClockService.instance().set_time(day, hour * 60)
	await process_frame
	await physics_frame
	var bodies: Array[Vector2] = []
	var names: Array[StringName] = []
	for npc: NpcDefinition in director.get_definitions():
		if director.is_indoors(npc.id):
			continue
		var goal: Vector3 = director.get_goal(npc.id)
		names.append(npc.id)
		bodies.append(Vector2(goal.x, goal.z))
		var spot: WorkSpot = director.posts.get_spot(npc.id)
		if spot != null and spot.hauls:
			names.append(npc.id)
			bodies.append(spot.haul_to)
	for index: int in bodies.size():
		var near: Array[Vector2] = []
		for body: Vector2 in bodies:
			if body.distance_to(bodies[index]) < float(REACH) * CELL + 1.0:
				near.append(body)
		var key: String = str(near)
		if _done.has(key):
			continue
		_done[key] = true
		var origin: Vector3 = director.global_position
		var shut: int = _count_shut(world, bodies[index], near, origin)
		if shut > 0:
			_steps.check(
				"%s: %s en %s deja aisladas %d celdas" % [title, names[index], bodies[index], shut],
				false
			)


## Celdas que se alcanzaban antes de ponerse los vecinos y ahora no.
func _count_shut(world: RegionWorld, at: Vector2, near: Array[Vector2], origin: Vector3) -> int:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var center: Vector2i = Vector2i(((at + Vector2(origin.x, origin.z)) / CELL).round())
	var open: Dictionary[Vector2i, bool] = {}
	for x: int in range(-REACH, REACH + 1):
		for y: int in range(-REACH, REACH + 1):
			var cell: Vector2i = center + Vector2i(x, y)
			if not _free.has(cell):
				var spot: Vector2 = Vector2(cell) * CELL
				var ground: float = _region.height_at(spot.x, spot.y)
				var middle: float = ground + STEP + (PLAYER_HEIGHT - STEP) * 0.5
				_query.transform.origin = Vector3(spot.x, middle, spot.y)
				_free[cell] = space.intersect_shape(_query, 1).is_empty()
			if _free[cell]:
				open[cell] = true
	var bodies: Array[Vector2] = []
	for body: Vector2 in near:
		bodies.append(body + Vector2(origin.x, origin.z))
	return _shut_cells(open, bodies)


func _shut_cells(open: Dictionary[Vector2i, bool], bodies: Array[Vector2]) -> int:
	var clear: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in open:
		var is_clear: bool = true
		for body: Vector2 in bodies:
			var gap: float = (Vector2(cell) * CELL).distance_to(body)
			is_clear = is_clear and gap >= NpcSolidBody.RADIUS + PLAYER_RADIUS
		if is_clear:
			clear[cell] = true
	var shut: int = 0
	for whole: Dictionary in _split(open):
		var parts: Array[int] = []
		for part: Dictionary in _split(clear, whole):
			parts.append(part.size())
		parts.sort()
		parts.pop_back()
		for size: int in parts:
			shut += size if size >= POCKET else 0
	return shut


## Zonas conectadas de [param cells], solo dentro de [param inside] si se da.
func _split(cells: Dictionary, inside: Dictionary = {}) -> Array[Dictionary]:
	var zones: Array[Dictionary] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for start: Vector2i in cells:
		if seen.has(start) or (not inside.is_empty() and not inside.has(start)):
			continue
		var zone: Dictionary = {start: true}
		var pending: Array[Vector2i] = [start]
		seen[start] = true
		while not pending.is_empty():
			var cell: Vector2i = pending.pop_back()
			for side: Vector2i in SIDES:
				var next: Vector2i = cell + side
				if cells.has(next) and not seen.has(next):
					seen[next] = true
					zone[next] = true
					pending.append(next)
		zones.append(zone)
	return zones


## En la sala, los dos sitios de la familia ocupados a la vez.
func _check_rooms(world: RegionWorld) -> void:
	var room: InteriorRoom = InteriorRoom.new()
	room.player_home = true
	world.add_child(room)
	room.global_position = Vector3(0.0, 900.0, 0.0)
	for _i: int in 3:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var open: Dictionary[Vector2i, bool] = {}
	for x: int in range(-REACH, REACH + 1):
		for y: int in range(-REACH, REACH + 1):
			var spot: Vector2 = Vector2(x, y) * CELL
			_query.transform.origin = (
				room.global_position + Vector3(spot.x, STEP + (PLAYER_HEIGHT - STEP) * 0.5, spot.y)
			)
			if space.intersect_shape(_query, 1).is_empty():
				open[Vector2i(x, y)] = true
	var shut: int = _shut_cells(open, InteriorRoom.RESIDENT_SPOTS)
	_steps.check("en casa se rodea a la familia (%d celdas)" % shut, shut == 0)
	room.queue_free()


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			for _j: int in 60:
				await process_frame
			return world
	_steps.check("mundo listo", false)
	return null
