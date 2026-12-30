extends SceneTree
## M03, «La partida» (F4 4.2.8), una vez por decisión: la madre lo pregunta, la
## hermana se va o se queda, la casa y la calle cambian, y todo sigue igual al
## cargar en la noticia y ya en la guerra.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const CITY: StringName = &"s1_cusco"
const MOTHER: StringName = &"npc_madre"
const SISTER: StringName = &"npc_hermana"
const NIGHT: int = 1300
const LEAVERS: Array[StringName] = [&"npc_principal", &"npc_vecino_05", &"npc_vecino_10"]
const DONE_BEFORE: Array[StringName] = [&"m01_etapa", &"m01_fin", &"m02_etapa"]
const PROPS_PER_HOUSE: int = 2

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("departure_check")
	await _play("se va", WorldPhases.SISTER_GONE, WorldPhases.NEWS_EVERYONE, 6)
	await _play("se queda", WorldPhases.SISTER_STAYS, WorldPhases.NEWS_CURACA_ONLY, 4)
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("DEPARTURE")
	quit(0 if ok else 1)


## [param told] es lo decidido en M02: de ello depende cuántas casas se cierran.
func _play(label: String, choice: int, told: int, closed: int) -> void:
	_clear()
	for flag: StringName in DONE_BEFORE:
		_state().set_flag(flag, 1)
	_state().set_flag(&"m02_fin", 1)
	_state().set_flag(WorldPhases.NEWS_FLAG, told)
	_state().set_phase(WorldPhases.NOTICIA)
	WorldClockService.instance().set_time(1, NIGHT)
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	await _check_question(label, world)
	await _check_decision(label, world, choice)
	await _check_after(label, world, choice, closed)
	world = await _reload(label, world)
	if world == null:
		return
	_steps.check("%s: al cargar no vuelve a salir nadie" % label, _farewell(world) == null)
	await _check_after("%s al cargar" % label, world, choice, closed)
	_talk(world, &"npc_curaca", 0)
	await _settle()
	_steps.check("%s: se abre la guerra" % label, _state().get_phase() == WorldPhases.GUERRA)
	_steps.check("%s: empieza la víspera" % label, _mission(world).get_mission_id() == &"m04")
	await _check_after("%s en la guerra" % label, world, choice, closed)
	world = await _reload(label, world)
	if world == null:
		return
	await _check_after("%s, guerra al cargar" % label, world, choice, closed)
	await _close(world)


## Nadie decide por el jugador: puede dejarlo para mañana y le siguen esperando.
func _check_question(label: String, world: RegionWorld) -> void:
	_steps.check("%s: empieza M03" % label, _mission(world).get_mission_id() == &"m03")
	_steps.check("%s: casas abiertas" % label, _closed_houses(world) == 0)
	_talk(world, SISTER, 0)
	_talk(world, MOTHER, 2)
	_steps.check("%s: se puede pensar" % label, not _state().has_flag(WorldPhases.SISTER_FLAG))
	WorldClockService.instance().set_time(2, NIGHT)
	await _settle()
	var asked: StringName = world.get_population().get_dialogue_id(MOTHER)
	_steps.check("%s: al día siguiente sigue la pregunta" % label, asked == &"m03_madre")
	_talk(world, &"npc_curaca", 0)
	_steps.check("%s: Chanan espera" % label, _mission(world).get_stage() == 1)


## Decide dentro de casa: la hermana no se esfuma delante del jugador.
func _check_decision(label: String, world: RegionWorld, choice: int) -> void:
	await _enter_home(world)
	_steps.check("%s: las dos en casa" % label, _residents(world) == [MOTHER, SISTER])
	_talk(world, MOTHER, choice - 1)
	await _settle()
	_steps.check("%s: decidido" % label, _state().get_flag(WorldPhases.SISTER_FLAG) == choice)
	_steps.check("%s: dentro no cambia nada" % label, _residents(world) == [MOTHER, SISTER])
	_steps.check("%s: aún no sale nadie" % label, _farewell(world) == null)
	world.get_interiors().exit()
	await _settle()
	var walkers: int = _farewell(world).get_walker_count() if _farewell(world) != null else 0
	var expected: int = 4 if choice == WorldPhases.SISTER_GONE else 3
	_steps.check("%s: se ve marchar a los parientes" % label, walkers == expected)
	_steps.check("%s: ahora, Chanan" % label, _mission(world).get_stage() == 2)


func _check_after(label: String, world: RegionWorld, choice: int, closed: int) -> void:
	await _enter_home(world)
	var gone: bool = choice == WorldPhases.SISTER_GONE
	var expected: Array[StringName] = [MOTHER]
	if not gone:
		expected.append(SISTER)
	_steps.check("%s: quién hay en casa" % label, _residents(world) == expected)
	var mat: MeshInstance3D = world.get_interiors().get_room().get_node(^"SisterMat")
	var rolled: bool = mat.mesh.resource_path.contains(FamilyHome.MAT_ROLLED)
	_steps.check("%s: su manta" % label, rolled == gone)
	world.get_interiors().exit()
	await _settle()
	var said: String = String(world.get_population().get_dialogue_id(MOTHER))
	_steps.check("%s: de qué habla la madre" % label, said.contains("sola") == gone)
	_steps.check("%s: casas cerradas" % label, _closed_houses(world) == closed)
	var director: NpcDirector = world.get_population().get_director()
	for npc: StringName in LEAVERS:
		_go_near(world, director.get_npc_position(npc))
		director.update_lod()
		_steps.check("%s: %s se fue" % [label, npc], not director.has_node(NodePath(npc)))


func _closed_houses(world: RegionWorld) -> int:
	var city: Node3D = world.get_streamer().get_loaded_node(CITY)
	var props: Node = city.get_node_or_null(NodePath(PhaseController.PROPS_NODE))
	var count: int = 0
	if props != null:
		for prop: Node in props.get_children():
			count += 1 if String(prop.name).begins_with("casa_") else 0
	return floori(float(count) / PROPS_PER_HOUSE)


func _enter_home(world: RegionWorld) -> void:
	var city: CuscoBlockout = world.get_streamer().get_loaded_node(CITY) as CuscoBlockout
	var door: InteriorDoor = city.get_interior_doors()[0]
	world.get_player().global_position = door.global_position + Vector3(0.0, 1.0, 2.4)
	await _settle()
	world.get_population().get_director().teleport_to_goal()
	await _settle()
	world.get_interiors().enter(door)
	await _settle()


func _residents(world: RegionWorld) -> Array[StringName]:
	var ids: Array[StringName] = []
	for node: Node in world.get_interiors().get_room().get_children():
		if node is NpcSimActor:
			ids.append((node as NpcSimActor).id)
	return ids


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


func _farewell(world: RegionWorld) -> DepartureColumn:
	var home: FamilyHome = world.get_session().get_node(^"FamilyHome") as FamilyHome
	return home.get_farewell()


func _mission(world: RegionWorld) -> MissionController:
	return world.get_session().get_mission()


func _state() -> WorldStateService:
	return WorldStateService.instance()


func _settle() -> void:
	for _i: int in 10:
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
		if world.get_population() != null and world.get_population().is_built():
			await _settle()
			return world
	_steps.check("mundo listo", false)
	return null


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
