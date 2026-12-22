extends SceneTree
## Fases del mundo jugando (F4 4.2.2): de la paz a la noticia sin recargar el
## Cusco, con vecinos, objetos y lugares que cambian; autoguardado al cambiar y
## ciclo guardar/cargar en las cinco fases.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const CITY: StringName = &"s1_cusco"
const SETTLE_FRAMES: int = 600
const MORNING: int = 480
## Atados del arrabal y costales del almacén.
const NEWS_PROPS: int = 8
const PEACE_PROPS: int = 4
## Tres casas del arrabal cerradas, con dos piezas cada una.
const WAR_PROPS: int = 8

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("world_phases_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(1, MORNING)
	var world: RegionWorld = await _spawn()
	if world != null:
		await _check_news(world)
		_check_absence(world)
		await _close(world)
		await _check_round_trips()
		await _check_manual_load_keeps_auto()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("PHASES")
	quit(0 if ok else 1)


## Cumple la etapa 1 de la misión: el mundo pasa solo de la paz a la noticia.
func _check_news(world: RegionWorld) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var manager: SaveManagerService = SaveManagerService.instance()
	var director: NpcDirector = world.get_population().get_director()
	var phases: PhaseController = world.get_session().get_phases()
	var discovery: DiscoveryService = world.get_discovery()
	var city: Node3D = world.get_streamer().get_loaded_node(CITY)
	await _visit(world, &"poi_22")
	_steps.check("paz: POI-22 cerrado al pasar", not discovery.is_discovered(&"poi_22"))
	await _visit(world, &"poi_21")
	_steps.check("paz: POI-21 cerrado al pasar", not discovery.is_discovered(&"poi_21"))
	_steps.check("paz: sin atados", phases.get_prop_count(CITY) == PEACE_PROPS)
	_steps.check("paz: vecino en el mercado", director.get_anchor(&"npc_vecino_03") == &"mercado")
	_steps.check("paz: calle normal", director.get_anchor(&"npc_vecino_14") == &"arrabal_calle")
	_steps.check("paz: nada guardado", not manager.has_slot(CAMPAIGN, AUTO))

	var dialogue: DialoguePresenter = world.get_dialogue()
	_steps.check("conversación abierta", dialogue.start(&"m01_curaca"))
	await process_frame
	for flag: StringName in [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]:
		state.set_flag(flag, 1)
	for _i: int in 5:
		await process_frame
	_steps.check("el mensajero abre la noticia", state.get_phase() == WorldPhases.NOTICIA)
	_steps.check("no guarda durante el diálogo", phases.is_autosave_pending())
	_steps.check("ranura aún vacía", not manager.has_slot(CAMPAIGN, AUTO))
	_finish_dialogue(dialogue)
	for _i: int in 5:
		await process_frame
	_steps.check("guarda al cerrar el diálogo", manager.has_slot(CAMPAIGN, AUTO))
	_steps.check("mismo sector, sin recarga", world.get_streamer().get_loaded_node(CITY) == city)
	_steps.check("noticia: atados", phases.get_prop_count(CITY) == NEWS_PROPS)
	_steps.check(
		"noticia: camino vigilado", director.get_anchor(&"npc_vecino_14") == &"camino_oeste"
	)
	_steps.check("noticia: corrillo", director.get_anchor(&"npc_vecino_03") == &"plaza")
	await _visit(world, &"poi_22")
	_steps.check("noticia: POI-22 descubierto al pasar", discovery.is_discovered(&"poi_22"))
	await _visit(world, &"poi_21")
	_steps.check("noticia: POI-21 descubierto al pasar", discovery.is_discovered(&"poi_21"))


func _finish_dialogue(dialogue: DialoguePresenter) -> void:
	for _i: int in 20:
		if not dialogue.is_active():
			return
		if dialogue.runner.get_visible_choices().is_empty():
			dialogue.runner.advance()
		else:
			dialogue.runner.choose(0)


func _check_absence(world: RegionWorld) -> void:
	var director: NpcDirector = world.get_population().get_director()
	var absent: Array[StringName] = [&"npc_curaca"]
	director.set_absent(absent)
	director.update_lod()
	_steps.check("ausente sin cuerpo", director.get_lod(&"npc_curaca") == NpcSimActor.Lod.DORMANT)
	absent.clear()
	director.set_absent(absent)
	director.update_lod()
	_steps.check("vuelve", director.get_lod(&"npc_curaca") != NpcSimActor.Lod.DORMANT)
	_steps.check("vuelve en su sitio", director.is_at_goal(&"npc_curaca"))


## Cada fase se guarda, se carga en un mundo nuevo y de ahí se pasa a la siguiente.
func _check_round_trips() -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var world: RegionWorld = await _spawn()
	for phase: StringName in WorldPhases.ORDER:
		if world == null:
			return
		WorldPhases.advance_to(phase)
		_steps.check("%s: guarda" % phase, world.get_session().save_auto())
		await _close(world)
		WorldStateService.instance().clear()
		SaveManagerService.instance().request_load(CAMPAIGN, AUTO)
		world = await _spawn()
		if world != null:
			_check_phase(world, phase)
	await _close(world)


func _check_phase(world: RegionWorld, phase: StringName) -> void:
	var index: int = WorldPhases.index_of(phase)
	var expected: int = 0
	if phase == WorldPhases.PAZ:
		expected = PEACE_PROPS
	elif phase == WorldPhases.NOTICIA:
		expected = NEWS_PROPS
	elif phase == WorldPhases.GUERRA:
		expected = WAR_PROPS
	var phases: PhaseController = world.get_session().get_phases()
	_steps.check("%s: se conserva" % phase, phases.get_phase_index() == index)
	_steps.check("%s: lugares" % phase, world.get_discovery().world_stage == index)
	_steps.check("%s: objetos" % phase, phases.get_prop_count(CITY) == expected)


## Una partida de 4.1 en la etapa 2 se guardó en paz. Al cargarla pasa a la
## noticia, pero cargar no escribe en la ranura automática.
func _check_manual_load_keeps_auto() -> void:
	var state: WorldStateService = WorldStateService.instance()
	var manager: SaveManagerService = SaveManagerService.instance()
	var slot: StringName = SaveSlots.MANUAL[0]
	state.clear()
	CampaignStateService.instance().clear()
	var copied: Error = OldSaves.install("etapa_2", CAMPAIGN, slot)
	_steps.check("partida antigua copiada", copied == OK)
	manager.delete_slot(CAMPAIGN, AUTO)
	manager.request_load(CAMPAIGN, slot)
	var loaded: RegionWorld = await _spawn()
	if loaded == null:
		return
	for _i: int in 5:
		await process_frame
	_steps.check("partida antigua: noticia", state.get_phase() == WorldPhases.NOTICIA)
	_steps.check("cargar no autoguarda", not manager.has_slot(CAMPAIGN, AUTO))
	await _close(loaded)


func _visit(world: RegionWorld, poi: StringName) -> void:
	var point: Vector3 = world.get_discovery().get_definition(poi).position
	point.y = world.get_region().height_at(point.x, point.z) + 0.6
	world.get_player().global_position = point
	for _i: int in 6:
		await process_frame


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
