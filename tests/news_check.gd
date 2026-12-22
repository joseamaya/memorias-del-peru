extends SceneTree
## M02, «Lo que trae el camino» (F4 4.2.7): mensajero, rumores, mirador, fuegos y
## las dos decisiones. Cada una se juega entera, se guarda a medias y deja una
## calle distinta que sobrevive al cargar.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const NOON: int = 660
const NIGHT: int = 1290
const MIRADOR: Vector2 = Vector2(825.0, 325.0)
const RUMORS: Dictionary[StringName, StringName] = {
	&"npc_vecino_16": &"mercado",
	&"npc_vecino_02": &"plaza",
	&"npc_vecino_11": &"coricancha",
}
const LEAVERS: Array[StringName] = [
	&"npc_vecino_04", &"npc_vecino_07", &"npc_vecino_09", &"npc_vecino_12"
]
const GATHERED: Array[StringName] = [&"npc_vecino_06", &"npc_vecino_13", &"npc_vecino_15"]

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("news_check")
	await _play("barrio", 0, WorldPhases.NEWS_EVERYONE)
	await _play("callar", 1, WorldPhases.NEWS_CURACA_ONLY)
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("NEWS")
	quit(0 if ok else 1)


## Recorre la misión entera y elige la opción [param choice] de Chanan.
func _play(label: String, choice: int, told: int) -> void:
	_clear()
	WorldClockService.instance().set_time(1, NOON)
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	await _check_peace(label, world)
	await _check_messenger(label, world)
	await _check_rumors(label, world)
	world = await _reload(label, world)
	if world == null:
		return
	_steps.check("%s: se retoma en los rumores" % label, _mission(world).get_stage() == 2)
	await _check_lookout(label, world)
	await _check_first_night(label, world)
	_talk(world, &"npc_curaca", choice)
	await _settle()
	_steps.check("%s: decisión guardada" % label, _state().get_flag(&"m02_aviso") == told)
	_steps.check("%s: sigue La partida" % label, _mission(world).get_mission_id() == &"m03")
	_steps.check("%s: diario cerrado" % label, world.get_journal().is_done(&"m02_aviso"))
	await _check_street(label, world, told)
	world = await _reload(label, world)
	if world == null:
		return
	await _check_street("%s al cargar" % label, world, told)
	await _close(world)


## En la mañana corriente no hay mensajero, ni campamento, ni mirador.
func _check_peace(label: String, world: RegionWorld) -> void:
	_steps.check("%s: sin mensajero" % label, not _is_present(world, &"npc_mensajero"))
	_steps.check("%s: sin campamento" % label, not _overlook(world).is_camp_present())
	_steps.check("%s: mirador cerrado" % label, not world.get_discovery().discover(&"poi_31"))
	for flag: StringName in [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]:
		_state().set_flag(flag, 1)
	await _settle()


func _check_messenger(label: String, world: RegionWorld) -> void:
	_steps.check("%s: empieza M02" % label, _mission(world).get_mission_id() == &"m02")
	_steps.check("%s: noticia" % label, _state().get_phase() == WorldPhases.NOTICIA)
	_steps.check("%s: llega el mensajero" % label, _is_present(world, &"npc_mensajero"))
	_steps.check("%s: hay campamento" % label, _overlook(world).is_camp_present())
	_talk(world, &"npc_curaca", 0)
	_steps.check("%s: Chanan no lo da por oído" % label, _mission(world).get_stage() == 1)
	_talk(world, &"npc_mensajero", 0)
	await _settle()
	_steps.check("%s: a escuchar" % label, _mission(world).get_stage() == 2)


## Cada rumor se oye donde dice el diario, hablando con alguien que ya estaba.
func _check_rumors(label: String, world: RegionWorld) -> void:
	var director: NpcDirector = world.get_population().get_director()
	for npc: StringName in RUMORS:
		var place: StringName = RUMORS[npc]
		_steps.check("%s: %s en su sitio" % [label, place], director.get_anchor(npc) == place)
		_go_near(world, director.get_npc_position(npc))
		await _settle()
		_steps.check("%s: se le puede hablar en %s" % [label, place], _can_talk(world, npc))
		_talk(world, npc, 0)
		_steps.check(
			"%s: rumor de %s" % [label, place], _state().has_flag(StringName("m02_rumor_" + place))
		)
	for minute: int in [420, 900, NIGHT, NOON]:
		WorldClockService.instance().set_time(1, minute)
		await _settle()
		for npc: StringName in RUMORS:
			var stays: bool = director.get_anchor(npc) == RUMORS[npc]
			_steps.check("%s: %s sigue allí a %d" % [label, npc, minute], stays)
	_steps.check("%s: falta verlo" % label, _mission(world).get_stage() == 2)


func _check_lookout(label: String, world: RegionWorld) -> void:
	_steps.check("%s: rumores recordados" % label, _state().has_flag(&"m02_rumor_plaza"))
	_go_near(world, Vector3(MIRADOR.x, 0.0, MIRADOR.y))
	for _i: int in 60:
		await process_frame
		if _state().has_flag(&"m02_mirador"):
			break
	_steps.check("%s: visto con sus ojos" % label, _mission(world).get_stage() == 3)
	var camp: CampWatch = world.get_session().get_camp_watch()
	_steps.check("%s: de día no arden" % label, not camp.is_burning())


func _check_first_night(label: String, world: RegionWorld) -> void:
	var home: Vector2 = CuscoBlockout.ARRABAL_CENTER
	var city: Node3D = world.get_streamer().get_loaded_node(&"s1_cusco")
	_go_near(world, city.to_global(Vector3(home.x, 0.0, home.y)))
	WorldClockService.instance().set_time(1, NIGHT)
	await _settle()
	_steps.check("%s: fuegos" % label, world.get_session().get_camp_watch().is_burning())
	_steps.check("%s: se avisa una vez" % label, _state().has_flag(&"m02_fuegos"))
	WorldClockService.instance().set_time(2, NOON)
	await _settle()


func _check_street(label: String, world: RegionWorld, told: int) -> void:
	await _settle()
	var director: NpcDirector = world.get_population().get_director()
	var everyone: bool = told == WorldPhases.NEWS_EVERYONE
	for npc: StringName in LEAVERS:
		_steps.check("%s: %s" % [label, npc], _is_present(world, npc) != everyone)
	for npc: StringName in GATHERED:
		var here: bool = director.get_anchor(npc) == &"arrabal"
		_steps.check("%s: %s en el arrabal" % [label, npc], here == everyone)
	var barks: BarkCatalog = load(CityPopulation.BARKS_PATH) as BarkCatalog
	var line: String = String(barks.find_set(&"converse", director.world_conditions).lines[0])
	var expected: String = "AVISADOS" if everyone else "CALLADOS"
	_steps.check("%s: de qué se habla" % label, line.contains(expected))


## Presente = el director lo pone en la calle cuando el jugador está al lado.
func _is_present(world: RegionWorld, npc: StringName) -> bool:
	var director: NpcDirector = world.get_population().get_director()
	_go_near(world, director.get_npc_position(npc))
	director.update_lod()
	return _actor(world, npc) != null


func _can_talk(world: RegionWorld, npc: StringName) -> bool:
	var actor: NpcSimActor = _actor(world, npc)
	var talk: NpcInteractable = null
	if actor != null:
		talk = actor.get_node_or_null(^"Talk") as NpcInteractable
	return talk != null and talk.is_available()


## Conversa con la opción indicada en la primera pregunta y la única después.
func _talk(world: RegionWorld, npc: StringName, choice: int) -> void:
	var presenter: DialoguePresenter = world.get_dialogue()
	var id: StringName = world.get_population().get_dialogue_id(npc)
	_steps.check("conversación %s" % id, presenter.start(id, null))
	for _i: int in 12:
		if not presenter.is_active():
			return
		if not presenter.runner.advance():
			presenter.runner.choose(choice)
	_steps.check("%s termina" % id, false)


func _go_near(world: RegionWorld, point: Vector3) -> void:
	var at: Vector3 = point + Vector3(1.5, 0.0, 1.5)
	at.y = world.get_region().height_at(at.x, at.z) + 0.4
	world.get_player().global_position = at


func _actor(world: RegionWorld, npc: StringName) -> NpcSimActor:
	for child: Node in world.get_population().get_director().get_children():
		var actor: NpcSimActor = child as NpcSimActor
		if actor != null and actor.id == npc and not actor.is_queued_for_deletion():
			return actor
	return null


func _overlook(world: RegionWorld) -> CarmencaOverlook:
	var sector: Node3D = world.get_streamer().get_loaded_node(&"s2_afueras")
	return sector.get_node(^"CarmencaOverlook") as CarmencaOverlook


func _mission(world: RegionWorld) -> MissionController:
	return world.get_session().get_mission()


func _state() -> WorldStateService:
	return WorldStateService.instance()


func _settle() -> void:
	for _i: int in 20:
		await process_frame


func _reload(label: String, world: RegionWorld) -> RegionWorld:
	_steps.check("%s: se guarda" % label, world.get_session().save_auto())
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
		var ready: bool = world.get_population() != null and world.get_population().is_built()
		if ready and world.get_streamer().get_loaded_node(&"s2_afueras") != null:
			await _settle()
			return world
	_steps.check("mundo listo", false)
	return null


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
