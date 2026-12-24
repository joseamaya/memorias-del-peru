extends SceneTree
## Se sabe qué hacer en la primera misión: el diario dice dónde está cada tarea y
## qué falta, los avisos salen después de hablar y todo sigue igual al cargar.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
## Hasta aquí se llega dentro del alcance de una indicación.
const NEAR: float = 45.0
const HOURS: Array[int] = [7, 10, 14, 16]

var _steps: CheckSteps = CheckSteps.new()
var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("mission_guide_check")
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	var world: RegionWorld = await _spawn()
	if world != null:
		await _check_places(world)
		await _check_guide(world, state)
		await _check_load(world, state)
		_check_rumors(state)
	state.clear()
	var ok: bool = _steps.is_ok()
	_steps.report("GUIDE")
	quit(0 if ok else 1)


## Cada uno está donde dice el texto, a cualquier hora de luz.
func _check_places(world: RegionWorld) -> void:
	var places: Dictionary[StringName, Array] = {
		&"npc_molendera": [&"mercado", &"mercado"],
		&"npc_tejedora": [&"taller", &"taller"],
		&"npc_agricultor": [&"puerta_sur", &"mercado"],
	}
	var director: NpcDirector = world.get_population().get_director()
	for hour: int in HOURS:
		WorldClockService.instance().set_time(1, hour * 60)
		await process_frame
		await process_frame
		for id: StringName in places:
			var place: StringName = places[id][0 if hour < 12 else 1]
			_steps.check("%s a las %d" % [id, hour], director.get_anchor(id) == place)
	WorldClockService.instance().set_time(1, 480)


func _check_guide(world: RegionWorld, state: WorldStateService) -> void:
	var hud: PlayerHud = world.get_player_hud()
	hud.hint_label.visible = false
	var before: String = _read(world)
	for key: String in ["PIRCA", "AGUA", "LANA", "MAIZ"]:
		_steps.check("el diario empieza por " + key, before.contains(tr("PCH_M01_T_" + key)))
	var presenter: DialoguePresenter = world.get_dialogue()
	presenter.start(&"m01_curaca", null)
	await process_frame
	hud.dialogue_choice.emit(0)
	for _i: int in 3:
		await process_frame
	_steps.check("no avisa mientras hablan", not hud.is_showing_hint())
	for _line: int in 3:
		hud.dialogue_advanced.emit()
		await process_frame
	_steps.check("Chanan termina de hablar", not presenter.is_active())
	await process_frame
	await process_frame
	_steps.check("remite al diario", hud.hint_label.text == tr("PCH_GUIA_ANOTADO"))
	_steps.check("y se ve", hud.is_showing_hint())
	state.set_flag(&"m01_agua_pedido", 1)
	var asked: String = _read(world)
	_steps.check("al pedirla, dice dónde está", asked.contains(tr("PCH_M01_T_AGUA_PEDIDO")))
	_steps.check("y ya no manda a preguntar", not asked.contains(tr("PCH_M01_T_AGUA")))
	hud.hint_label.visible = false
	await process_frame
	await process_frame
	_steps.check("también en pantalla", hud.hint_label.text == tr("PCH_M01_T_AGUA_PEDIDO"))
	state.set_flag(&"m01_agua", 1)
	hud.hint_label.visible = false
	await process_frame
	await process_frame
	_steps.check("dice cuántas quedan", hud.hint_label.text.contains(tr("PCH_GUIA_QUEDAN") % 3))
	var done: String = tr("UI_JOURNAL_STEP_DONE") % tr("PCH_M01_T_AGUA_HECHO")
	_steps.check("el diario la da por hecha", _read(world).contains(done))
	state.set_flag(&"m01_agua", 2)
	state.set_flag(&"m01_lana", 1)
	state.set_flag(&"m01_pirca", 1)
	var pending: Array[String] = world.get_session().get_mission().get_guide().get_pending()
	_steps.check("y cuándo queda una", pending[-1].contains(tr("PCH_GUIA_QUEDA_UNO")))


## Los avisos no se repiten al cargar; los pasos del diario, sí están.
func _check_load(world: RegionWorld, state: WorldStateService) -> void:
	var before: String = _read(world)
	world.queue_free()
	await process_frame
	var again: RegionWorld = await _spawn()
	if again == null:
		return
	_steps.check("el diario sigue igual al cargar", _read(again) == before)
	var guide: MissionGuide = again.get_session().get_mission().get_guide()
	_steps.check("sin avisos atrasados", guide.get_pending().is_empty())
	state.set_flag(&"m01_maiz", 1)
	_steps.check("acaba la misión", again.get_journal().is_done(&"m01_arrabal"))
	_steps.check("y sus avisos", guide.get_pending().is_empty())
	state.set_flag(&"m02_noticia", 1)
	await _check_who_talks(again)
	again.queue_free()
	await process_frame


## En M02, quien cuenta cada rumor está donde lo manda el diario.
func _check_who_talks(world: RegionWorld) -> void:
	var text: String = _read(world, &"m02_rumores")
	var panel: JournalPanel = world.get_player_hud().journal_panel
	panel.open(world.get_journal())
	_steps.check("se abre por lo que toca", panel.get_detail_title() == tr("PCH_M02_E2_TITULO"))
	panel.close()
	for key: String in ["TRUEQUE", "PLAZA", "SANTUARIO", "MIRADOR"]:
		_steps.check("rumores: " + key, text.contains(tr("PCH_M02_T_" + key)))
	var places: Dictionary[StringName, Vector2] = {
		&"npc_vecino_16": Vector2(-70, 60),
		&"npc_vecino_02": Vector2(0, 10),
		&"npc_vecino_11": Vector2(0, 62),
	}
	var director: NpcDirector = world.get_population().get_director()
	for day: int in [1, 2, 3]:
		for hour: int in HOURS:
			WorldClockService.instance().set_time(day, hour * 60)
			await process_frame
			await process_frame
			for id: StringName in places:
				var goal: Vector3 = director.get_goal(id)
				var gap: float = Vector2(goal.x, goal.z).distance_to(
					places[id] + _flat_origin(world)
				)
				_steps.check("%s, día %d, %d h (%.0f m)" % [id, day, hour, gap], gap < NEAR)


func _check_rumors(state: WorldStateService) -> void:
	_steps.check("no se marca nada solo", not state.has_flag(&"m02_mirador"))


func _flat_origin(world: RegionWorld) -> Vector2:
	var at: Vector3 = world.get_population().get_director().global_position
	return Vector2(_origin.x - at.x, _origin.z - at.z)


func _read(world: RegionWorld, entry: StringName = &"m01_arrabal") -> String:
	var panel: JournalPanel = world.get_player_hud().journal_panel
	var entries: Array[JournalEntry] = world.get_journal().get_entries()
	panel.open(world.get_journal())
	for index: int in entries.size():
		if entries[index].id == entry:
			panel.select_entry(index)
	var text: String = panel.get_detail_text()
	panel.close()
	return text


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() == null or not world.get_population().is_built():
			continue
		if world.get_session() != null and world.get_session().get_mission() != null:
			return world
	_steps.check("mundo listo", false)
	return null
