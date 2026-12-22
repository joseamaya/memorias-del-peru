extends SceneTree
## «La cuenta del almacén» (S01, F4 4.2.9): callar, avisar a Chanan, plantarse o
## no decir nada a tiempo. Cada final deja otro montón de costales, otra
## conversación y otro recuerdo, y sigue igual al cargar y en la guerra.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const CITY: StringName = &"s1_cusco"
const PRINCIPAL: StringName = &"npc_principal"
const FARMER: StringName = &"npc_agricultor"
const CHANAN: StringName = &"npc_curaca"
const STORE: Vector2 = Vector2(108.0, -92.0)
const MORNING: int = 540
const ALL_SACKS: int = 4
const DONE_BEFORE: Array[StringName] = [
	&"m01_etapa", &"m01_fin", &"m01_agua_pedido", &"m01_agua", &"m01_maiz_pedido", &"m01_maiz"
]
## Opción del principal: 0 plantarse, 1 callar, 2 ahora no.
const LATER: int = 2

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("store_account_check")
	await _play("plantarse", 0, WorldPhases.STORE_FULL, ALL_SACKS)
	await _play("callar", 1, WorldPhases.STORE_EMPTY, 0)
	await _play("avisar", LATER, WorldPhases.STORE_HALF, 2)
	await _check_silence()
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("STORE_ACCOUNT")
	quit(0 if ok else 1)


func _play(label: String, option: int, outcome: int, sacks: int) -> void:
	var world: RegionWorld = await _start()
	if world == null:
		return
	_steps.check("%s: el agricultor lo cuenta" % label, _said(world, FARMER) == StoreAccount.HINT)
	_steps.check("%s: almacén lleno" % label, _sacks(world) == ALL_SACKS)
	_check_he_counts(label, world)
	_talk(world, FARMER, 0)
	_steps.check("%s: encargo" % label, world.get_journal().has(StoreAccount.QUEST))
	_steps.check("%s: Chanan aún no lo sabe" % label, _chanan_choices(world) == 0)
	_talk(world, PRINCIPAL, option)
	if option == LATER:
		_steps.check("%s: sin decidir" % label, not _state().has_flag(WorldPhases.STORE_FLAG))
		_steps.check("%s: se le puede decir" % label, _chanan_choices(world) == 2)
		_talk(world, CHANAN, 0)
	await _settle()
	_steps.check("%s: decidido" % label, _state().get_flag(WorldPhases.STORE_FLAG) == outcome)
	_steps.check("%s: no se repite" % label, _chanan_choices(world) == 0)
	_steps.check("%s: otra charla" % label, _said(world, PRINCIPAL) != &"s01_almacen_principal")
	_steps.check("%s: nada sale aún" % label, _sacks(world) == ALL_SACKS)
	# El turno del agua también cambia lo que dice el agricultor: no lo pisa.
	_state().set_flag(&"s01_agua", 1)
	_steps.check("%s: manda el almacén" % label, _said(world, FARMER) == StoreAccount.HINT)
	_state().set_flag(WorldPhases.SISTER_FLAG, WorldPhases.SISTER_STAYS)
	await _settle()
	_check_after("%s, partida" % label, world, outcome, sacks)
	world = await _reload(label, world)
	if world == null:
		return
	_check_after("%s al cargar" % label, world, outcome, sacks)
	WorldPhases.advance_to(WorldPhases.GUERRA)
	await _settle()
	world = await _reload(label, world)
	if world == null:
		return
	_check_after("%s, guerra al cargar" % label, world, outcome, sacks)
	await _close(world)


## Con el encargo abierto, dejar que se vayan es callar. Sin haber sabido nada,
## el maíz se va igual y no queda recuerdo.
func _check_silence() -> void:
	for asked: bool in [true, false]:
		var label: String = "tarde" if asked else "sin enterarse"
		var world: RegionWorld = await _start()
		if world == null:
			return
		if asked:
			_talk(world, PRINCIPAL, LATER)
		_state().set_flag(WorldPhases.SISTER_FLAG, WorldPhases.SISTER_STAYS)
		await _settle()
		var empty: StringName = StoreAccount.TOLD_AFTER[WorldPhases.STORE_EMPTY]
		_steps.check("%s: almacén vacío" % label, _sacks(world) == 0)
		_steps.check("%s: lo cuenta" % label, _said(world, FARMER) == empty)
		_steps.check("%s: recuerdo" % label, world.get_journal().has(StoreAccount.MEMORY) == asked)
		_steps.check(
			"%s: nada abierto" % label,
			(
				world.get_journal().has(StoreAccount.QUEST) == asked
				and world.get_journal().is_done(StoreAccount.QUEST) == asked
			)
		)
		await _close(world)


## Por la mañana el principal está en el almacén, no en el Coricancha.
func _check_he_counts(label: String, world: RegionWorld) -> void:
	var city: Node3D = world.get_streamer().get_loaded_node(CITY)
	var store: Vector3 = city.to_global(Vector3(STORE.x, 0.0, STORE.y))
	var at: Vector3 = world.get_population().get_director().get_npc_position(PRINCIPAL)
	var away: float = Vector2(at.x - store.x, at.z - store.z).length()
	_steps.check("%s: el principal cuenta allí" % label, away < 5.0)


func _check_after(label: String, world: RegionWorld, outcome: int, sacks: int) -> void:
	_steps.check("%s: costales" % label, _sacks(world) == sacks)
	_steps.check("%s: el de la mañana" % label, _has_morning_sack(world) == (sacks > 0))
	var told: StringName = StoreAccount.TOLD_AFTER[outcome]
	_steps.check("%s: el agricultor" % label, _said(world, FARMER) == told)
	var journal: Journal = world.get_journal()
	_steps.check("%s: encargo cerrado" % label, journal.is_done(StoreAccount.QUEST))
	var title: String = String(journal.get_entry(StoreAccount.MEMORY).title_key)
	_steps.check("%s: recuerdo" % label, title.contains(StoreAccount.OUTCOMES[outcome]))


func _has_morning_sack(world: RegionWorld) -> bool:
	var spots: Node3D = world.get_session().get_mission().get_spots()
	return (spots.get_node(StoreAccount.MORNING_SACK) as Node3D).visible


func _sacks(world: RegionWorld) -> int:
	var city: Node3D = world.get_streamer().get_loaded_node(CITY)
	var props: Node = city.get_node_or_null(NodePath(PhaseController.PROPS_NODE))
	var count: int = 0
	if props != null:
		for prop: Node in props.get_children():
			count += 1 if String(prop.name).begins_with("costal_") else 0
	return count


func _said(world: RegionWorld, npc: StringName) -> StringName:
	return world.get_population().get_dialogue_id(npc)


## Opciones que ofrece Chanan al empezar a hablar.
func _chanan_choices(world: RegionWorld) -> int:
	var presenter: DialoguePresenter = world.get_dialogue()
	if not presenter.start(_said(world, CHANAN), null):
		return -1
	var count: int = presenter.runner.get_visible_choices().size()
	while presenter.is_active():
		if not presenter.runner.advance():
			presenter.runner.choose(count - 1)
	return count


func _start() -> RegionWorld:
	_clear()
	for flag: StringName in DONE_BEFORE:
		_state().set_flag(flag, 1)
	_state().set_phase(WorldPhases.NOTICIA)
	WorldClockService.instance().set_time(1, MORNING)
	return await _spawn()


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
