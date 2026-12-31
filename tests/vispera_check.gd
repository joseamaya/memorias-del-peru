extends SceneTree
## La víspera de Carmenca (F4 4.3.7): luz para tres fosos, cada uno se lleva su
## rato, el lecho avisa y dormir empieza el día de la batalla. Se guarda y se
## carga a media tarde y al despertar, y no hacer nada tampoco bloquea. La gente
## (4.3.7b): el corro del discurso, el agricultor, los honderos y el recuento.
##
##   -- discurso | gente | tarde | nada     juega solo uno de los casos

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const OUTSIDE_GATE: Vector3 = Vector3(1024.0, 0.0, 311.0)
const INSIDE: Vector3 = Vector3(1075.0, 0.0, 300.0)
const NOON: int = 14 * 60
const MORNING: int = 11 * 60
const CUSI: StringName = &"npc_cusi"
const CURACA: StringName = &"npc_curaca"
const SLINGERS: Array[StringName] = [&"npc_vecino_03", &"npc_vecino_13"]
const POSTS: Array[StringName] = [&"entrada_noroeste", &"entrada_noreste", &"entrada_oeste"]
## Radio de la cápsula por dos: menos sería un cuerpo dentro de otro.
const MIN_GAP: float = 0.7

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("vispera_check" + "_".join(OS.get_cmdline_user_args()))
	var cases: Dictionary[String, Callable] = {
		"discurso": _check_speech,
		"gente": _check_people,
		"tarde": _check_afternoon,
		"nada": _check_idle,
	}
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for case: String in cases:
		if wanted.is_empty() or wanted.has(case):
			await cases[case].call()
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
	_steps.check("el mapa: fosos, gente y casa", _goals() == 7)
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
	_steps.check("el mapa: ya sin fosos", _goals() == 3)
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
	await _seconds(0.3)
	var outside: Array[StringName] = []
	for npc: NpcDefinition in _director().get_definitions():
		var anchor: String = _director().get_anchor(npc.id)
		var home: bool = anchor.begins_with("casa") or anchor.begins_with("refugio")
		if not npc.stays_out and not home:
			outside.append(npc.id)
	_steps.check("quien no pelea va a casa", outside.is_empty())
	var farmer: StringName = _director().get_anchor(EveNight.FARMER)
	_steps.check("el agricultor sigue en el vado", farmer == &"chacra_vado")


## El corro escucha, el discurso se lleva la mañana y sin oírlo no hay tarde.
func _check_speech() -> void:
	await _open_eve(MORNING, false)
	var clock: WorldClockService = WorldClockService.instance()
	_steps.check("Chanan lo anuncia", _said(CURACA) == &"m04_curaca_anuncio")
	_steps.check("antes del discurso no se cava", not _spot(&"defensa_1").is_available())
	_steps.check("ni se pregunta al dormir", _session().confirm_rest())
	_steps.check("el mapa lleva a la plaza", _goals() == 1)
	_director().teleport_to_goal()
	for turn: int in WorldPhases.DAY_TURNS:
		clock.set_time(3 + turn, float(MORNING))
		await _seconds(0.1)
		_check_gaps("discurso, jornada %d" % turn)
		_steps.check("Cusi está en la plaza", _director().get_anchor(CUSI) == &"arrabal")
	clock.set_time(3, 16.0 * 60.0)
	await _seconds(0.1)
	_steps.check("por la tarde se recoge", _director().get_anchor(CUSI) == &"refugio_camino")
	clock.set_time(4, float(MORNING))
	await _seconds(0.1)
	_steps.check("y vuelve al día siguiente", _director().get_anchor(CUSI) == &"arrabal")
	_say(CUSI)
	await _seconds(0.3)
	_steps.check("empieza la tarde", EveNight.is_afternoon())
	_steps.check("son las dos", clock.get_minute_of_day() == NOON)
	_steps.check("ya se cava", _spot(&"defensa_1").is_available())
	_steps.check("Cusi se ha ido", _director().get_anchor(CUSI) == &"refugio_camino")
	await _close()


## Se habla con todos, se guarda con los honderos puestos y se lee la defensa.
func _check_people() -> void:
	await _open_eve()
	_steps.check("el agricultor espera", _said(EveNight.FARMER) == EveNight.FARMER_TALK)
	_say(EveNight.FARMER, 1)
	var state: WorldStateService = WorldStateService.instance()
	_steps.check("se guarda lo dicho", state.get_flag(EveNight.FARMER_FLAG) == 2)
	_steps.check("y no lo repite", _said(EveNight.FARMER) != EveNight.FARMER_TALK)
	for choice: int in POSTS.size():
		_say(SLINGERS[choice % 2], choice)
		await _seconds(0.2)
		for slinger: StringName in SLINGERS:
			_steps.check("honderos a su sitio", _director().get_anchor(slinger) == POSTS[choice])
		_check_gaps("honderos %d" % choice)
	_say(SLINGERS[0], 0)
	_dig(&"defensa_3")
	var lines: Array[StringName] = _say(CURACA)
	_steps.check("cuatro líneas", lines.size() == 4)
	_steps.check("el noroeste, tapado", lines.has(&"PCH_M04_NOROESTE_TAPADO"))
	_steps.check("el oeste, abierto", lines.has(&"PCH_M04_OESTE_ABIERTO"))
	_steps.check("la madre se despide", _said(&"npc_madre") == &"m04_madre")
	_say(&"npc_madre", 0)
	_steps.check("queda dicho", state.has_flag(&"m04_despedida"))
	var clock: WorldClockService = WorldClockService.instance()
	for turn: int in WorldPhases.DAY_TURNS:
		clock.set_time(3 + turn, 20.0 * 60.0)
		await _seconds(0.1)
		_check_gaps("anochecer, jornada %d" % turn)
	_check_posts()
	_steps.check("guardado", _session().save_auto())
	await _reload()
	await _seconds(0.3)
	_steps.check("al cargar siguen allí", _director().get_anchor(SLINGERS[0]) == POSTS[0])
	_steps.check("y tirarán allí", EveNight.slinger_post() == &"noroeste")
	_steps.check("el recuento recuerda", _say(CURACA).has(&"PCH_M04_NOROESTE_TAPADO"))
	_steps.check("el agricultor también", _said(EveNight.FARMER) != EveNight.FARMER_TALK)
	await _close()


## Al anochecer hay alguien en cada entrada.
func _check_posts() -> void:
	for anchor: StringName in [
		&"entrada_oeste", &"entrada_noroeste", &"entrada_noreste", &"chacra_vado"
	]:
		var here: int = 0
		for npc: NpcDefinition in _director().get_definitions():
			here += 1 if _director().get_anchor(npc.id) == anchor else 0
		_steps.check("%s: guardada" % anchor, here >= 2)


func _check_gaps(label: String) -> void:
	var points: Dictionary[StringName, Vector3] = {}
	for npc: NpcDefinition in _director().get_definitions():
		if not _director().is_indoors(npc.id):
			var goal: Vector3 = _director().get_goal(npc.id)
			for other: StringName in points:
				var gap: float = CampAvoidance.flat_distance(points[other], goal)
				if gap < MIN_GAP:
					_steps.check("%s: %s y %s a %.2f m" % [label, npc.id, other, gap], false)
			points[npc.id] = goal
	_steps.check("%s: hay gente" % label, points.size() > 10)


func _director() -> NpcDirector:
	return _world.get_population().get_director()


func _said(id: StringName) -> StringName:
	return _world.get_population().get_dialogue_id(id)


## Conversa hasta el final y devuelve las líneas. En la primera elección toma
## [param choice].
func _say(id: StringName, choice: int = 0) -> Array[StringName]:
	var talk: DialoguePresenter = _world.get_dialogue()
	var lines: Array[StringName] = []
	_steps.check("%s conversa" % id, talk.start(_said(id)))
	while talk.is_active() and lines.size() < 20:
		lines.append(talk.runner.get_current_text_key())
		if not talk.runner.advance():
			talk.runner.choose(choice)
	return lines


func _open_eve(minute: int = NOON, speech: bool = true) -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(3, float(minute))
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
	if speech:
		MissionSkip.hear_speech()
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
