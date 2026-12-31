extends SceneTree
## Después de Carmenca (F4 4.3.8): el agricultor no está a ninguna hora, Chanan
## cuenta a los suyos y cierra M05, y en la chacra quedan su vecino y su
## herramienta. Los cuatro finales del agua y las cuatro respuestas de la víspera
## tienen lo suyo, y todo se conserva al guardar.
##
## Los heridos esperan junto a las casas tres días, los fosos donde se peleó quedan
## hundidos y la chacra se seca.
##
##   -- vuelta | agua | callado | barrio     juega solo uno de los casos

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 900
const NOON: int = 14 * 60
const CURACA: StringName = &"npc_curaca"
const MILLER: StringName = &"npc_molendera"
const WITNESS: StringName = &"npc_vecino_06"
const WATER_TALKS: Array[StringName] = [
	&"m05_molendera_sin",
	&"m05_molendera_molienda",
	&"m05_molendera_chacra",
	&"m05_molendera_turnos"
]
const ANSWERS: int = 4
const MOTHER: StringName = &"npc_madre"
const SISTER: StringName = &"npc_hermana"
## El herido número uno, el dos…
const HURT: Array[StringName] = [
	&"npc_vecino_15", &"npc_vecino_02", &"npc_vecino_13", &"npc_vecino_03"
]
const WEST_PIT: StringName = &"defensa_1"
const SOUTH_PIT: StringName = &"defensa_2"

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("dia_siguiente_check" + "_".join(OS.get_cmdline_user_args()))
	var cases: Dictionary[String, Callable] = {
		"vuelta": _check_return,
		"agua": _check_water,
		"callado": _check_silent,
		"barrio": _check_neighbourhood,
	}
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for case: String in cases:
		if wanted.is_empty() or wanted.has(case):
			await cases[case].call()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("DIA_SIGUIENTE")
	quit(0 if ok else 1)


## Ganar, volver, contar, mirar la chacra, guardar y dormir.
func _check_return() -> void:
	await _open_battle_day()
	var state: WorldStateService = WorldStateService.instance()
	state.set_flag(EveNight.FARMER_FLAG, 2)
	_steps.check("antes está en el vado", _director().get_anchor(EveNight.FARMER) == &"chacra_vado")
	_steps.check("y se le ve", not _is_gone())
	_steps.check("antes no hay herramienta", _tool() == null)
	_steps.check("ni hace falta dormir para él", Aftermath.moment(state) == Aftermath.NOT_YET)
	await _win()
	_steps.check("se anota el día", state.get_flag(Aftermath.DAY_FLAG) == 3)
	_steps.check("falta el agricultor", _is_gone())
	_steps.check("M05 sigue", not state.has_flag(&"m05_fin"))
	_steps.check("la batalla, cumplida", _world.get_journal().is_done(&"m05_carmenca"))
	_steps.check("el diario manda volver", _world.get_journal().has(&"m05_vuelta"))
	_steps.check("el mapa lleva a Chanan", RegionMap.sheet_for(_world).goals.size() == 1)
	_steps.check("espera en el oeste", _director().get_anchor(CURACA) == &"entrada_oeste")
	_steps.check("cuenta a los suyos", _said(CURACA) == &"m05_cuenta")
	_steps.check("tres líneas", _say(CURACA).size() == 3)
	await _seconds(0.3)
	_steps.check("M05, cerrada", state.has_flag(&"m05_fin"))
	_steps.check("queda en la Memoria", _world.get_journal().has(Aftermath.MEMORY))
	_steps.check("ya no lo repite", _said(CURACA) == &"m05_curaca_hoy")
	_steps.check("en el vado hay alguien", _director().get_anchor(WITNESS) == &"chacra_vado")
	_steps.check("y lo cuenta", _said(WITNESS) == &"m05_vado")
	_look_at_tool(2)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar sigue faltando", _is_gone())
	_steps.check("con lo contado", _said(CURACA) == &"m05_curaca_hoy")
	_look_at_tool(2)
	_steps.check("se duerme", _session().rest_until_morning())
	await _seconds(0.3)
	_steps.check("Chanan pregunta por la chacra", _said(CURACA) == &"s02_turno")
	await _check_every_hour()
	_steps.check("al día siguiente, otra cosa", _said(WITNESS) == &"m05_vado_despues")
	# Al oírlos a todos se ha elegido la primera opción: la tierra descansa.
	_steps.check("Chanan también", _said(CURACA) == &"m05_curaca_despues")
	_steps.check("la molendera también", _said(MILLER) == &"m05_molendera_despues")
	await _close()


## Cada final del agua, con lo suyo; sin decidir, el encargo se cierra.
func _check_water() -> void:
	await _open_battle_day()
	var state: WorldStateService = WorldStateService.instance()
	var journal: Journal = _world.get_journal()
	_steps.check("el agua, sin decidir", not journal.is_done(SideActivities.AGUA_QUEST))
	await _win()
	_steps.check("el encargo del agua, cerrado", journal.is_done(SideActivities.AGUA_QUEST))
	for choice: int in WATER_TALKS.size():
		if choice > 1:
			state.set_flag(WorldPhases.WATER_FLAGS[choice - 2], 0)
		if choice > 0:
			state.set_flag(WorldPhases.WATER_FLAGS[choice - 1], 1)
			state.set_flag(SideActivities.AGUA_DECIDIDA, 1)
		_session().get_phases().refresh()
		await _seconds(0.1)
		_steps.check("agua %d" % choice, _said(MILLER) == WATER_TALKS[choice])
		_say(MILLER)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, lo mismo", _said(MILLER) == WATER_TALKS[3])
	for said: int in ANSWERS:
		state.set_flag(EveNight.FARMER_FLAG, said)
		_look_at_tool(said)
	await _close()


## Quien duerme sin hablar con nadie tampoco lo recupera, y Chanan aún lo cuenta.
func _check_silent() -> void:
	await _open_battle_day()
	await _win()
	_steps.check("se duerme sin preguntar", _session().confirm_rest())
	_steps.check("amanece", _session().rest_until_morning())
	await _seconds(0.5)
	_steps.check("sigue faltando", _is_gone())
	_steps.check("Chanan aún no lo ha dicho", _said(CURACA) == &"m05_cuenta")
	_steps.check("ya no espera en el oeste", _director().get_anchor(CURACA) != &"entrada_oeste")
	await _reload()
	_steps.check("ni al cargar", _is_gone())
	_say(CURACA)
	await _seconds(0.3)
	_steps.check("y se cierra igual", WorldStateService.instance().has_flag(&"m05_fin"))
	await _close()


## Cada cuenta de heridos, tres días; los fosos, la chacra y lo que dicen en casa.
func _check_neighbourhood() -> void:
	await _open_battle_day()
	var state: WorldStateService = WorldStateService.instance()
	var clock: WorldClockService = WorldClockService.instance()
	state.set_change(WEST_PIT, 1)
	state.set_change(SOUTH_PIT, 1)
	_steps.check("antes no hay heridos", _count_hurt() == 0)
	Aftermath.leave_marks([&"oeste", &"noreste"], false)
	await _win()
	_steps.check("dos heridos", state.get_flag(Aftermath.WOUNDED_FLAG) == 2 and _count_hurt() == 2)
	var works: DefenseWorks = _session().get_defense_works()
	_steps.check("el foso del oeste, hundido", works.is_sunk(WEST_PIT))
	_steps.check("ya no está tapado", not works.is_built(WEST_PIT))
	_steps.check("el del vado, entero", works.is_built(SOUTH_PIT) and not works.is_sunk(SOUTH_PIT))
	_steps.check("la chacra, verde", is_zero_approx(_dryness()))
	_steps.check("la madre, hoy", _say(MOTHER).has(&"PCH_M05_MADRE"))
	if state.get_flag(WorldPhases.SISTER_FLAG) != WorldPhases.SISTER_GONE:
		_steps.check("la hermana, hoy", _said(SISTER) == &"m05_hermana")
	for count: int in range(1, Aftermath.MAX_WOUNDED + 1):
		state.set_flag(Aftermath.WOUNDED_FLAG, count)
		_session().get_phases().refresh()
		_world.get_population().settle(clock)
		_steps.check("heridos: %d" % count, _count_hurt() == count)
	for sister: int in [WorldPhases.SISTER_GONE, WorldPhases.SISTER_STAYS]:
		state.set_flag(WorldPhases.SISTER_FLAG, sister)
		clock.set_time(4, float(NOON))
		await _seconds(0.3)
		var gone: bool = sister == WorldPhases.SISTER_GONE
		var line: StringName = &"m05_madre_sola_despues" if gone else &"m05_madre_despues"
		_steps.check("la madre, después (%d)" % sister, _said(MOTHER) == line)
	_steps.check("la hermana, después", _said(SISTER) == &"m05_hermana_despues")
	_steps.check("la chacra empieza a secarse", _dryness() > 0.0 and _dryness() < 1.0)
	_steps.check("guardado", _session().save_auto())
	await _reload()
	_steps.check("al cargar, los cuatro", _count_hurt() == Aftermath.MAX_WOUNDED)
	works = _session().get_defense_works()
	_steps.check("al cargar, hundido", works.is_sunk(WEST_PIT) and not works.is_built(WEST_PIT))
	_steps.check("al cargar, a medio secar", _dryness() > 0.0 and _dryness() < 1.0)
	clock.set_time(5, float(NOON))
	await _seconds(0.3)
	_steps.check("el tercer día siguen", _count_hurt() == Aftermath.MAX_WOUNDED)
	clock.set_time(6, float(NOON))
	await _seconds(0.3)
	_world.get_population().settle(clock)
	_steps.check("al cuarto, a lo suyo", _count_hurt() == 0)
	_steps.check("la chacra, seca", is_equal_approx(_dryness(), 1.0))
	await _close()


## Heridos en su sitio junto a las casas, de rodillas y en orden.
func _count_hurt() -> int:
	var count: int = 0
	for index: int in HURT.size():
		var spot: WorkSpot = _director().posts.get_spot(HURT[index])
		if spot != null and spot.id == StringName("herido_%d" % (index + 1)):
			count += 1 if _director().posts.get_activity(HURT[index]) == &"rest" else 0
	return count


func _dryness() -> float:
	var city: Node3D = _world.get_streamer().get_loaded_node(RegionMap.CITY)
	var gardens: NeighborhoodGardens = city.get_node_or_null(Aftermath.GARDENS)
	return gardens.get_dryness() if gardens != null else -1.0


## Las tres jornadas, cada media hora: ni en la calle, ni en casa, ni en boca de
## nadie como si viviera.
func _check_every_hour() -> void:
	var clock: WorldClockService = WorldClockService.instance()
	for turn: int in WorldPhases.DAY_TURNS:
		clock.set_time(4 + turn, 0.0)
		await _seconds(0.2)
		for half: int in 48:
			clock.set_time(4 + turn, half * 30.0)
			_world.get_population().settle(clock)
			if not _is_gone():
				_steps.check("día %d, %d min: no está" % [4 + turn, half * 30], false)
		_check_mentions(turn)
	clock.set_time(6, float(NOON))
	await _seconds(0.2)


## Lo que se puede oír de cualquiera, en busca de su nombre en textos de antes.
func _check_mentions(turn: int) -> void:
	for npc: NpcDefinition in _director().get_definitions():
		var talk: DialoguePresenter = _world.get_dialogue()
		if npc.is_gone(_director().world_conditions) or not talk.has_graph(npc.dialogue_id):
			continue
		for key: StringName in _say(npc.id):
			var old: bool = tr(String(key)).to_lower().contains("agricultor")
			if old and not key.begins_with("PCH_M05"):
				_steps.check("jornada %d, %s: %s" % [turn, npc.id, key], false)


func _look_at_tool(said: int) -> void:
	var tool: FarmTool = _tool()
	_steps.check("la herramienta está", tool != null and tool.is_available())
	if tool == null:
		return
	tool.interact(_world.get_player())
	var shown: String = _world.get_player_hud().subtitle_label.text
	_steps.check("y dice lo suyo (%d)" % said, shown == tr(String(FarmTool.LINES[said])))


func _is_gone() -> bool:
	var director: NpcDirector = _director()
	return (
		director.get_lod(EveNight.FARMER) == NpcSimActor.Lod.DORMANT
		and not director.is_indoors(EveNight.FARMER)
	)


func _tool() -> FarmTool:
	return _session().get_node(^"Aftermath/FarmTool") as FarmTool if _has_tool() else null


func _has_tool() -> bool:
	return _session().has_node(^"Aftermath/FarmTool")


func _win() -> void:
	WorldStateService.instance().set_flag(CarmencaBattle.VICTORY_FLAG, 1)
	await _seconds(0.4)


func _director() -> NpcDirector:
	return _world.get_population().get_director()


func _session() -> CampaignSession:
	return _world.get_session()


func _said(id: StringName) -> StringName:
	return _world.get_population().get_dialogue_id(id)


## Conversa hasta el final y devuelve las líneas.
func _say(id: StringName) -> Array[StringName]:
	var talk: DialoguePresenter = _world.get_dialogue()
	var lines: Array[StringName] = []
	_steps.check("%s conversa" % id, talk.start(_said(id)))
	while talk.is_active() and lines.size() < 20:
		lines.append(talk.runner.get_current_text_key())
		if not talk.runner.advance():
			talk.runner.choose(0)
	return lines


## La mañana de la batalla, con el agua pedida y sin decidir.
func _open_battle_day() -> void:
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
	MissionSkip.sleep_eve()
	await _seconds(0.3)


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
