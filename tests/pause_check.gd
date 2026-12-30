extends SceneTree
## La pausa entre la bajada y la entrada que cede (F4 4.3.6): cada pareja de
## tareas se nota en el momento siguiente, no hacer nada también, y caer no
## devuelve lo que no se hizo.
##
##   -- 0 | 1 | 2 | 3     juega solo uno de los casos

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
const WOUNDED: int = 2
const STONES_LEFT: int = 3
const T: Dictionary = PauseTasks.Task
const CASES: Array[Array] = [
	[PauseTasks.Task.WALL, PauseTasks.Task.STONES],
	[PauseTasks.Task.WALL, PauseTasks.Task.WOUNDED],
	[PauseTasks.Task.STONES, PauseTasks.Task.WOUNDED],
	[],
]
const SAFE: Vector3 = Vector3(1070.0, 0.0, 308.0)

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null
var _battle: CarmencaBattle = null
var _paths: BattlePaths = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("pause_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	_paths = BattlePaths.new(_world)
	_steps.check("mundo listo", await _wait_ready())
	if _steps.is_ok():
		var cases: PackedStringArray = OS.get_cmdline_user_args()
		for index: int in CASES.size():
			if cases.is_empty() or cases.has(str(index)):
				var tasks: Array[PauseTasks.Task] = []
				tasks.assign(CASES[index])
				await _play(tasks)
	_world.queue_free()
	WorldStateService.instance().clear()
	await process_frame
	await process_frame
	var ok: bool = _steps.is_ok()
	_steps.report("PAUSE")
	quit(0 if ok else 1)


## Juega la bajada por código, hace [param tasks] y mira el momento siguiente.
func _play(tasks: Array[PauseTasks.Task]) -> void:
	var title: String = " y ".join(tasks.map(func(one: int) -> String: return T.find_key(one)))
	title = title if title != "" else "nada"
	await _reset()
	await _reach_pause()
	var menu: PauseTasks = _battle.get_tasks()
	_steps.check("%s: empieza la pausa" % title, menu.is_open())
	_steps.check("%s: nadie se cura solo" % title, _battle.get_line().get_wounded().size() == 2)
	for task: PauseTasks.Task in tasks:
		await _do(task, title)
	if tasks.is_empty():
		menu.advance(_battle.PLAN.moments[0].pause.limit_seconds)
	_steps.check("%s: se acaba el tiempo" % title, await _until(_is_closed, 3.0))
	_steps.check("%s: no queda nada que usar" % title, menu.get_points().is_empty())
	_steps.check("%s: llaman desde la otra entrada" % title, await _until(_is_fighting, 6.0))
	_check_effects(tasks, title)
	# Caer repite el momento con lo mismo: ni se pierde ni se gana nada.
	_world.get_player_combat().loadout.set_ammo(0)
	_world.get_player_combat().take_damage(1000000.0)
	await _seconds(0.3)
	_steps.check("%s: se repite" % title, await _until(_is_fighting, 6.0))
	_check_effects(tasks, title + ", al repetir")


func _check_effects(tasks: Array[PauseTasks.Task], title: String) -> void:
	var line: BattleLine = _battle.get_line()
	var pause: BattlePause = _battle.PLAN.moments[0].pause
	var able: int = BattleLine.COUNT
	if not tasks.has(PauseTasks.Task.WOUNDED):
		able -= WOUNDED
	var guards: int = 0
	if not tasks.has(PauseTasks.Task.WALL):
		guards = mini(pause.guards, able - pause.min_allies)
	_steps.check("%s: guardias" % title, line.count_guards() == guards)
	_steps.check("%s: vecinos que van" % title, line.count_standing() == able - guards)
	var has_stones: bool = tasks.has(PauseTasks.Task.STONES)
	_steps.check(
		"%s: hondas" % title, line.count_slingers() == (pause.slingers if has_stones else 0)
	)
	var ammo: int = _world.get_player_combat().loadout.ammo()
	_steps.check("%s: piedras" % title, ammo == (pause.stones if has_stones else STONES_LEFT))


func _do(task: PauseTasks.Task, title: String) -> void:
	var menu: PauseTasks = _battle.get_tasks()
	var uses: int = 3 if task == PauseTasks.Task.WALL else 2
	var pause: BattlePause = _battle.PLAN.moments[0].pause
	var keys: Array[StringName] = [pause.take_key, pause.give_key]
	if task == PauseTasks.Task.WALL:
		keys = pause.course_keys
	elif task == PauseTasks.Task.WOUNDED:
		keys = [pause.help_key, pause.help_key]
	for index: int in uses:
		var found: Callable = func() -> bool: return _find(keys[index]) != null
		_steps.check("%s: hay %s" % [title, keys[index]], await _until(found, 25.0))
		var point: PausePoint = _find(keys[index])
		if point == null:
			return
		if index == 0:
			await _check_focus(point, title)
		point.interact(_world.get_player())
		await physics_frame
	_steps.check("%s: cuenta" % title, menu.has_done(task))


## El jugador, de pie al lado y mirándolo, lo tiene en la mira.
func _check_focus(point: PausePoint, title: String) -> void:
	var player: PlayerFPS = _world.get_player()
	var at: Vector3 = point.global_position
	_world.place_player(_paths.on_ground(at + Vector3(1.9, 0.0, 0.0)) + Vector3.UP * 0.1, PI * 0.5)
	await _seconds(0.2)
	var camera: Camera3D = _world.get_viewport().get_camera_3d()
	camera.look_at(at + Vector3.UP * 0.35)
	for _frame: int in 6:
		await physics_frame
	var seen: Node = player.interaction_ray.get_collider() as Node
	var focused: Interactable = player.find_interactable_from(seen) if seen != null else null
	_steps.check("%s: se enfoca %s" % [title, point.text_key], focused == point)


func _find(key: StringName) -> PausePoint:
	for point: PausePoint in _battle.get_tasks().get_points():
		if point.text_key == key:
			return point
	return null


## Batalla nueva en el mismo mundo: el mundo tarda más en abrir que en jugarse.
func _reset() -> void:
	if _battle != null:
		_battle.queue_free()
		for group: StringName in [&"chanca_warrior", &"allied_warrior"]:
			for node: Node in get_nodes_in_group(group):
				node.queue_free()
		await process_frame
	_battle = CarmencaBattle.new()
	_world.add_child(_battle)
	_battle.setup(_world)


func _reach_pause() -> void:
	_world.place_player(_paths.on_ground(SAFE) + Vector3.UP * 0.3, PI * 0.5)
	_battle.force_start()
	var allies: Array[Node] = get_nodes_in_group(&"allied_warrior")
	for index: int in WOUNDED:
		(allies[index] as AlliedWarrior).take_damage(1000.0)
	var combat: PlayerCombat = _world.get_player_combat()
	combat.loadout.set_ammo(STONES_LEFT)
	for _group: int in _battle.PLAN.moments[0].groups.size():
		var spawned: Callable = func() -> bool: return _battle.get_enemy_count() > 0
		await _until(spawned, 8.0)
		for node: Node in get_nodes_in_group(&"chanca_warrior"):
			(node as ChancaWarrior).take_damage(500.0)
		await _seconds(1.6)


func _is_closed() -> bool:
	return not _battle.get_tasks().is_open()


func _is_fighting() -> bool:
	return _battle.get_state() == CarmencaBattle.State.FIGHT


func _wait_ready() -> bool:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = _world.get_population()
		if population != null and population.is_built() and _world.get_session() != null:
			if _paths.flee(_paths.on_ground(SAFE)).size() > 1:
				return true
	return false


func _until(condition: Callable, seconds: float) -> bool:
	for _frame: int in int(seconds * float(Engine.physics_ticks_per_second)):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _seconds(seconds: float) -> void:
	await create_timer(seconds).timeout
