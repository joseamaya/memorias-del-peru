extends SceneTree
## La pirca caída de M01 (F4 4.2.6): se levanta por hiladas, se deja a medias, se
## guarda, se termina y sigue en pie. Una partida anterior la encuentra hecha.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const WALL: StringName = &"pirca_norte"
const OTHER_ERRANDS: Array[StringName] = [&"m01_agua", &"m01_lana", &"m01_maiz"]

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("wall_repair_check")
	_clear()
	WorldClockService.instance().set_time(1, 480)
	var world: RegionWorld = await _spawn()
	if world != null:
		_check_place(world)
		await _check_half_done(world)
	var again: RegionWorld = await _reload(world)
	if again != null:
		await _check_finish(again)
	var last: RegionWorld = await _reload(again)
	if last != null:
		_steps.check("sigue en pie al cargar", _walls(last).get_shown_courses(WALL) == 3)
		_steps.check("ya no se trabaja", not _walls(last).get_point(WALL).is_available())
		await _close(last)
	await _check_older_save()
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("WALL_REPAIR")
	quit(0 if ok else 1)


## El tramo de los datos es el que falta en el muro del arrabal.
func _check_place(world: RegionWorld) -> void:
	var data: WallRepair = _walls(world).get_point(WALL).wall
	_steps.check(
		"mismo hueco", Vector2(data.from.x, data.to.x) == CuscoBlockout.ARRABAL_PIRCA_BREACH
	)
	_steps.check(
		"misma línea",
		data.from.y == CuscoBlockout.ARRABAL_PIRCA_NORTH_Z and data.to.y == data.from.y
	)
	_steps.check("mismo muro", data.size == CuscoBlockout.ARRABAL_PIRCA_SIZE)
	for key: StringName in data.course_keys + ([data.done_key] as Array[StringName]):
		_steps.check("traducido %s" % key, tr(String(key)) != String(key))


func _check_half_done(world: RegionWorld) -> void:
	await _settle()
	_steps.check("al principio se cruza", not _is_blocked(world, 0.9))
	_use(world)
	_steps.check("el jugador la enfoca", await _is_focused(world))
	_use(world)
	await _settle()
	_steps.check("dos hiladas a la vista", _walls(world).get_shown_courses(WALL) == 2)
	_steps.check("sin coronar, la misión sigue", not _state().has_flag(&"m01_pirca"))
	_steps.check("la parte baja ya cierra", _is_blocked(world, 0.4))
	_steps.check("falta la de arriba", not _is_blocked(world, 1.05))


func _check_finish(world: RegionWorld) -> void:
	_steps.check("se retoma con dos hiladas", _walls(world).get_shown_courses(WALL) == 2)
	for flag: StringName in OTHER_ERRANDS:
		_state().set_flag(flag, 1)
	await process_frame
	var mission: MissionController = world.get_session().get_mission()
	_steps.check("sin la pirca no se cierra M01", mission.get_mission_id() == &"m01")
	_use(world)
	await _settle()
	_steps.check("coronada", _walls(world).get_shown_courses(WALL) == 3)
	_steps.check("cierra el paso", _is_blocked(world, 1.05))
	_steps.check("M01 termina", mission.get_mission_id() == &"m02")
	_steps.check("diario cerrado", world.get_journal().is_done(&"m01_arrabal"))


## Quien ya había pasado de M01 no la encuentra caída.
func _check_older_save() -> void:
	_clear()
	_state().set_flag(&"m03_etapa", 1)
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	var hint: String = world.get_player_hud().hint_label.text
	_steps.check("partida anterior: sin aviso", hint != tr("PCH_PIRCA_NORTE_HECHA"))
	_steps.check("partida anterior: en pie", _walls(world).get_shown_courses(WALL) == 3)
	var mission: MissionController = world.get_session().get_mission()
	_steps.check("partida anterior: no retrocede", mission.get_mission_id() == &"m03")
	await _close(world)


func _use(world: RegionWorld) -> void:
	_walls(world).get_point(WALL).interact(world.get_player())


## Desde dentro del arrabal, mirando al hueco, el rayo del jugador lo encuentra.
func _is_focused(world: RegionWorld) -> bool:
	var point: WallRepairPoint = _walls(world).get_point(WALL)
	var player: PlayerFPS = world.get_player()
	player.global_position = point.global_position + Vector3(0.0, 0.3, 2.4)
	player.rotation.y = 0.0
	await _settle()
	var eye: Vector3 = player.global_position + Vector3.UP * 1.5
	var hit: Dictionary = _ray(world, eye, point.global_position + Vector3.UP * 0.5, 4)
	if hit.is_empty():
		return false
	var body: Node = hit["collider"]
	return point.is_ancestor_of(body)


## Un rayo a [param height] cruza el hueco de sur a norte.
func _is_blocked(world: RegionWorld, height: float) -> bool:
	var center: Vector3 = _walls(world).get_point(WALL).global_position + Vector3.UP * height
	var hit: Dictionary = _ray(
		world, center + Vector3(0.0, 0.0, 0.6), center - Vector3(0.0, 0.0, 0.6), 1
	)
	return not hit.is_empty()


func _ray(world: RegionWorld, from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, mask)
	query.exclude = [world.get_player().get_rid()]
	return world.get_world_3d().direct_space_state.intersect_ray(query)


func _settle() -> void:
	for _i: int in 5:
		await physics_frame


func _walls(world: RegionWorld) -> WallRepairs:
	return world.get_session().get_wall_repairs()


func _state() -> WorldStateService:
	return WorldStateService.instance()


func _reload(world: RegionWorld) -> RegionWorld:
	if world == null:
		return null
	_steps.check("se guarda", world.get_session().save_auto())
	await _close(world)
	_clear()
	SaveManagerService.instance().request_load(CAMPAIGN, AUTO)
	return await _spawn()


func _clear() -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			return world
	_steps.check("mundo listo", false)
	return null


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
