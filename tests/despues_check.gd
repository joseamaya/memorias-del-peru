extends SceneTree
## Lo demás de después de Carmenca (F4 4.3.9c): el agua para los heridos, el polvo de
## la bajada y la noche sin fuegos.
##
##   -- encargo | carga | bajada | noche | tarde     juega solo uno de los casos

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const WON_ON: int = 3
const MORNING: float = 7.0 * 60.0
const AFTERNOON: float = 16.0 * 60.0
const NIGHT: float = 19.0 * 60.0
const ERRAND: StringName = &"encargo_heridos"
const WATCHERS: Array[StringName] = [&"npc_vecino_07", &"npc_vecino_08", &"npc_vecino_14"]
## En el arrabal, y en la plaza de la ciudad.
const HERE: Vector2 = Vector2(-125.0, -100.0)
const AWAY: Vector2 = Vector2(0.0, 0.0)
const REACH: float = 2.0
const EYES: float = 1.6

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("despues_check" + "_".join(OS.get_cmdline_user_args()))
	var cases: Dictionary[String, Callable] = {
		"encargo": _check_errand,
		"carga": _check_carried,
		"bajada": _check_dust,
		"noche": _check_night,
		"tarde": _check_missed,
	}
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for case: String in cases:
		if wanted.is_empty() or wanted.has(case):
			await cases[case].call()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("DESPUES")
	quit(0 if ok else 1)


## Está mientras haya heridos, una vez al día, y se conserva al cargar.
func _check_errand() -> void:
	await _open_battle_day()
	_steps.check("antes de ganar no está", _point(false) == null)
	await _win()
	_steps.check("con los heridos, está", _point(false) != null)
	for delivery: bool in [false, true]:
		_state().set_flag(&"encargo_heridos_carga", 1)
		await _seconds(0.1)
		_steps.check("a mano, entrega %s" % delivery, _reachable_sides(_point(delivery)) >= 3)
	_state().set_flag(&"encargo_heridos_carga", 0)
	var water: Vector3 = _errands().get_point(&"encargo_agua", false).global_position
	_steps.check(
		"aparte del de la molendera", water.distance_to(_point(false).global_position) > REACH
	)
	_point(false).interact(null)
	_steps.check("una sola carga", not _errands().get_point(&"encargo_agua", false).is_available())
	_point(true).interact(null)
	_steps.check("llevado", _state().get_change(ERRAND) == 1)
	_steps.check("hoy no se repite", not _point(false).is_available())
	_steps.check("no cura antes", Aftermath.wounded(_state()) > 0)
	_steps.check("guardado", _world.get_session().save_auto())
	await _reload()
	_steps.check("al cargar, hecho", _point(false) != null and not _point(false).is_available())
	await _at(1, MORNING)
	_steps.check("al día siguiente vuelve", _point(false).is_available())
	await _at(Aftermath.WOUNDED_DAYS, MORNING)
	_steps.check("se va con los heridos", _point(false) == null and _point(true) == null)
	_steps.check("los demás siguen", _errands().get_point(&"encargo_agua", false) != null)
	await _close()


## Si los heridos se levantan con el cántaro en camino, las manos quedan libres.
func _check_carried() -> void:
	await _open_battle_day()
	await _win()
	_point(false).interact(null)
	_steps.check("lo lleva", _state().has_flag(&"encargo_heridos_carga"))
	await _at(Aftermath.WOUNDED_DAYS, MORNING)
	_steps.check("ya no lo lleva", not _state().has_flag(&"encargo_heridos_carga"))
	_steps.check("no cuenta", _state().get_change(ERRAND) == 0)
	_steps.check("puede coger otro", _errands().get_point(&"encargo_agua", false).is_available())
	await _close()


func _check_dust() -> void:
	await _open_battle_day()
	_steps.check("hay polvo", _signs().is_dust_up())
	_stand(AWAY)
	await _pass_minutes()
	_steps.check("lejos no se avisa", not _state().has_flag(CarmencaSigns.DUST_FLAG))
	_stand(HERE)
	await _pass_minutes()
	_steps.check("en el arrabal, sí", _state().has_flag(CarmencaSigns.DUST_FLAG))
	_steps.check("se lee", _line() == tr(String(CarmencaSigns.DUST_LINE)))
	_world.get_player_hud().clear_subtitle()
	await _pass_minutes()
	_steps.check("una sola vez", _line() != tr(String(CarmencaSigns.DUST_LINE)))
	_steps.check("guardado", _world.get_session().save_auto())
	await _reload()
	_steps.check("al cargar sigue el polvo", _signs().is_dust_up())
	_world.get_session().get_battle().force_start()
	await _seconds(0.3)
	_steps.check("al empezar la batalla se quita", not _signs().is_dust_up())
	await _close()


func _check_night() -> void:
	await _open_battle_day()
	await _win()
	_steps.check("ganada, sin polvo", not _signs().is_dust_up())
	_stand(HERE)
	await _pass_minutes()
	_steps.check("de día no se avisa", not _state().has_flag(CarmencaSigns.NIGHT_FLAG))
	_stand(AWAY)
	await _at(0, NIGHT)
	_steps.check("lejos no se avisa", not _state().has_flag(CarmencaSigns.NIGHT_FLAG))
	var camp: Vector3 = CarmencaBattle.CAMP
	for id: StringName in WATCHERS:
		_steps.check("%s sale" % id, _director().get_anchor(id) == &"entrada_oeste")
		var goal: Vector3 = _director().get_goal(id)
		_steps.check("%s, en sitio libre" % id, _is_clear(goal))
		_steps.check(
			"%s, del lado de Carmenca" % id,
			Vector2(goal.x - camp.x, goal.z - camp.z).length() < 270.0
		)
	_stand(HERE)
	await _pass_minutes()
	_steps.check("se avisa", _state().has_flag(CarmencaSigns.NIGHT_FLAG))
	_steps.check("se lee", _line() == tr(String(CarmencaSigns.NIGHT_LINE)))
	await _at(1, NIGHT)
	for id: StringName in WATCHERS:
		_steps.check("%s, solo esa noche" % id, _director().get_anchor(id) != &"entrada_oeste")
	await _close()


## Quien duerme antes de que anochezca no lo ve otro día.
func _check_missed() -> void:
	await _open_battle_day()
	await _win()
	_stand(HERE)
	_steps.check("se duerme", _world.get_session().rest_until_morning())
	await _at(1, NIGHT)
	await _pass_minutes()
	_steps.check("no se guarda", not _state().has_flag(CarmencaSigns.NIGHT_FLAG))
	await _close()


## Corren unos minutos del mundo sin otro texto delante.
func _pass_minutes() -> void:
	var clock: WorldClockService = WorldClockService.instance()
	for _i: int in 3:
		_world.get_player_hud().clear_subtitle()
		clock.set_time(clock.get_day(), float(clock.get_minute_of_day() + 1))
		await process_frame
		await process_frame
		if _signs() != null and _line() in _own_lines():
			return


func _own_lines() -> Array[String]:
	return [tr(String(CarmencaSigns.DUST_LINE)), tr(String(CarmencaSigns.NIGHT_LINE))]


func _line() -> String:
	var hud: PlayerHud = _world.get_player_hud()
	return hud.subtitle_label.text if hud.is_showing_subtitle() else ""


func _stand(at: Vector2) -> void:
	var city: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var point: Vector3 = city + Vector3(at.x, 0.0, at.y)
	point.y = _world.get_region().height_at(point.x, point.z) + 0.2
	_world.place_player(point, 0.0)


func _win() -> void:
	Aftermath.leave_marks([&"oeste", &"noreste"], true)
	_state().set_flag(CarmencaBattle.VICTORY_FLAG, 1)
	await _seconds(0.3)
	await _at(0, AFTERNOON)


## Lados (de cuatro) desde los que un rayo a la altura de los ojos da en el punto.
func _reachable_sides(point: ErrandPoint) -> int:
	var count: int = 0
	for turn: int in 4:
		var from: Vector3 = point.global_position
		from += Vector3(0.0, 0.0, REACH).rotated(Vector3.UP, turn * PI / 2.0)
		from.y = _world.get_region().height_at(from.x, from.z) + EYES
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, point.global_position + Vector3.UP * 0.4, 5
		)
		query.exclude = [_world.get_player().get_rid()]
		var hit: Dictionary = _world.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var body: Node = hit["collider"]
		count += 1 if point.is_ancestor_of(body) else 0
	return count


func _point(delivery: bool) -> ErrandPoint:
	return _errands().get_point(ERRAND, delivery)


func _errands() -> DailyErrands:
	return _world.get_session().get_errands()


func _signs() -> CarmencaSigns:
	return _world.find_child("Signs", true, false) as CarmencaSigns


func _state() -> WorldStateService:
	return WorldStateService.instance()


func _is_clear(goal: Vector3) -> bool:
	var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	query.position = goal
	query.collision_mask = 1
	return _world.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


## [param passed] días después de ganar, con cada uno ya en su sitio.
func _at(passed: int, minute: float) -> void:
	WorldClockService.instance().set_time(WON_ON + passed, minute)
	await _seconds(0.3)
	_world.get_population().settle(WorldClockService.instance())


func _director() -> NpcDirector:
	return _world.get_population().get_director()


func _session() -> CampaignSession:
	return _world.get_session()


## La mañana de la batalla, antes de que bajen.
func _open_battle_day() -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(WON_ON, MORNING)
	WorldClockService.instance().set_paused(true)
	await _spawn()
	for flag: StringName in [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]:
		state.set_flag(flag, 1)
	MissionSkip.finish_news()
	await _seconds(0.2)
	MissionSkip.decide_sister()
	await _seconds(0.2)
	state.set_flag(&"m01_queda", 1)
	await _seconds(0.2)
	MissionSkip.sleep_eve()
	await _seconds(0.3)
	await _at(0, MORNING)


func _reload() -> void:
	await _close()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	_steps.check("carga pedida", manager.request_load(CAMPAIGN, SaveManagerService.AUTO_SLOT))
	await _spawn()
	await _seconds(0.3)


func _spawn() -> void:
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			if _session() != null and _session().get_battle() != null:
				# De lejos nadie tiene cuerpo: aquí, todos a la vista.
				_director().simulate_distance = 9000.0
				_director().max_active = 100
				return
	_steps.check("mundo listo", false)


func _close() -> void:
	_world.queue_free()
	await process_frame
	await process_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
