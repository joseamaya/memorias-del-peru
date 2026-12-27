extends SceneTree
## La línea de vecinos (F4 4.3.4): caen heridos, se retiran, vuelven y, con el
## jugador quieto, no ganan la batalla. Con alguien que pelea, sí.
##
## Se ejecuta con `--fixed-fps 60`: son casi cuatro minutos de batalla.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
const START: Vector3 = CarmencaBattle.CAMP + Vector3(8.0, 0.0, 0.0)
const SECONDS: float = 110.0
const HIT_SECONDS: float = 1.4
const HIT_RANGE: float = 1.5

var _steps: CheckSteps = CheckSteps.new()


## Lo que pasó en una batalla.
class Result:
	var won: bool = false
	var wounded: int = 0
	var seated: bool = false
	var returned: bool = false
	var falls: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_line_check")
	# El caso más favorable a la línea: los cuatro fosos.
	var idle: Result = await _play(4, false)
	_steps.check("quieto: no se gana", not idle.won)
	_steps.check("quieto: toda la línea cae herida", idle.wounded == CarmencaBattle.ALLY_COUNT)
	_steps.check("los heridos llegan al refugio y se sientan", idle.seated)
	_steps.check("los heridos vuelven a la línea", idle.returned)
	var active: Result = await _play(2, true)
	_steps.check("peleando: se gana", active.won)
	print("CARMENCA_LINE quieto=%d caídas · peleando=%d caídas" % [idle.falls, active.falls])
	var ok: bool = _steps.is_ok()
	_steps.report("CARMENCA_LINE")
	quit(0 if ok else 1)


func _play(works: int, fights: bool) -> Result:
	var result: Result = Result.new()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	var ready: bool = await _wait_ready(world)
	_steps.check("mundo listo", ready)
	if ready:
		await _fight(world, works, fights, result)
	Input.action_release(&"move_forward")
	world.queue_free()
	await process_frame
	await process_frame
	return result


func _fight(world: RegionWorld, works: int, fights: bool, result: Result) -> void:
	var player: PlayerFPS = world.get_player()
	var battle: CarmencaBattle = world.get_session().get_battle()
	for index: int in works:
		var id: StringName = StringName("defensa_%d" % (index + 1))
		world.get_session().get_defense_works().get_spot(id).interact(player)
	await process_frame
	var built: int = world.get_session().get_defense_works().get_built_count()
	_steps.check("%d fosos" % works, built == works)
	world.get_player_combat().died.connect(func() -> void: result.falls += 1)
	var height: float = world.get_region().height_at(START.x, START.z)
	world.place_player(Vector3(START.x, height + 0.3, START.z), PI * 0.5)
	battle.force_start()
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var elapsed: float = 0.0
	var next_hit: float = 0.0
	while elapsed < SECONDS and not result.won:
		await physics_frame
		elapsed += step
		result.won = battle.get_state() == CarmencaBattle.State.STANDARD
		_watch_line(battle, result)
		if fights and _chase(player) and elapsed >= next_hit:
			if world.get_player_combat().try_attack(0.5) > 0.0:
				next_hit = elapsed + HIT_SECONDS


func _watch_line(battle: CarmencaBattle, result: Result) -> void:
	var down: int = CarmencaBattle.ALLY_COUNT - battle.get_standing_allies()
	result.returned = result.returned or (result.wounded > 0 and down == 0)
	result.wounded = maxi(result.wounded, down)
	for node: Node in get_nodes_in_group(&"allied_warrior"):
		result.seated = result.seated or (node as AlliedWarrior).is_seated()


## Un jugador torpe: va derecho al más cercano y golpea sin cubrirse.
func _chase(player: PlayerFPS) -> bool:
	var nearest: ChancaWarrior = null
	var best: float = INF
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		var distance: float = warrior.global_position.distance_to(player.global_position)
		if warrior.is_fighting() and distance < best:
			nearest = warrior
			best = distance
	if nearest == null or best <= HIT_RANGE:
		Input.action_release(&"move_forward")
	else:
		Input.action_press(&"move_forward")
	if nearest == null:
		return false
	var to: Vector3 = nearest.global_position - player.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	return best <= HIT_RANGE + 0.4


func _wait_ready(world: RegionWorld) -> bool:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population != null and population.is_built() and world.get_session() != null:
			var from: Vector3 = Vector3(
				START.x, world.get_region().height_at(START.x, START.z), START.z
			)
			if FleeRun.path_between(world, from, BattlePaths.REFUGE).size() > 1:
				return true
	return false
