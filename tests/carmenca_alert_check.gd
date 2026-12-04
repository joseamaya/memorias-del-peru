extends SceneTree
## Comprueba que una oleada que nace alrededor del campamento avanza aunque el
## jugador esté lejos. Antes, con el jugador a 50 m, los chancas del lado
## opuesto quedaban a más de 60 m y esperaban en IDLE.
##
## No cierra las oleadas: solo mide el arranque del asalto. El flujo completo
## vive en `carmenca_flow_check`.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 600
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
## Suficiente para que el lado opuesto quede fuera del radio base de 60 m.
const FAR_DISTANCE: float = 50.0
const ALERT_GRACE_SECONDS: float = 1.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveManagerService.set_save_root("user://test-saves")
	var manager: SaveManagerService = SaveManagerService.instance()
	var state: WorldStateService = WorldStateService.instance()
	var campaign: CampaignStateService = CampaignStateService.instance()
	var steps: CheckSteps = CheckSteps.new()
	steps.check("servicios disponibles", state != null and campaign != null and manager != null)
	if not steps.is_ok():
		steps.report("CARMENCA_ALERT")
		quit(1)
		return
	_clear_campaign(manager)
	state.clear()
	campaign.clear()
	var world: RegionWorld = _spawn()
	steps.check("mundo instanciado", world != null)
	if world == null:
		steps.report("CARMENCA_ALERT")
		quit(1)
		return
	steps.check("mundo listo", await _wait_ready(world))
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_ALERT")
		quit(1)
		return
	var session: CampaignSession = world.get_session()
	var battle: CarmencaBattle = session.get_battle() if session != null else null
	var player: PlayerFPS = world.get_player()
	var region: CampaignRegion = world.get_region()
	steps.check("batalla, jugador y región", battle != null and player != null and region != null)
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_ALERT")
		quit(1)
		return

	# El jugador se aleja antes de que la oleada nazca: el caso que dejaba
	# quietos a los chancas del lado opuesto.
	var far: Vector3 = CAMP + Vector3(FAR_DISTANCE, 0.0, 0.0)
	player.global_position = Vector3(far.x, region.height_at(far.x, far.z) + 0.3, far.z)
	state.set_flag(&"m01_agua", 1)
	state.set_flag(&"m01_lana", 1)
	state.set_flag(&"m01_maiz", 1)
	await _wait_seconds(0.2)
	state.set_flag(&"m01_queda", 1)
	await _wait_seconds(0.2)
	steps.check("etapa 3", state.get_flag(&"m01_etapa") == 3)
	battle.force_start()
	steps.check("batalla activa", battle.is_active())
	steps.check("hay chancas", battle.get_enemy_count() > 0)
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_ALERT")
		quit(1)
		return

	var before: Dictionary = _enemy_distances(player)
	await _wait_seconds(ALERT_GRACE_SECONDS)
	var idle: int = _idle_enemy_count()
	var after: Dictionary = _enemy_distances(player)
	var moved: int = 0
	for warrior: ChancaWarrior in after:
		var previous_distance: float = before.get(warrior, INF)
		var current_distance: float = after[warrior]
		if previous_distance - current_distance > 0.2:
			moved += 1
	steps.check("ningún chanca espera en IDLE", idle == 0)
	steps.check("los chancas avanzan", moved > 0)
	print(
		"CARMENCA_ALERT enemigos=",
		battle.get_enemy_count(),
		" idle=",
		idle,
		" avanzan=",
		moved,
		" distancia_jugador=%.1f" % FAR_DISTANCE
	)
	world.queue_free()
	state.clear()
	campaign.clear()
	_clear_campaign(manager)
	await process_frame
	await process_frame
	var ok: bool = steps.is_ok()
	steps.report("CARMENCA_ALERT")
	quit(0 if ok else 1)


func _enemy_distances(player: PlayerFPS) -> Dictionary:
	var distances: Dictionary = {}
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior != null and not warrior.is_dead():
			distances[warrior] = warrior.global_position.distance_to(player.global_position)
	return distances


func _idle_enemy_count() -> int:
	var count: int = 0
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior == null or warrior.is_dead() or warrior.combatant == null:
			continue
		if warrior.combatant.intent == EnemyCombatant.Intent.IDLE:
			count += 1
	return count


func _spawn() -> RegionWorld:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var world: RegionWorld = packed.instantiate() as RegionWorld
	if world == null:
		return null
	root.add_child(world)
	return world


func _clear_campaign(manager: SaveManagerService) -> void:
	for slot: String in manager.list_slots(CAMPAIGN):
		manager.delete_slot(CAMPAIGN, StringName(slot))
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(SaveManagerService.save_root().path_join(String(CAMPAIGN)))
	)


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _wait_ready(world: RegionWorld) -> bool:
	if world == null:
		return false
	for _i: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population == null or not population.is_built():
			continue
		var session: CampaignSession = world.get_session()
		if session == null or session.get_battle() == null:
			continue
		return true
	return false
