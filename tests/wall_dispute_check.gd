extends SceneTree
## «La pirca entre dos casas» (S01, F4 4.2.9): se levanta una vez de cada lado y
## otra cuando ya se fue el vecino. El primer trazo descarta el otro; el muro, lo
## que dicen y la casa cerrada siguen igual al cargar y en la guerra.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const CITY: StringName = &"s1_cusco"
const HER: StringName = &"npc_vecina_pirca"
const HIM: StringName = &"npc_vecino_pirca"
const WEST: StringName = &"pirca_ayllu_oeste"
const EAST: StringName = &"pirca_ayllu_este"
const NIGHT: int = 1300
const MORNING: int = 540
const DONE_BEFORE: Array[StringName] = [&"m01_etapa", &"m01_fin", &"m01_pirca", &"m02_etapa"]

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("wall_dispute_check")
	await _play("oeste", WEST, EAST, WorldPhases.WALL_WEST, HER)
	await _play("este", EAST, WEST, WorldPhases.WALL_EAST, HIM)
	await _check_too_late()
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("WALL_DISPUTE")
	quit(0 if ok else 1)


## [param asked_to] es a quién se le acepta el encargo: sirven los dos.
func _play(
	label: String, line: StringName, other: StringName, value: int, asked_to: StringName
) -> void:
	var world: RegionWorld = await _start()
	if world == null:
		return
	_steps.check("%s: sin encargo no se toca" % label, not _point(world, line).is_available())
	_talk(world, HIM if asked_to == HER else HER, 1)
	_steps.check("%s: se puede decir que no" % label, not _point(world, line).is_available())
	_talk(world, asked_to, 0)
	var journal: Journal = world.get_journal()
	_steps.check("%s: encargo en el diario" % label, journal.has(WallDispute.QUEST))
	var both: bool = _point(world, line).is_available() and _point(world, other).is_available()
	_steps.check("%s: los dos trazos valen" % label, both)
	_point(world, line).interact(world.get_player())
	_steps.check("%s: la piedra decide" % label, not _point(world, other).is_available())
	_steps.check("%s: el otro montón se gasta" % label, not _rubble(world, other).visible)
	world = await _reload(label, world)
	if world == null:
		return
	_steps.check("%s: a medias al cargar" % label, _shown(world, line) == 1)
	_steps.check("%s: el otro sigue descartado" % label, not _point(world, other).is_available())
	_steps.check("%s: el montón no vuelve" % label, not _rubble(world, other).visible)
	for _i: int in 2:
		_point(world, line).interact(world.get_player())
	await _settle()
	_steps.check("%s: decidido" % label, _state().get_flag(WorldPhases.WALL_FLAG) == value)
	_check_told(label, world, value)
	world = await _reload(label, world)
	if world == null:
		return
	_check_told("%s al cargar" % label, world, value)
	_check_wall("%s al cargar" % label, world, line, other)
	_state().set_flag(WorldPhases.SISTER_FLAG, WorldPhases.SISTER_STAYS)
	await _settle()
	await _check_left("%s, partida" % label, world, value)
	WorldPhases.advance_to(WorldPhases.GUERRA)
	await _settle()
	world = await _reload(label, world)
	if world == null:
		return
	await _check_left("%s, guerra al cargar" % label, world, value)
	_check_wall("%s, guerra al cargar" % label, world, line, other)
	await _close(world)


## Quien no lo aceptó a tiempo todavía puede levantarlo: ella sigue allí.
func _check_too_late() -> void:
	var world: RegionWorld = await _start()
	if world == null:
		return
	await _check_inside(world)
	_state().set_flag(WorldPhases.SISTER_FLAG, WorldPhases.SISTER_STAYS)
	await _settle()
	await _check_left("tarde", world, 0)
	_talk(world, HER, 0)
	_steps.check("tarde: aún se puede", _point(world, WEST).is_available())
	for _i: int in 3:
		_point(world, WEST).interact(world.get_player())
	await _settle()
	await _check_left("tarde, hecho", world, WorldPhases.WALL_WEST)
	await _close(world)


## De noche ella está dentro de la casa de POI-21.
func _check_inside(world: RegionWorld) -> void:
	var city: CuscoBlockout = world.get_streamer().get_loaded_node(CITY) as CuscoBlockout
	var door: InteriorDoor = city.get_interior_doors()[3]
	WorldClockService.instance().set_time(1, NIGHT)
	world.get_player().global_position = door.global_position + Vector3(0.0, 1.0, 2.4)
	await _settle()
	world.get_population().get_director().teleport_to_goal()
	await _settle()
	world.get_interiors().enter(door)
	await _settle()
	_steps.check("de noche, en su casa", _residents(world) == [HER])
	world.get_interiors().exit()
	WorldClockService.instance().set_time(2, MORNING)
	await _settle()


func _check_told(label: String, world: RegionWorld, value: int) -> void:
	var west: bool = value == WorldPhases.WALL_WEST
	var her: String = String(world.get_population().get_dialogue_id(HER))
	var him: String = String(world.get_population().get_dialogue_id(HIM))
	_steps.check("%s: ella" % label, her.ends_with("pierde" if west else "gana"))
	_steps.check("%s: él" % label, him.ends_with("gana" if west else "pierde"))
	var journal: Journal = world.get_journal()
	_steps.check("%s: encargo cerrado" % label, journal.is_done(WallDispute.QUEST))
	var title: String = String(journal.get_entry(WallDispute.MEMORY).title_key)
	_steps.check("%s: recuerdo" % label, title.contains("OESTE") == west)


func _check_wall(label: String, world: RegionWorld, line: StringName, other: StringName) -> void:
	_steps.check("%s: en pie" % label, _shown(world, line) == 3)
	_steps.check("%s: uno solo" % label, _shown(world, other) == 0)
	_steps.check("%s: no se rehace" % label, not _point(world, other).is_available())


## El vecino se va siempre en M03; su casa queda cerrada y ella habla de él.
func _check_left(label: String, world: RegionWorld, value: int) -> void:
	var expected: Dictionary[int, StringName] = {
		0: &"s01_pirca_sola", 1: &"s01_pirca_sola_pierde", 2: &"s01_pirca_sola_gana"
	}
	var said: StringName = world.get_population().get_dialogue_id(HER)
	_steps.check("%s: ella se queda sola" % label, said == expected[value])
	var director: NpcDirector = world.get_population().get_director()
	var at: Vector3 = director.get_npc_position(HIM) + Vector3(1.5, 0.0, 1.5)
	at.y = world.get_region().height_at(at.x, at.z) + 0.4
	world.get_player().global_position = at
	await _settle()
	director.update_lod()
	_steps.check("%s: él se fue" % label, not director.has_node(NodePath(HIM)))
	_steps.check("%s: ella está" % label, director.has_node(NodePath(HER)))
	var city: Node3D = world.get_streamer().get_loaded_node(CITY)
	var props: Node = city.get_node_or_null(NodePath(PhaseController.PROPS_NODE))
	var closed: bool = props != null and props.has_node(^"casa_ayllu_tapia")
	_steps.check("%s: casa cerrada" % label, closed)


func _start() -> RegionWorld:
	_clear()
	for flag: StringName in DONE_BEFORE:
		_state().set_flag(flag, 1)
	_state().set_phase(WorldPhases.NOTICIA)
	WorldClockService.instance().set_time(1, MORNING)
	return await _spawn()


func _point(world: RegionWorld, id: StringName) -> WallRepairPoint:
	return world.get_session().get_wall_repairs().get_point(id)


func _shown(world: RegionWorld, id: StringName) -> int:
	return world.get_session().get_wall_repairs().get_shown_courses(id)


func _rubble(world: RegionWorld, id: StringName) -> Node3D:
	return _point(world, id).highlight_target as Node3D


func _residents(world: RegionWorld) -> Array[StringName]:
	var ids: Array[StringName] = []
	for node: Node in world.get_interiors().get_room().get_children():
		if node is NpcSimActor:
			ids.append((node as NpcSimActor).id)
	return ids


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
