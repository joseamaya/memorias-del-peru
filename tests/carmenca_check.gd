extends SceneTree
## La batalla de Carmenca de principio a fin (F4 4.3.5): empieza al salir por la
## entrada del oeste, sus momentos se encadenan, caer repite el momento, el foso
## actúa y la victoria se guarda. Los chancas se derriban por código; pelear de
## verdad lo comprueba `carmenca_line_check`.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 600
const CAMP: Vector3 = CarmencaBattle.CAMP
const PIT_WORK: StringName = &"defensa_1"
const OUTSIDE_GATE: Vector3 = Vector3(1024.0, 0.0, 311.0)

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null
var _battle: CarmencaBattle = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_check")
	_clear_all()
	_steps.check("mundo listo", await _open_world())
	if _steps.is_ok():
		await _reach_mission()
		await _check_start()
		await _check_pit_and_defeat()
		await _check_first_moment()
		await _check_entry()
		await _check_slope()
		await _check_reload()
	print("CARMENCA fin=", _battle != null and _battle.is_finished())
	if _world != null:
		_world.queue_free()
	_clear_all()
	await process_frame
	await process_frame
	var ok: bool = _steps.is_ok()
	_steps.report("CARMENCA")
	quit(0 if ok else 1)


func _reach_mission() -> void:
	var state: WorldStateService = WorldStateService.instance()
	for flag: StringName in [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]:
		state.set_flag(flag, 1)
	MissionSkip.finish_news()
	MissionSkip.decide_sister()
	await _seconds(0.2)
	state.set_flag(&"m01_queda", 1)
	await _seconds(0.2)
	_steps.check("empieza la víspera", state.get_flag(&"m04_etapa") == 1)
	state.set_flag(&"s01_manta", 1)


## Ni abrir el foso ni estar en el campamento empiezan la batalla.
func _check_start() -> void:
	var works: DefenseWorks = _world.get_session().get_defense_works()
	_place(DefenseWorks.ENTRIES.find(&"oeste").get_pit_position() + Vector3(-2.0, 0.0, 0.0))
	works.get_spot(PIT_WORK).interact(_world.get_player())
	await _seconds(0.5)
	_steps.check("foso construido", works.is_built(PIT_WORK))
	WorldStateService.instance().set_change(&"defensa_3", 1)
	_steps.check("abrir el foso no empieza la batalla", not _battle.is_active())
	_place(OUTSIDE_GATE)
	await _seconds(0.5)
	_steps.check("la víspera no se pelea", not _battle.is_active())
	_place(Vector3(1075.0, 0.0, 300.0))
	MissionSkip.sleep_eve()
	await _seconds(0.2)
	_steps.check("diario con Carmenca", _world.get_journal().has(&"m05_carmenca"))
	_place(CAMP + Vector3(20.0, 0.0, 0.0))
	await _seconds(0.5)
	_steps.check("en el campamento no empieza", not _battle.is_active())
	_place(OUTSIDE_GATE)
	_steps.check("empieza al salir por el oeste", await _until(_battle.is_active, 3.0))
	var combat: PlayerCombat = _world.get_player_combat()
	_steps.check("jugador armado", combat.is_armed())
	_steps.check("manta reduce el daño", is_equal_approx(combat.get_damage_scale(), 0.85))
	_steps.check("honda inicial", combat.loadout.is_ranged())
	_steps.check("aviso de teclas", _world.get_player_hud().is_showing_hint())
	_steps.check("seis vecinos", _battle.get_ally_count() == BattleLine.COUNT)
	_steps.check("primer grupo", _battle.get_enemy_count() == _group(0).count)


## Dos caen al foso; al caer el jugador, el momento se repite desde el principio.
func _check_pit_and_defeat() -> void:
	_place(Vector3(1075.0, 0.0, 300.0))
	var combat: PlayerCombat = _world.get_player_combat()
	combat.character.max_health = 100000.0
	combat.character.health = 100000.0
	var pit: Vector3 = DefenseWorks.ENTRIES.find(&"oeste").get_pit_position()
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		# Se los acerca al paso para no esperar toda la bajada.
		_drop(node as ChancaWarrior, Vector3(1002.0, 0.0, 291.0))
	var fell: Callable = func() -> bool:
		return get_nodes_in_group(&"chanca_warrior").any(
			func(node: ChancaWarrior) -> bool:
				return (
					node.is_dead() and CampAvoidance.flat_distance(node.global_position, pit) < 1.5
				)
		)
	_steps.check("alguien cae al foso", await _until(fell, 12.0))
	combat.take_damage(1000000.0)
	await _seconds(0.2)
	_steps.check("vivo tras la derrota", not combat.is_dead())
	var respawn: Vector2 = _battle.get_moment().respawn
	var at: Vector3 = _world.get_player().global_position
	_steps.check("vuelve a la línea", Vector2(at.x, at.z).distance_to(respawn) < 2.0)
	_steps.check("sigue el mismo momento", _battle.get_moment_index() == 0)
	var again: Callable = func() -> bool: return _battle.get_enemy_count() == _group(0).count
	_steps.check("el momento se repite entero", await _until(again, 6.0))
	_steps.check("seis vecinos otra vez", _battle.get_standing_allies() == BattleLine.COUNT)


func _check_first_moment() -> void:
	var first: ChancaWarrior = get_first_node_in_group(&"chanca_warrior") as ChancaWarrior
	first.take_damage(500.0)
	await _seconds(2.0)
	_steps.check("el chanca caído se libera", not is_instance_valid(first))
	_fell_all()
	var second: Callable = func() -> bool: return _battle.get_group_count() == 2
	_steps.check("llega el segundo grupo", await _until(second, 8.0))
	_steps.check("tamaño del segundo grupo", _battle.get_enemy_count() == _group(1).count)
	_fell_all()
	var next: Callable = func() -> bool:
		return _battle.get_moment_index() == 1 and _battle.get_state() == CarmencaBattle.State.FIGHT
	var rest: Callable = func() -> bool: return _battle.get_tasks().is_open()
	_steps.check("hay un respiro", await _until(rest, 4.0))
	var pit: ChangeInteractable = _world.get_session().get_defense_works().get_spot(&"defensa_4")
	_steps.check("en la pausa ya no se cava", not pit.is_available())
	_battle.get_tasks().close()
	_steps.check("cede otra entrada", await _until(next, 10.0))


## Con el foso del noroeste hecho cede la del noreste, y caer no la cambia.
func _check_entry() -> void:
	_steps.check("cede la peor preparada", _battle.get_moment().entry == &"noreste")
	WorldStateService.instance().set_change(&"defensa_4", 1)
	_world.get_player_combat().take_damage(1000000.0)
	var again: Callable = func() -> bool: return _battle.get_enemy_count() == _group(0).count
	_steps.check("caer repite la entrada", await _until(again, 6.0))
	_steps.check("en el mismo sitio", _battle.get_moment().entry == &"noreste")
	_fell_all()
	var second: Callable = func() -> bool: return _battle.get_group_count() == 2
	_steps.check("llega el segundo grupo a la entrada", await _until(second, 8.0))
	var back: Vector2 = _battle.get_moment().fall_back
	# Sin tapar el oeste, dos se quedan allí de guardia: el resto es quien retrocede.
	var line: BattleLine = _battle.get_line()
	var going: int = line.count() - line.count_guards()
	_steps.check("dos guardan el oeste", line.count_guards() == 2)
	var inside: Callable = func() -> bool:
		var near: Callable = func(one: AlliedWarrior) -> bool:
			return Vector2(one.global_position.x, one.global_position.z).distance_to(back) < 9.0
		return get_nodes_in_group(&"allied_warrior").filter(near).size() == going
	_steps.check("los vecinos retroceden", await _until(inside, 12.0))
	_fell_all()
	var slope: Callable = func() -> bool:
		return _battle.get_moment_index() == 2 and _battle.get_state() == CarmencaBattle.State.FIGHT
	_steps.check("empieza la cuesta", await _until(slope, 10.0))


## La cuesta: esperan, caer la repite, y acaba en el campamento vacío.
func _check_slope() -> void:
	var combat: PlayerCombat = _world.get_player_combat()
	_place(Vector3(1020.0, 0.0, 306.0))
	await _seconds(0.5)
	_steps.check("esperan en la cuesta", _waiting() > 0)
	combat.take_damage(1000000.0)
	await _seconds(0.2)
	_steps.check("caer repite la cuesta", _battle.get_moment_index() == 2)
	var back: Callable = func() -> bool: return _battle.get_group_count() >= 2
	_steps.check("vuelven a esperar", await _until(back, 8.0))
	_place(Vector3(_group(0).at.x + 14.0, 0.0, _group(0).at.y))
	var awake: Callable = func() -> bool: return _waiting() < _battle.get_enemy_count()
	_steps.check("despiertan al acercarse", await _until(awake, 3.0))
	for _turn: int in 3:
		_fell_all()
		await _seconds(2.5)
	_steps.check("nadie más en la cuesta", _battle.get_enemy_count() == 0)
	_steps.check("sin victoria antes de llegar", not _battle.is_finished())
	combat.character.max_health = 120.0
	combat.character.health = 40.0
	_place(CAMP + Vector3(9.0, 0.0, 4.0))
	_steps.check("acaba en el campamento", await _until(_battle.is_finished, 4.0))
	_steps.check("bandera de victoria", WorldStateService.instance().has_flag(&"m01_victoria"))
	_check_marks()
	_steps.check("diario cerrado", _world.get_journal().is_done(&"m05_carmenca"))
	_steps.check("desarmado", not combat.is_armed())
	_steps.check("curado", is_equal_approx(combat.get_health(), 120.0))
	var overlook: Node = _world.get_streamer().get_loaded_node(&"s2_afueras").get_node_or_null(
		"CarmencaOverlook"
	)
	var center: Vector3 = (overlook as CarmencaOverlook).camp_center()
	_steps.check("el final es el campamento", CampAvoidance.flat_distance(center, CAMP) < 0.5)


## Se peleó en el oeste y en el noreste: esos fosos ceden. En el sur no había.
func _check_marks() -> void:
	var state: WorldStateService = WorldStateService.instance()
	_steps.check("foso del oeste, hundido", state.get_change(PIT_WORK) == DefenseWorks.SUNK)
	_steps.check("el del noreste, también", state.get_change(&"defensa_4") == DefenseWorks.SUNK)
	_steps.check("el del noroeste, entero", state.get_change(&"defensa_3") == 1)
	_steps.check("heridos contados", state.get_flag(Aftermath.WOUNDED_FLAG) in [2, 3])


func _check_reload() -> void:
	_steps.check("guardado tras ganar", _world.get_session().save_auto())
	_world.queue_free()
	await process_frame
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	_steps.check("carga pedida", manager.request_load(CAMPAIGN, SaveManagerService.AUTO_SLOT))
	_steps.check("mundo recargado", await _open_world())
	_steps.check("victoria conservada", _battle.is_finished())
	_steps.check("diario conservado", _world.get_journal().is_done(&"m05_carmenca"))
	_place(OUTSIDE_GATE)
	await _seconds(0.5)
	_steps.check("no se repite", _battle.is_finished())


func _group(index: int) -> BattleGroup:
	return _battle.get_moment().groups[index]


func _waiting() -> int:
	return (
		get_nodes_in_group(&"chanca_warrior")
		. filter(func(one: ChancaWarrior) -> bool: return one.is_fighting() and one.is_waiting())
		. size()
	)


func _fell_all() -> void:
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		(node as ChancaWarrior).take_damage(500.0)


func _place(flat: Vector3) -> void:
	var height: float = _world.get_region().height_at(flat.x, flat.z)
	_world.place_player(Vector3(flat.x, height + 0.3, flat.z), PI * 0.5)


func _drop(warrior: ChancaWarrior, flat: Vector3) -> void:
	var height: float = _world.get_region().height_at(flat.x, flat.z)
	warrior.global_position = Vector3(flat.x, height + 0.1, flat.z)


func _open_world() -> bool:
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = _world.get_population()
		if population != null and population.is_built() and _world.get_session() != null:
			_battle = _world.get_session().get_battle()
			return _battle != null
	return false


func _clear_all() -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	for slot: String in manager.list_slots(CAMPAIGN):
		manager.delete_slot(CAMPAIGN, StringName(slot))


func _until(condition: Callable, seconds: float) -> bool:
	var frames: int = int(seconds * float(Engine.physics_ticks_per_second))
	for _frame: int in frames:
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _seconds(seconds: float) -> void:
	await create_timer(seconds).timeout
