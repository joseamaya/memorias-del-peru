extends SceneTree
## Las entradas jugadas de verdad (F4 4.3.4 y 4.3.5): con el jugador quieto, los
## vecinos caen heridos y no se gana; con alguien que pelea, sí. La entrada que
## cede se juega con y sin foso.
##
## Los honderos de la víspera tiran donde se los puso. Por defecto, en el oeste; los
## dos últimos casos los llevan a la entrada que cede y les suman las piedras de la
## pausa, que es lo más favorable a la línea.
##
##   -- quieto | pelea | cede | cede_foso | honda | honda_quieto     solo un caso
##
## Se ejecuta con `--fixed-fps 60`: son varios minutos de batalla.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
const START: Vector3 = Vector3(1044.0, 0.0, 313.0)
## Los pasos de la pirca del oeste: más allá, el jugador torpe no persigue.
const GATE_X: float = 1034.0
## En las otras entradas no se aleja más de esto de los vecinos.
const POST_REACH: float = 12.0
const SECONDS: float = 150.0
const HIT_SECONDS: float = 1.4
const HIT_RANGE: float = 1.5
const MAX_FALLS: int = 2

var _steps: CheckSteps = CheckSteps.new()
var _walk: BattleWalk = null
var _paths: BattlePaths = null
var _moment: int = 0
## Con los honderos en la entrada que cede y piedras para dos más.
var _with_slings: bool = false


## Lo que pasó en el momento.
class Result:
	var won: bool = false
	var wounded: int = 0
	var seated: bool = false
	var pit_victims: int = 0
	var falls: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_line_check")
	var cases: PackedStringArray = OS.get_cmdline_user_args()
	if cases.is_empty() or cases.has("quieto"):
		# El caso más favorable a la línea: con el foso hecho.
		var idle: Result = await _play(false)
		_steps.check("quieto: no se gana", not idle.won and idle.falls > 0)
		_steps.check("quieto: la línea se queda corta", idle.wounded >= 3)
		_steps.check("los heridos llegan al refugio y se sientan", idle.seated)
		_steps.check("dos caen al foso", idle.pit_victims == BattleHost.PIT_VICTIMS)
	if cases.is_empty() or cases.has("pelea"):
		var active: Result = await _play(true)
		_steps.check("peleando: se gana", active.won)
		_steps.check("peleando: pocas caídas", active.falls <= MAX_FALLS)
	_moment = 1
	if cases.is_empty() or cases.has("cede"):
		# Con el foso del noroeste hecho cede la del noreste, que está sin foso.
		var open: Result = await _play(true, [&"defensa_3"])
		_steps.check("cede: se gana", open.won and open.falls <= MAX_FALLS)
		_steps.check("cede: sin foso no cae nadie", open.pit_victims == 0)
	if cases.is_empty() or cases.has("cede_foso"):
		var ready: Result = await _play(true, [&"defensa_3", &"defensa_4"])
		_steps.check("cede con foso: se gana", ready.won and ready.falls <= MAX_FALLS)
		_steps.check("cede con foso: dos caen", ready.pit_victims == BattleHost.PIT_VICTIMS)
	_with_slings = true
	if cases.is_empty() or cases.has("honda"):
		var helped: Result = await _play(true, [&"defensa_3"])
		_steps.check("honda: se gana", helped.won and helped.falls <= MAX_FALLS)
	if cases.is_empty() or cases.has("honda_quieto"):
		var spared: Result = await _play(false, [&"defensa_3", &"defensa_4"])
		_steps.check("honda, quieto: no se gana", not spared.won and spared.falls > 0)
	var ok: bool = _steps.is_ok()
	_steps.report("CARMENCA_LINE")
	quit(0 if ok else 1)


func _play(fights: bool, works: Array[StringName] = [&"defensa_1"]) -> Result:
	var result: Result = Result.new()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	for work: StringName in works:
		WorldStateService.instance().set_change(work, 1)
	if _with_slings:
		# Con los dos fosos hechos cede la del noroeste.
		var post: int = 1 if works.size() > 1 else 2
		WorldStateService.instance().set_flag(EveNight.SLINGERS_FLAG, post)
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	_paths = BattlePaths.new(world)
	_walk = BattleWalk.new(_paths.toward)
	var ready: bool = await _wait_ready(world)
	_steps.check("mundo listo", ready)
	if ready:
		await _fight(world, fights, result)
	print("CARMENCA_LINE pelea=%s ganado=%s caídas=%d" % [fights, result.won, result.falls])
	Input.action_release(&"move_forward")
	world.queue_free()
	await process_frame
	await process_frame
	return result


func _fight(world: RegionWorld, fights: bool, result: Result) -> void:
	var player: PlayerFPS = world.get_player()
	var combat: PlayerCombat = world.get_player_combat()
	var battle: CarmencaBattle = world.get_session().get_battle()
	combat.died.connect(func() -> void: result.falls += 1)
	battle.force_start(CarmencaBattle.PLAN, _moment)
	if _with_slings:
		var pause: BattlePause = CarmencaBattle.PLAN.moments[0].pause
		battle.get_line().call_after_pause(pause, true, true)
		battle.get_line().take_post(battle.get_moment())
		_steps.check("cuatro con honda", battle.get_line().count_slingers() == 4)
	world.place_player(_post(battle) + Vector3.UP * 0.3, PI * 0.5)
	combat.select_weapon(1)
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var elapsed: float = 0.0
	var next_hit: float = 0.0
	var limit: float = SECONDS * (2.0 if fights else 1.0)
	while elapsed < limit and not result.won and result.falls <= MAX_FALLS:
		await physics_frame
		elapsed += step
		result.won = battle.get_moment_index() > _moment
		if not result.won:
			_watch(battle, result)
		# Quieto, la primera derrota ya contesta la pregunta.
		if not fights and result.falls > 0:
			return
		if fights and _chase(battle, player, step) and elapsed >= next_hit:
			if combat.try_attack(0.5) > 0.0:
				next_hit = elapsed + HIT_SECONDS


func _watch(battle: CarmencaBattle, result: Result) -> void:
	var down: int = battle.get_ally_count() - battle.get_standing_allies()
	result.wounded = maxi(result.wounded, down)
	for node: Node in get_nodes_in_group(&"allied_warrior"):
		result.seated = result.seated or (node as AlliedWarrior).is_seated()
	var pit: Vector3 = DefenseWorks.ENTRIES.find(battle.get_moment().entry).get_pit_position()
	var fallen: int = 0
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior.is_dead() and CampAvoidance.flat_distance(warrior.global_position, pit) < 1.5:
			fallen += 1
	result.pit_victims = maxi(result.pit_victims, fallen)


## Un jugador torpe: va al más cercano, golpea sin cubrirse y vuelve al paso.
func _chase(battle: CarmencaBattle, player: PlayerFPS, delta: float) -> bool:
	var post: Vector3 = _post(battle)
	var nearest: ChancaWarrior = null
	var best: float = 25.0
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		var distance: float = warrior.global_position.distance_to(player.global_position)
		var inside: bool = warrior.global_position.x > GATE_X
		if _moment > 0:
			inside = CampAvoidance.flat_distance(warrior.global_position, post) < POST_REACH
		if warrior.is_fighting() and inside and distance < best:
			nearest = warrior
			best = distance
	var goal: Vector3 = nearest.global_position if nearest != null else post
	var heading: Vector3 = _walk.heading(player.global_position, goal, delta)
	if CampAvoidance.flat_distance(player.global_position, goal) <= HIT_RANGE:
		Input.action_release(&"move_forward")
	else:
		Input.action_press(&"move_forward")
	player.rotation.y = atan2(-heading.x, -heading.z)
	return nearest != null and best <= HIT_RANGE + 0.4


## Junto a los vecinos, que en la entrada que cede acaban más adentro.
func _post(battle: CarmencaBattle) -> Vector3:
	if _moment == 0:
		return _paths.on_ground(START)
	var moment: BattleMoment = battle.get_moment()
	var at: Vector2 = moment.line if battle.get_group_count() < 2 else moment.fall_back
	return _paths.on_ground(Vector3(at.x, 0.0, at.y))


func _wait_ready(world: RegionWorld) -> bool:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population != null and population.is_built() and world.get_session() != null:
			if _paths.flee(_paths.on_ground(START)).size() > 1:
				return true
	return false
