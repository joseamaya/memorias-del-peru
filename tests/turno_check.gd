extends SceneTree
## El turno que queda libre (F4 4.3.9a): Chanan manda preguntar, se oye a la
## molendera según cómo acabó el agua y al vecino del vado, y se decide. Cada final
## cambia la chacra, los puestos, las conversaciones y el diario, y se conserva al
## guardar. No decidir también deja la chacra seca, sin perder la pregunta.
##
## Un foso hundido se vuelve a tapar de día.
##
##   -- molendera | vecino | descanso | nadie | foso     juega solo uno

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const WON_ON: int = 3
const MORNING: float = 9.0 * 60.0
const AFTERNOON: float = 14.0 * 60.0
const CURACA: StringName = &"npc_curaca"
const MILLER: StringName = &"npc_molendera"
const WITNESS: StringName = &"npc_vecino_06"
const WATERING: StringName = &"vado_riego"
const MILLER_ANSWERS: Array[StringName] = [
	&"s02_pregunta_molendera_sin",
	&"s02_pregunta_molendera_molienda",
	&"s02_pregunta_molendera_chacra",
	&"s02_pregunta_molendera_turnos",
]
const PIT: StringName = &"defensa_1"

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("turno_check" + "_".join(OS.get_cmdline_user_args()))
	var cases: Dictionary[String, Callable] = {
		"molendera": _check_miller,
		"vecino": _check_witness,
		"descanso": _check_fallow,
		"nadie": _check_undecided,
		"foso": _check_pit,
	}
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for case: String in cases:
		if wanted.is_empty() or wanted.has(case):
			await cases[case].call()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("TURNO")
	quit(0 if ok else 1)


## Las cuatro respuestas según el agua y, al final, riega ella.
func _check_miller() -> void:
	await _open_day_after()
	var state: WorldStateService = WorldStateService.instance()
	_steps.check("la molendera aún no lo sabe", _said(MILLER) == &"m05_molendera_despues")
	await _ask()
	for water: int in MILLER_ANSWERS.size():
		if water > 1:
			state.set_flag(WorldPhases.WATER_FLAGS[water - 2], 0)
		if water > 0:
			state.set_flag(WorldPhases.WATER_FLAGS[water - 1], 1)
		state.set_flag(FarmTurn.MILLER_FLAG, 0)
		_session().get_phases().refresh()
		await _seconds(0.1)
		_steps.check("agua %d" % water, _said(MILLER) == MILLER_ANSWERS[water])
		_talk(MILLER, &"")
	await _seconds(0.2)
	_steps.check("contesta una sola vez", _said(MILLER) == &"m05_molendera_despues")
	_steps.check("del vecino no se sabe", not _options().has(&"PCH_S02_TURNO_VECINO_OPCION"))
	await _decide(&"PCH_S02_TURNO_MOLENDERA_OPCION", FarmTurn.MILLER)
	await _at(1, AFTERNOON)
	_check_miller_waters()
	await _at(2, MORNING)
	_steps.check("por la mañana muele", _spot(MILLER) == &"batan_mercado")
	_steps.check("el vecino sigue viniendo", _spot(WITNESS) == &"vado_vecino")
	_steps.check("la chacra se recupera", _dryness() > 0.0 and _dryness() < 0.45)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, a medias", _dryness() > 0.0 and _dryness() < 0.45)
	_steps.check("al cargar, decidido", _world.get_journal().is_done(FarmTurn.QUEST))
	await _at(3, AFTERNOON)
	_check_miller_waters()
	_steps.check("la chacra, verde", is_zero_approx(_dryness()))
	await _close()


func _check_miller_waters() -> void:
	_steps.check("riega ella", _spot(MILLER) == WATERING)
	_steps.check("y lo cuenta", _said(MILLER) == &"s02_molendera_riega")
	_steps.check("el cántaro, junto al cerco", _has_jar())
	_steps.check("el vecino, en otra parte", _spot(WITNESS) != WATERING)


func _check_witness() -> void:
	await _open_day_after()
	await _ask()
	_steps.check("al vecino se le pregunta", _said(WITNESS) == &"s02_pregunta_vecino")
	_talk(WITNESS, &"")
	await _seconds(0.2)
	_steps.check("contesta una sola vez", _said(WITNESS) == &"m05_vado_despues")
	_steps.check("de ella no se sabe", not _options().has(&"PCH_S02_TURNO_MOLENDERA_OPCION"))
	await _decide(&"PCH_S02_TURNO_VECINO_OPCION", FarmTurn.WITNESS)
	for passed: int in [1, 2, 3]:
		for minute: float in [MORNING, AFTERNOON]:
			await _at(passed, minute)
			_steps.check("día %d: riega él" % passed, _spot(WITNESS) == WATERING)
	_steps.check("y lo cuenta", _said(WITNESS) == &"s02_vecino_riega")
	_steps.check("ella, en su batán", _spot(MILLER) == &"batan_mercado")
	_steps.check("ella ya no espera la pregunta", _said(MILLER) == &"m05_molendera_despues")
	_steps.check("la chacra, verde", is_zero_approx(_dryness()))
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, sigue", _spot(WITNESS) == WATERING and is_zero_approx(_dryness()))
	_steps.check("al cargar, el cántaro", _has_jar())
	await _close()


func _check_fallow() -> void:
	await _open_day_after()
	await _ask()
	await _decide(&"PCH_S02_TURNO_DESCANSO_OPCION", FarmTurn.FALLOW)
	await _at(4, AFTERNOON)
	_steps.check("la chacra, seca", is_equal_approx(_dryness(), 1.0))
	_steps.check("nadie riega", _spot(MILLER) != WATERING and _spot(WITNESS) != WATERING)
	_steps.check("ni hay cántaro", not _has_jar())
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, igual", is_equal_approx(_dryness(), 1.0))
	_steps.check("Chanan no insiste", _said(CURACA) == &"m05_curaca_despues")
	await _close()


## Quien no decide puede volver: se le pregunta cada día de otra manera.
func _check_undecided() -> void:
	await _open_day_after()
	await _ask()
	_talk(CURACA, &"PCH_S02_TURNO_PENSAR_OPCION")
	await _seconds(0.2)
	_steps.check("sin decidir", not WorldStateService.instance().has_flag(FarmTurn.CHOICE_FLAG))
	_steps.check("guardado", _session().save_auto())
	await _reload()
	await _at(4, AFTERNOON)
	_steps.check("la chacra se seca igual", is_equal_approx(_dryness(), 1.0))
	_steps.check("el encargo sigue abierto", not _world.get_journal().is_done(FarmTurn.QUEST))
	_steps.check("Chanan sigue esperando", _said(CURACA) == &"s02_turno")
	_steps.check("y ellos también", _said(WITNESS) == &"s02_pregunta_vecino")
	_talk(WITNESS, &"")
	await _seconds(0.2)
	await _decide(&"PCH_S02_TURNO_VECINO_OPCION", FarmTurn.WITNESS)
	await _at(5, MORNING)
	_steps.check("tarde, pero revive", is_equal_approx(_dryness(), 0.5))
	await _close()


func _check_pit() -> void:
	await _open_day_after()
	var works: DefenseWorks = _session().get_defense_works()
	var clock: WorldClockService = WorldClockService.instance()
	var spot: ChangeInteractable = works.get_spot(PIT)
	_steps.check("hundido", works.is_sunk(PIT) and not works.is_built(PIT))
	_steps.check("se puede tapar", spot.is_available())
	_steps.check("lo dice", spot.get_interaction_text() == tr("PCH_S02_FOSO_TAPAR"))
	_steps.check("los demás, no", not works.get_spot(&"defensa_3").is_available())
	await _at(1, 22.0 * 60.0)
	spot.interact(_world.get_player())
	_steps.check("de noche, no", works.is_sunk(PIT))
	await _at(2, MORNING)
	spot.interact(_world.get_player())
	await _seconds(0.2)
	_steps.check("tapado", works.is_built(PIT) and not works.is_sunk(PIT))
	_steps.check("una sola vez", not spot.is_available())
	var spent: int = clock.get_minute_of_day() - int(MORNING)
	_steps.check("cuesta hora y media", spent >= EveNight.PIT_MINUTES)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	works = _session().get_defense_works()
	_steps.check("al cargar, tapado", works.is_built(PIT) and not works.is_sunk(PIT))
	await _close()


## Chanan lo pide; al principio solo se puede descansar la tierra o pensarlo.
func _ask() -> void:
	_steps.check("Chanan lo pide", _said(CURACA) == &"s02_turno")
	_steps.check("todavía sin nombres", _options().size() == 2)
	await _seconds(0.3)
	_steps.check("en el diario", _world.get_journal().has(FarmTurn.QUEST))
	_steps.check("sin cerrar", not _world.get_journal().is_done(FarmTurn.QUEST))


func _decide(option: StringName, expected: int) -> void:
	_talk(CURACA, option)
	await _seconds(0.3)
	var state: WorldStateService = WorldStateService.instance()
	_steps.check("decidido %d" % expected, state.get_flag(FarmTurn.CHOICE_FLAG) == expected)
	_steps.check("encargo cerrado", _world.get_journal().is_done(FarmTurn.QUEST))
	_steps.check("queda en la Memoria", _world.get_journal().has(FarmTurn.MEMORY))
	_steps.check("Chanan pasa a otra cosa", _said(CURACA) == &"m05_curaca_despues")


## Opciones que ofrece Chanan, sin elegir ninguna de las que deciden.
func _options() -> Array[StringName]:
	var found: Array[StringName] = []
	var talk: DialoguePresenter = _world.get_dialogue()
	_steps.check("Chanan conversa", talk.start(_said(CURACA)))
	for option: DialogueChoice in talk.runner.get_visible_choices():
		found.append(option.text_key)
	_finish(&"PCH_S02_TURNO_PENSAR_OPCION")
	return found


## Conversa hasta el final eligiendo [param option].
func _talk(id: StringName, option: StringName) -> void:
	_steps.check("%s conversa" % id, _world.get_dialogue().start(_said(id)))
	_finish(option)


func _finish(option: StringName) -> void:
	var talk: DialoguePresenter = _world.get_dialogue()
	for _i: int in 20:
		if not talk.is_active():
			return
		if talk.runner.advance():
			continue
		var options: Array[DialogueChoice] = talk.runner.get_visible_choices()
		var picked: int = -1
		for index: int in options.size():
			if options[index].text_key == option:
				picked = index
		_steps.check("se ofrece %s" % option, picked >= 0)
		talk.runner.choose(maxi(picked, 0))
	_steps.check("la conversación acaba", not talk.is_active())


## [param passed] días después de ganar, con cada uno ya en su sitio.
func _at(passed: int, minute: float) -> void:
	WorldClockService.instance().set_time(WON_ON + passed, minute)
	await _seconds(0.3)
	_world.get_population().settle(WorldClockService.instance())


func _spot(id: StringName) -> StringName:
	var spot: WorkSpot = _director().posts.get_spot(id)
	return spot.id if spot != null else &""


func _has_jar() -> bool:
	var city: Node3D = _world.get_streamer().get_loaded_node(RegionMap.CITY)
	var props: Node = city.get_node_or_null(PhaseController.PROPS_NODE)
	for prop: Node in props.get_children() if props != null else []:
		if String(prop.name).begins_with("cantaro_vado"):
			return true
	return false


func _dryness() -> float:
	var city: Node3D = _world.get_streamer().get_loaded_node(RegionMap.CITY)
	var gardens: NeighborhoodGardens = city.get_node_or_null(Aftermath.GARDENS)
	return gardens.get_dryness() if gardens != null else -1.0


func _director() -> NpcDirector:
	return _world.get_population().get_director()


func _session() -> CampaignSession:
	return _world.get_session()


func _said(id: StringName) -> StringName:
	return _world.get_population().get_dialogue_id(id)


## La mañana siguiente a la batalla, con lo de Chanan ya contado.
func _open_day_after() -> void:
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
	MissionSkip.sleep_eve()
	await _seconds(0.3)
	state.set_change(PIT, 1)
	Aftermath.leave_marks([&"oeste", &"noreste"], false)
	state.set_flag(CarmencaBattle.VICTORY_FLAG, 1)
	await _seconds(0.3)
	state.set_flag(Aftermath.COUNT_FLAG, 1)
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
