extends SceneTree
## Lo que no dijiste (F4 4.3.9b): el anciano espera a Yauri en el arrabal, con Chanan
## y su nieto delante, y pregunta según lo que se hizo con la noticia. Cada una de
## las seis respuestas cambia dónde están los dos y lo que dicen, y se conserva al
## guardar. Sin decisión en M02 no hay reproche.
##
##   -- 1 | 2 | 3 | 4 | 5 | 6 | antigua     juega solo una respuesta

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const WON_ON: int = 3
const MORNING: float = 9.0 * 60.0
const AFTERNOON: float = 14.0 * 60.0
const NIGHT: float = 22.0 * 60.0
const CURACA: StringName = &"npc_curaca"
const ELDER: StringName = &"npc_anciano"
const BOY: StringName = &"npc_nino"
## Los tres se ven las caras.
const NEAR: float = 6.0
const PLACES: Array[StringName] = [&"arrabal", &"arrabal_calle"]
## Lo que dicen el anciano y el muchacho después de cada respuesta.
const ELDER_AFTER: Dictionary[int, StringName] = {
	ElderReproach.SORRY: &"s02_anciano_calle",
	ElderReproach.SPARED: &"",
	ElderReproach.BLAMED: &"s02_anciano_ayllu",
	ElderReproach.RIGHT: &"s02_anciano_hijo",
	ElderReproach.UNSURE: &"s02_anciano_hijo",
	ElderReproach.REGRET: &"s02_anciano_camino",
}
const BOY_AFTER: Dictionary[int, StringName] = {
	ElderReproach.SORRY: &"s02_nino_calle",
	ElderReproach.SPARED: &"s02_nino_callado",
	ElderReproach.BLAMED: &"s02_nino_ayllu",
	ElderReproach.RIGHT: &"s02_nino_hijo",
	ElderReproach.UNSURE: &"s02_nino_hijo",
	ElderReproach.REGRET: &"s02_nino_hijo",
}

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("reproche_check" + "_".join(OS.get_cmdline_user_args()))
	var cases: Dictionary[String, Callable] = {"antigua": _check_old_game}
	for given: int in ELDER_AFTER:
		cases[str(given)] = _check_answer.bind(given)
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for case: String in cases:
		if wanted.is_empty() or wanted.has(case):
			await cases[case].call()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("REPROCHE")
	quit(0 if ok else 1)


## De 1 a 3 responde quien calló; de 4 a 6, quien lo contó.
func _check_answer(given: int) -> void:
	var silent: bool = given <= ElderReproach.BLAMED
	var question: StringName = &"s02_pregunta_reproche_contado"
	if silent:
		question = &"s02_pregunta_reproche_callado"
	await _open_day_after(WorldPhases.NEWS_CURACA_ONLY if silent else WorldPhases.NEWS_EVERYONE)
	var state: WorldStateService = WorldStateService.instance()
	_steps.check("antes de la cuenta, a lo suyo", _whereabouts() == ElderReproach.ROUTINE)
	state.set_flag(Aftermath.COUNT_FLAG, 1)
	await _at(1, MORNING)
	_check_waiting(question)
	await _at(2, AFTERNOON)
	_check_waiting(question)
	_answer((given - 1) % 3, given == ElderReproach.BLAMED)
	await _seconds(0.3)
	_steps.check("contestado", state.get_flag(ElderReproach.ANSWER_FLAG) == given)
	_steps.check("en la Memoria", _world.get_journal().has(ElderReproach.MEMORY))
	await _check_after(given)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, en la Memoria", _world.get_journal().has(ElderReproach.MEMORY))
	await _check_after(given)
	await _close()


func _check_waiting(question: StringName) -> void:
	_steps.check("pregunta", _said(ELDER) == question)
	var director: NpcDirector = _director()
	var elder: Vector3 = director.get_goal(ELDER)
	_steps.check("con Chanan delante", elder.distance_to(director.get_goal(CURACA)) < NEAR)
	_steps.check("y el muchacho", elder.distance_to(director.get_goal(BOY)) < NEAR)
	for id: StringName in [ELDER, BOY]:
		_steps.check("%s, en sitio libre" % id, _is_clear(director.get_goal(id)))


## Tres jornadas después de contestar [param given].
func _check_after(given: int) -> void:
	for passed: int in [3, 4, 5]:
		var title: String = "%d, día %d: " % [given, passed]
		await _at(passed, MORNING)
		_steps.check(title + "dice el anciano", _said(ELDER) == ELDER_AFTER[given])
		_steps.check(title + "dice el muchacho", _said(BOY) == BOY_AFTER[given])
		_check_street(title + "mañana", given)
		await _at(passed, AFTERNOON)
		var waits: bool = _director().get_anchor(ELDER) == &"camino_oeste"
		_steps.check(title + "en el camino", waits == (given == ElderReproach.REGRET))
		if waits:
			_steps.check(title + "en sitio libre", _is_clear(_director().get_goal(ELDER)))
		else:
			_check_street(title + "tarde", given)
		await _at(passed, NIGHT)
		_check_street(title + "noche", given)


## Los dos en el arrabal, o los dos fuera de él.
func _check_street(title: String, given: int) -> void:
	var boy: StringName = _director().get_anchor(BOY)
	if given == ElderReproach.BLAMED:
		_steps.check(title + ", el muchacho falta", boy == &"ayllu_este")
		_steps.check(title + ", el anciano también", not _is_in_street(ELDER))
	else:
		_steps.check(title + ", el anciano está", _is_in_street(ELDER))
		_steps.check(title + ", el muchacho no se ha ido", boy != &"ayllu_este")


func _check_old_game() -> void:
	await _open_day_after(0)
	WorldStateService.instance().set_flag(Aftermath.COUNT_FLAG, 1)
	await _at(1, MORNING)
	_steps.check("nadie reprocha nada", _whereabouts() == ElderReproach.ROUTINE)
	_steps.check("el anciano no pregunta", _said(ELDER) == &"")
	_steps.check("ni está esperando", _director().get_anchor(ELDER) != &"arrabal")
	_steps.check("nada en la Memoria", not _world.get_journal().has(ElderReproach.MEMORY))
	await _close()


## Contesta con la opción [param index]; si culpa a Chanan, ella responde.
func _answer(index: int, blames: bool) -> void:
	var talk: DialoguePresenter = _world.get_dialogue()
	_steps.check("conversa", talk.start(_said(ELDER)))
	_steps.check("tres respuestas", talk.runner.get_visible_choices().size() == 3)
	talk.runner.choose(index)
	var heard: Array[StringName] = []
	while talk.is_active() and heard.size() < 5:
		heard.append(talk.runner.get_current_text_key())
		talk.runner.advance()
	_steps.check("Chanan responde", heard.has(&"PCH_S02_REPROCHE_CHANAN") == blames)


func _whereabouts() -> int:
	return ElderReproach.whereabouts(WorldStateService.instance())


func _is_in_street(id: StringName) -> bool:
	return PLACES.has(_director().get_anchor(id))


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


func _said(id: StringName) -> StringName:
	return _world.get_population().get_dialogue_id(id)


## La mañana siguiente, sin que Chanan haya contado aún a los suyos.
func _open_day_after(news: int) -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(WON_ON, AFTERNOON)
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
	state.set_flag(WorldPhases.NEWS_FLAG, news)
	MissionSkip.sleep_eve()
	await _seconds(0.3)
	Aftermath.leave_marks([&"oeste", &"noreste"], false)
	state.set_flag(CarmencaBattle.VICTORY_FLAG, 1)
	await _seconds(0.3)
	await _at(1, MORNING)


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
