extends SceneTree
## Encargos diarios (F4 4.2.10): se abren con M01 hecha, uno de cada por día, una
## carga en las manos, vuelven al dormir, se conservan al cargar y no tocan las
## misiones.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const CITY: StringName = &"s1_cusco"
const MORNING: int = 540
## Los de siempre; el de los heridos se prueba en `despues_check`.
const TOTAL: int = 6
const ERRANDS_OF_M01: Array[StringName] = [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("daily_errands_check")
	_clear()
	WorldClockService.instance().set_time(1, MORNING)
	var world: RegionWorld = await _spawn()
	if world != null:
		await _check_opening(world)
		await _check_places(world)
		_check_hands(world)
		_check_first_day(world)
		await _check_meal(world, true)
		await _check_next_day(world)
		world = await _check_reload(world)
	if world != null:
		await _close(world)
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("ERRANDS")
	quit(0 if ok else 1)


func _check_opening(world: RegionWorld) -> void:
	_steps.check("son seis", _always(world).size() == TOTAL)
	_steps.check("cerrados en M01", _errands(world).get_point(&"encargo_agua", false) == null)
	for flag: StringName in ERRANDS_OF_M01:
		_state().set_flag(flag, 1)
	await _settle()
	_steps.check("M02 empezada", world.get_session().get_mission().get_mission_id() == &"m02")
	_steps.check("nota en el diario", world.get_journal().has(DailyErrands.MEMORY))
	for errand: DailyErrand in _errands(world).get_errands():
		_steps.check("%s: datos" % errand.id, errand.is_valid())
		for key: StringName in [
			errand.take_key, errand.give_key, errand.carry_key, errand.thanks_key
		]:
			_steps.check("traducido %s" % key, tr(String(key)) != String(key))


## Los doce puntos se alcanzan: nada los tapa y el jugador los enfoca antes que
## el punto de misión con el que comparten sitio.
func _check_places(world: RegionWorld) -> void:
	for errand: DailyErrand in _always(world):
		_state().set_flag(errand.carry_flag(), 1)
		for delivery: bool in [false, true]:
			var point: ErrandPoint = _errands(world).get_point(errand.id, delivery)
			world.get_player().global_position = point.global_position + Vector3(0.0, 0.5, 6.0)
			for _i: int in 3:
				await physics_frame
			var side: String = "destino" if delivery else "origen"
			_steps.check("%s: %s a mano" % [errand.id, side], _reachable_sides(world, point) >= 3)
		_state().set_flag(errand.carry_flag(), 0)


## Lados (de cuatro) desde los que un rayo a la altura de los ojos da en el punto.
func _reachable_sides(world: RegionWorld, point: ErrandPoint) -> int:
	var count: int = 0
	var region: CampaignRegion = world.get_region()
	for turn: int in 4:
		var from: Vector3 = (
			point.global_position + Vector3(0, 0, 2.0).rotated(Vector3.UP, turn * PI / 2)
		)
		from.y = region.height_at(from.x, from.z) + 1.6
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, point.global_position + Vector3.UP * 0.4, 5
		)
		query.exclude = [world.get_player().get_rid()]
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var body: Node = hit["collider"]
		count += 1 if point.is_ancestor_of(body) else 0
	return count


func _check_hands(world: RegionWorld) -> void:
	var water: ErrandPoint = _errands(world).get_point(&"encargo_agua", false)
	var wood: ErrandPoint = _errands(world).get_point(&"encargo_lena", false)
	var jar: ErrandPoint = _errands(world).get_point(&"encargo_agua", true)
	_steps.check("sin carga no se entrega", not jar.is_available())
	water.interact(null)
	_steps.check("una sola carga", not wood.is_available())
	_steps.check("se puede devolver", water.is_available())
	_steps.check("ya no está en su sitio", not water.highlight_target.visible)
	water.interact(null)
	_steps.check("manos libres", wood.is_available() and not jar.is_available())
	_steps.check("devolver no cuenta", _state().get_change(&"encargo_agua") == 0)


func _check_first_day(world: RegionWorld) -> void:
	for errand: DailyErrand in _always(world):
		_do(world, errand.id)
		_steps.check("%s: hecho" % errand.id, _errands(world).is_done_today(errand))
		_steps.check(
			"%s: no se repite hoy" % errand.id,
			not _errands(world).get_point(errand.id, false).is_available()
		)
	_steps.check("todos una vez", _total(world) == TOTAL)
	var mission: MissionController = world.get_session().get_mission()
	_steps.check("la historia sigue igual", mission.get_mission_id() == &"m02")


func _check_next_day(world: RegionWorld) -> void:
	_steps.check("se duerme", world.get_session().rest_until_morning())
	await _settle()
	_steps.check("día 2", WorldClockService.instance().get_day() == 2)
	for errand: DailyErrand in _always(world):
		var source: ErrandPoint = _errands(world).get_point(errand.id, false)
		_steps.check("%s: vuelve" % errand.id, source.is_available())
		_steps.check("%s: se ve" % errand.id, source.highlight_target.visible)
	await _check_meal(world, false)
	_do(world, &"encargo_agua")
	_steps.check("cuenta dos", _state().get_change(&"encargo_agua") == 2)


## Se carga con la leña encima; dormir así no la quita ni la da por hecha.
func _check_reload(world: RegionWorld) -> RegionWorld:
	_errands(world).get_point(&"encargo_lena", false).interact(null)
	_steps.check("se guarda", world.get_session().save_auto())
	await _close(world)
	_clear()
	SaveManagerService.instance().request_load(CAMPAIGN, AUTO)
	var again: RegionWorld = await _spawn()
	if again == null:
		return null
	var home: ErrandPoint = _errands(again).get_point(&"encargo_lena", true)
	_steps.check("al cargar la lleva", home != null and home.is_available())
	_steps.check(
		"al cargar, el agua hecha",
		not _errands(again).get_point(&"encargo_agua", false).is_available()
	)
	_steps.check("al cargar, la cuenta", _state().get_change(&"encargo_agua") == 2)
	again.get_session().rest_until_morning()
	await _settle()
	_steps.check("dormir no la quita", home.is_available())
	home.interact(null)
	_steps.check("se entrega al día siguiente", _state().get_change(&"encargo_lena") == 2)
	WorldPhases.advance_to(WorldPhases.GUERRA)
	await _settle()
	_do(again, &"encargo_piedra")
	_steps.check("también en la guerra", _state().get_change(&"encargo_piedra") == 2)
	return again


func _check_meal(world: RegionWorld, expected: bool) -> void:
	var city: CuscoBlockout = world.get_streamer().get_loaded_node(CITY) as CuscoBlockout
	world.get_player().global_position = city.get_interior_doors()[0].global_position
	await _settle()
	world.get_interiors().enter(city.get_interior_doors()[0])
	var served: bool = world.get_interiors().get_room().has_node(^"Meal")
	_steps.check("comida en casa: %s" % expected, served == expected)
	world.get_interiors().exit()
	await _settle()


func _do(world: RegionWorld, id: StringName) -> void:
	_errands(world).get_point(id, false).interact(null)
	_errands(world).get_point(id, true).interact(null)


func _total(world: RegionWorld) -> int:
	var sum: int = 0
	for errand: DailyErrand in _always(world):
		sum += _state().get_change(errand.id)
	return sum


## Los encargos que no dependen de cómo esté el mundo.
func _always(world: RegionWorld) -> Array[DailyErrand]:
	return _errands(world).get_errands().filter(
		func(errand: DailyErrand) -> bool: return errand.needs == &""
	)


func _errands(world: RegionWorld) -> DailyErrands:
	return world.get_session().get_errands()


func _state() -> WorldStateService:
	return WorldStateService.instance()


func _settle() -> void:
	for _i: int in 10:
		await process_frame


func _clear() -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			await _settle()
			return world
	_steps.check("mundo listo", false)
	return null


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
