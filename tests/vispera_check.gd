extends SceneTree
## La víspera de Carmenca (F4 4.3.7): luz para tres fosos, cada uno se lleva su
## rato, el lecho avisa y dormir empieza el día de la batalla. Se guarda y se
## carga a media tarde y al despertar, y no hacer nada tampoco bloquea.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const OUTSIDE_GATE: Vector3 = Vector3(1024.0, 0.0, 311.0)
const INSIDE: Vector3 = Vector3(1075.0, 0.0, 300.0)
const NOON: int = 14 * 60

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("vispera_check")
	await _check_afternoon()
	await _check_idle()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("VISPERA")
	quit(0 if ok else 1)


## Tres fosos, guardando entre el primero y el segundo, y a dormir.
func _check_afternoon() -> void:
	await _open_eve()
	var clock: WorldClockService = WorldClockService.instance()
	_steps.check("empieza la víspera", _mission() == &"m04")
	_steps.check("el mapa: cuatro fosos y la casa", _goals() == 5)
	_dig(&"defensa_1")
	_steps.check("cavar se lleva hora y media", clock.get_minute_of_day() == NOON + 90)
	_steps.check("un aviso lo cuenta", _session().get_overlay().is_active())
	_steps.check("guardado a media tarde", _session().save_auto())
	await _reload()
	_steps.check("al cargar sigue la víspera", _mission() == &"m04")
	_steps.check("con su foso", DefenseWorks.count_built() == 1)
	clock.set_time(clock.get_day(), float(NOON + 90))
	_dig(&"defensa_3")
	clock.set_time(clock.get_day(), 19.0 * 60.0)
	_dig(&"defensa_2")
	_steps.check("cavar no pasa del anochecer", clock.get_minute_of_day() == EveNight.DUSK_MINUTE)
	_steps.check("ya no hay luz", not EveNight.has_light())
	_steps.check("el mapa: solo la casa", _goals() == 1)
	var last: ChangeInteractable = _spot(&"defensa_4")
	_steps.check("el cuarto lo dice", last.get_interaction_text() == tr("PCH_M04_FOSO_SIN_LUZ"))
	last.interact(_world.get_player())
	_steps.check("el cuarto no se cava", DefenseWorks.count_built() == 3)
	_steps.check("y explica por qué", _hint() == tr("PCH_M04_SIN_LUZ"))
	await _check_sleep(clock.get_day())
	_steps.check("el foso abierto ya no responde", not _spot(&"defensa_4").is_available())
	await _reload()
	_steps.check("al cargar es el día de la batalla", _mission() == &"m05")
	await _check_battle_starts()
	await _close()


## Quien no hace nada también llega a la batalla.
func _check_idle() -> void:
	await _open_eve()
	await _check_sleep(WorldClockService.instance().get_day())
	_steps.check("sin fosos", DefenseWorks.count_built() == 0)
	await _check_battle_starts()
	await _close()


## El lecho de verdad: el primer uso avisa y el segundo duerme.
func _check_sleep(day: int) -> void:
	_place(OUTSIDE_GATE)
	await _seconds(0.4)
	_steps.check("la víspera no se pelea", not _session().get_battle().is_active())
	_place(INSIDE)
	var bed: SleepSpotInteractable = SleepSpotInteractable.new()
	_world.add_child(bed)
	bed.interact(_world.get_player())
	var clock: WorldClockService = WorldClockService.instance()
	_steps.check("el lecho avisa", _hint() == tr("PCH_M04_DORMIR") and clock.get_day() == day)
	bed.interact(_world.get_player())
	await process_frame
	_steps.check("al segundo uso amanece", clock.get_day() == day + 1)
	_steps.check("empieza el día de la batalla", _mission() == &"m05")
	_steps.check("la víspera, cerrada", _world.get_journal().is_done(&"m04_vispera"))
	bed.interact(_world.get_player())
	_steps.check("después ya no pregunta", clock.get_day() == day + 2)
	bed.queue_free()


func _check_battle_starts() -> void:
	_place(OUTSIDE_GATE)
	await _seconds(0.6)
	_steps.check("al salir empieza la batalla", _session().get_battle().is_active())


func _open_eve() -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(3, float(NOON))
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


func _dig(id: StringName) -> void:
	_steps.check("%s: se puede cavar" % id, _spot(id).is_available())
	_spot(id).interact(_world.get_player())


func _reload() -> void:
	await _close()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	_steps.check("carga pedida", manager.request_load(CAMPAIGN, SaveManagerService.AUTO_SLOT))
	await _spawn()


func _spawn() -> void:
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			if _spot(&"defensa_4") != null:
				return
	_steps.check("mundo listo", false)


func _close() -> void:
	_world.queue_free()
	await process_frame
	await process_frame


func _place(point: Vector3) -> void:
	var height: float = _world.get_region().height_at(point.x, point.z)
	_world.place_player(Vector3(point.x, height + 0.3, point.z), 0.0)


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _session() -> CampaignSession:
	return _world.get_session()


func _spot(id: StringName) -> ChangeInteractable:
	var works: DefenseWorks = _session().get_defense_works() if _session() != null else null
	return works.get_spot(id) if works != null else null


func _mission() -> StringName:
	return _session().get_mission().get_mission_id()


func _goals() -> int:
	return RegionMap.sheet_for(_world).goals.size()


func _hint() -> String:
	return _world.get_player_hud().hint_label.text
