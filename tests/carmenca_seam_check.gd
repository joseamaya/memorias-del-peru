extends SceneTree
## Regresión del aliado atascado en una costura de Terrain3D.
##
## La sonda de 48 salidas de la cuarta revisión solo fallaba en una secuencia
## concreta: la salida anterior dejaba a los aliados en un estado del que la
## siguiente salida no salía. Una cápsula aislada no lo reproduce; por eso este
## recorrido ejecuta las dos salidas con el motor real.
##
## Compara el mismo caso con el `safe_margin` por defecto (0,001) y con 0,02:
## antes 951 fotogramas / 1,51 m; después 0 / 0,04 m.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
const CENTER: Vector3 = CAMP + Vector3(25.0, 0.0, 10.0)
const DIR_INDEX: int = 5
const SPREAD: float = 0.05
const MOVE_FRAMES: int = 600
const SETTLE_FRAMES: int = 900
const STUCK_FRAMES: int = 30
const MARGIN_BAD: float = 0.001
const MARGIN_FIXED: float = 0.02

var _world: RegionWorld = null
var _region: CampaignRegion = null
var _player: PlayerFPS = null
var _allies: Array[AlliedWarrior] = []
var _tents: Array[CampLayout.Tent] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_seam_check")
	var state: WorldStateService = WorldStateService.instance()
	CampaignStateService.instance().clear()
	state.clear()
	var steps: CheckSteps = CheckSteps.new()
	_world = _spawn()
	var ready: bool = await _wait_ready(_world)
	steps.check("mundo listo", ready and _world != null)
	if not steps.is_ok():
		steps.report("CARMENCA_SEAM")
		quit(1)
		return
	_player = _world.get_player()
	_region = _world.get_region()
	_tents = CampLayout.tents(CAMP)
	var session: CampaignSession = _world.get_session()
	var battle: CarmencaBattle = session.get_battle() if session != null else null
	steps.check("batalla disponible", battle != null and _player != null and _region != null)
	if not steps.is_ok():
		steps.report("CARMENCA_SEAM")
		quit(1)
		return
	for flag: StringName in [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]:
		state.set_flag(flag, 1)
	MissionSkip.finish_news()
	MissionSkip.decide_sister()
	await create_timer(0.2).timeout
	state.set_flag(&"m01_queda", 1)
	await create_timer(0.2).timeout
	_place_player(CAMP + Vector3(8, 0, 0), 0.0)
	battle.force_start(CampPlan.build([4]))
	battle.set_process(false)
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		node.queue_free()
	await physics_frame
	await physics_frame
	for node: Node in get_nodes_in_group(&"allied_warrior"):
		_allies.append(node as AlliedWarrior)
	steps.check("seis aliados", _allies.size() == AlliedFormation.SLOT_COUNT)
	if not steps.is_ok():
		steps.report("CARMENCA_SEAM")
		quit(1)
		return
	var bad: Array[float] = await _run_case(MARGIN_BAD)
	var fixed: Array[float] = await _run_case(MARGIN_FIXED)
	steps.check("con 0,001 se reproduce el atasco", int(bad[0]) > STUCK_FRAMES)
	steps.check("con 0,02 se recupera el avance", int(fixed[0]) == 0 and fixed[1] <= 0.2)
	print(
		(
			"CARMENCA_SEAM con0.001=(%d,%.2f) con0.02=(%d,%.2f)"
			% [int(bad[0]), bad[1], int(fixed[0]), fixed[1]]
		)
	)
	steps.report("CARMENCA_SEAM")
	quit(0 if steps.is_ok() else 1)


## Ejecuta la salida anterior y la salida mala con el margen dado, también en el
## jugador: el atasco original se dio con los dos en 0,001.
func _run_case(margin: float) -> Array[float]:
	_player.safe_margin = margin
	for ally: AlliedWarrior in _allies:
		ally.safe_margin = margin
	var direction: Vector3 = Vector3(cos(TAU * 4.0 / 8.0), 0.0, sin(TAU * 4.0 / 8.0))
	await _case(direction, 0.45)
	direction = Vector3(cos(TAU * float(DIR_INDEX) / 8.0), 0.0, sin(TAU * float(DIR_INDEX) / 8.0))
	return await _case(direction, SPREAD)


func _case(direction: Vector3, spread: float) -> Array[float]:
	var player_position: Vector3 = CENTER + direction * 3.0
	var yaw: float = atan2(-direction.x, -direction.z)
	_place_player(player_position, yaw)
	for slot: int in _allies.size():
		var angle: float = TAU * float(slot) / float(_allies.size())
		var point: Vector3 = CENTER + Vector3(cos(angle), 0.0, sin(angle)) * spread
		_allies[slot].global_position = Vector3(
			point.x, _region.height_at(point.x, point.z) + 0.05, point.z
		)
		_allies[slot].velocity = Vector3.ZERO
	await physics_frame
	var stuck: int = 0
	var worst: float = 0.0
	var previous: Array[Vector3] = []
	for ally: AlliedWarrior in _allies:
		previous.append(ally.global_position)
	for frame: int in MOVE_FRAMES + SETTLE_FRAMES:
		if frame < MOVE_FRAMES:
			player_position += direction * (19.0 / float(MOVE_FRAMES))
			_place_player(player_position, yaw)
		await physics_frame
		var forward: Vector3 = -_player.global_transform.basis.z
		for slot: int in _allies.size():
			var ally: AlliedWarrior = _allies[slot]
			var moved: Vector3 = ally.global_position - previous[slot]
			moved.y = 0.0
			var spot: Vector3 = AlliedFormation.follow_spot(
				_player.global_position, forward, slot, _tents
			)
			var offset: float = CampAvoidance.flat_distance(ally.global_position, spot)
			var desired: Vector3 = AlliedFormation.follow_velocity(
				ally.global_position, _player.global_position, forward, slot, _tents
			)
			if desired.length() > 1.0 and moved.length() < 0.002 and offset > 0.5:
				stuck += 1
			previous[slot] = ally.global_position
	var forward_final: Vector3 = -_player.global_transform.basis.z
	for slot: int in _allies.size():
		var final_spot: Vector3 = AlliedFormation.follow_spot(
			_player.global_position, forward_final, slot, _tents
		)
		worst = maxf(worst, CampAvoidance.flat_distance(_allies[slot].global_position, final_spot))
	return [float(stuck), worst]


func _spawn() -> RegionWorld:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var world: RegionWorld = packed.instantiate() as RegionWorld
	if world == null:
		return null
	root.add_child(world)
	return world


func _wait_ready(world: RegionWorld) -> bool:
	if world == null:
		return false
	for _i: int in 900:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population == null or not population.is_built():
			continue
		var session: CampaignSession = world.get_session()
		if session != null and session.get_battle() != null:
			return true
	return false


func _place_player(point: Vector3, yaw: float) -> void:
	_player.global_position = Vector3(point.x, _region.height_at(point.x, point.z) + 0.3, point.z)
	_player.rotation.y = yaw
	_player.velocity = Vector3.ZERO
