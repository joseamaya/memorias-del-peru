extends SceneTree
## Huida de los chancas (F4 4.3.3) sobre el terreno real.
##
## Desde el campamento y desde cada entrada del arrabal, quien pierde el ánimo
## corre cuesta arriba sin quedarse clavado y desaparece lejos del jugador.
## Después juega una oleada: se rompe sin derribar a todos y la batalla sigue.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMP: Vector3 = CarmencaBattle.CAMP
const SETTLE_FRAMES: int = 600
const FLEE_SECONDS: float = 26.0
## Sin avanzar esto en dos segundos, está atascado.
const STUCK_WINDOW: float = 2.0
const STUCK_DISTANCE: float = 2.0
const START_OFFSETS: Array[Vector3] = [
	Vector3(7.0, 0.0, 0.0), Vector3(16.0, 0.0, 6.0), Vector3(-15.0, 0.0, -10.0)
]

var _steps: CheckSteps = CheckSteps.new()
## Se guarda: un Callable no mantiene viva a su referencia.
var _paths: BattlePaths = null


## Un chanca que huye y lo que ha avanzado.
class Runner:
	var name: String = ""
	var warrior: ChancaWarrior = null
	var last: Vector3 = Vector3.ZERO
	var since: float = 0.0
	var stuck: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("chanca_flee_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	_steps.check("mundo listo", await _wait_ready(world))
	_paths = BattlePaths.new(world)
	if _steps.is_ok():
		await _check_routes(world)
		await _check_wave(world)
	world.queue_free()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	await process_frame
	await process_frame
	var ok: bool = _steps.is_ok()
	_steps.report("CHANCA_FLEE")
	quit(0 if ok else 1)


func _check_routes(world: RegionWorld) -> void:
	var camp: Dictionary[String, Vector3] = {}
	for offset: Vector3 in START_OFFSETS:
		camp["campamento %s" % offset] = CAMP + offset
	await _check_group(world, CAMP, camp)
	var city: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var entries: Dictionary[String, Vector3] = {}
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		entries["entrada %s" % entry.id] = city + Vector3(entry.pit.x + 2.5, 0.0, entry.pit.y + 2.5)
	# Pegados al muro del oeste: la esquina de la entrada no se puede cortar.
	for z: float in [-126.0, -112.0, -102.0, -60.0, -72.0]:
		entries["muro oeste %d" % z] = city + Vector3(-162.4, 0.0, z)
	await _check_group(world, city + Vector3(-110.0, 0.0, -100.0), entries)


## Todos huyen a la vez, con el jugador quieto en [param stand].
func _check_group(world: RegionWorld, stand: Vector3, starts: Dictionary[String, Vector3]) -> void:
	_place(world, stand)
	for _frame: int in 60:
		await physics_frame
	var runners: Array[Runner] = []
	for title: String in starts:
		var runner: Runner = Runner.new()
		runner.name = title
		runner.warrior = _spawn_runner(world, starts[title])
		runner.last = runner.warrior.global_position
		runners.append(runner)
	var limit: int = int(FLEE_SECONDS * Engine.physics_ticks_per_second)
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	for _frame: int in limit:
		await physics_frame
		var left: int = 0
		for runner: Runner in runners:
			if is_instance_valid(runner.warrior):
				left += 1
				_track(runner, step)
		if left == 0:
			break
	for runner: Runner in runners:
		_steps.check("%s: no se atasca" % runner.name, not runner.stuck)
		_steps.check("%s: se va" % runner.name, not is_instance_valid(runner.warrior))


func _track(runner: Runner, step: float) -> void:
	runner.since += step
	if runner.since < STUCK_WINDOW:
		return
	runner.since = 0.0
	var at: Vector3 = runner.warrior.global_position
	if Vector2(at.x - runner.last.x, at.z - runner.last.z).length() < STUCK_DISTANCE:
		print("CHANCA_FLEE atascado ", runner.name, " en ", at)
		runner.stuck = true
	runner.last = at


func _spawn_runner(world: RegionWorld, flat: Vector3) -> ChancaWarrior:
	var warrior: ChancaWarrior = ChancaWarrior.new()
	world.add_child(warrior)
	var at: Vector3 = Vector3(flat.x, world.get_region().height_at(flat.x, flat.z) + 0.1, flat.z)
	warrior.setup(world.get_player(), world.get_player_combat(), at)
	warrior.set_obstacles(BattleHost.all_obstacles())
	warrior.set_ground(_paths.on_ground)
	warrior.set_morale(0.0, _paths.flee)
	warrior.combatant.flee()
	warrior.character.change_morale(-100.0)
	return warrior


func _check_wave(world: RegionWorld) -> void:
	var battle: CarmencaBattle = world.get_session().get_battle()
	var combat: PlayerCombat = world.get_player_combat()
	combat.character.max_health = 100000.0
	combat.character.health = 100000.0
	_place(world, CAMP + Vector3(8.0, 0.0, 0.0))
	battle.force_start(CampPlan.build([4, 6]))
	await process_frame
	var warriors: Array[Node] = get_nodes_in_group(&"chanca_warrior")
	_steps.check("cuatro chancas", warriors.size() == 4)
	# Se derriba a dos y se hiere a los otros: basta para que corran.
	for index: int in warriors.size():
		(warriors[index] as ChancaWarrior).take_damage(500.0 if index < 2 else 20.0)
	for _frame: int in 90:
		await physics_frame
	var running: int = 0
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior.is_fleeing():
			running += 1
	_steps.check("los dos que quedan huyen", running == 2)
	_steps.check("la oleada termina", battle.get_enemy_count() == 0)
	_steps.check("pasa a la pausa", battle.get_state() == CarmencaBattle.State.BETWEEN)
	var limit: int = 20 * Engine.physics_ticks_per_second
	for _frame: int in limit:
		if battle.get_moment_index() == 1 and battle.get_enemy_count() > 0:
			break
		await physics_frame
	_steps.check(
		"llega la oleada 2", battle.get_moment_index() == 1 and battle.get_enemy_count() > 0
	)
	var total: int = get_nodes_in_group(&"chanca_warrior").size()
	_steps.check("nunca más de ocho", total <= BattleHost.MAX_CHANCAS)


func _place(world: RegionWorld, flat: Vector3) -> void:
	var height: float = world.get_region().height_at(flat.x, flat.z)
	world.place_player(Vector3(flat.x, height + 0.3, flat.z), 0.0)


func _wait_ready(world: RegionWorld) -> bool:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population != null and population.is_built() and world.get_session() != null:
			var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
			var from: Vector3 = Vector3(
				CAMP.x, world.get_region().height_at(CAMP.x, CAMP.z), CAMP.z
			)
			if routes.get_navmesh_path(from, BattlePaths.FLEE_GOAL).size() > 1:
				return true
	return false
