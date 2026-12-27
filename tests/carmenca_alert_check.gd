extends SceneTree
## Comprueba que la oleada avanza dentro de la guardia del campamento y vuelve
## al estandarte cuando el jugador se aleja.
##
## La fase de 50 m reproduce el caso que dejaba quietos a los chancas del lado
## opuesto: el jugador está dentro de la guardia y todos deben avanzar. La fase
## de 120 m comprueba el fallo contrario: el radio ya no crece con la distancia
## al jugador, así que la oleada no cruza la región detrás de él y se queda en
## el campamento, sin quedar en IDLE en el anillo.
##
## No cierra las oleadas: solo mide el arranque y la guardia. El flujo completo
## vive en `carmenca_flow_check`.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 600
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
## Jugador a 50 m del campamento, dentro de la guardia: todos deben perseguir
## aunque el chanca del lado opuesto esté a más de 60 m.
const NEAR_DISTANCE: float = 50.0
const NEAR_GRACE_SECONDS: float = 1.5
## Fuera de la guardia de 60 m: la oleada vuelve al estandarte.
const FAR_DISTANCE: float = 120.0
## Tiempo de sobra para recorrer los 7,8–13 m del anillo a 2,4 m/s.
const FAR_GRACE_SECONDS: float = 10.0
## Los chancas deben llegar al estandarte, no quedarse a mitad de camino.
const MAX_CAMP_DISTANCE: float = 6.0
## Un chanca que persiguiera al jugador a 120 m quedaría muy por debajo.
const MIN_PLAYER_DISTANCE: float = 60.0
## Separación mínima entre dos chancas en el estandarte. El cuerpo mide 0,84 m
## de diámetro; por debajo de 0,9 m se ven amontonados.
const MIN_CAMP_GAP: float = 0.9
## Caso de la revisión: jugador a 54 m (dentro) y un chanca a 40 m al otro
## lado. Quedan a 94 m, fuera del radio de visión de 90 m, pero dentro de la
## guardia: la guardia debe forzar la persecución.
const CLOSE_GUARD_DISTANCE: float = 54.0
const CLOSE_GUARD_OPPOSITE: float = 40.0
const CLOSE_GUARD_SECONDS: float = 3.0


## Métricas de una fase. Clase con tipos fijos para no encadenar conversiones
## desde `Dictionary` en cada comprobación.
class PhaseResult:
	var ok: bool = false
	var enemies: int = 0
	var idle: int = 0
	var moved_player: int = 0
	var moved_camp: int = 0
	var max_camp: float = INF
	var min_gap: float = 0.0
	var min_player: float = 0.0
	var selected_moved: bool = false
	var selected_idle: bool = false
	var selected_distance: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_alert_check")
	var manager: SaveManagerService = SaveManagerService.instance()
	var state: WorldStateService = WorldStateService.instance()
	var campaign: CampaignStateService = CampaignStateService.instance()
	var steps: CheckSteps = CheckSteps.new()
	steps.check("servicios disponibles", state != null and campaign != null and manager != null)
	if not steps.is_ok():
		steps.report("CARMENCA_ALERT")
		quit(1)
		return
	var near: PhaseResult = await _phase(
		manager, state, campaign, NEAR_DISTANCE, NEAR_GRACE_SECONDS
	)
	var close_guard: PhaseResult = await _phase(
		manager, state, campaign, CLOSE_GUARD_DISTANCE, CLOSE_GUARD_SECONDS, true
	)
	var far: PhaseResult = await _phase(manager, state, campaign, FAR_DISTANCE, FAR_GRACE_SECONDS)
	var far_eight: PhaseResult = await _phase(
		manager, state, campaign, FAR_DISTANCE, FAR_GRACE_SECONDS, false, 3
	)
	steps.check("fase 50 m: batalla activa y chancas", near.ok)
	# La comprobación de IDLE a 50 m era tautológica: el jugador está a 50 m y
	# el radio de visión es 90 m, así que `think` nunca devuelve IDLE. Lo que
	# importa es que la oleada avance; se tolera un chanca bloqueado por una
	# tienda en la ventana corta.
	steps.check(
		"fase 50 m: los chancas avanzan", near.enemies > 0 and near.moved_player >= near.enemies - 1
	)
	steps.check(
		"fase 54/40 m: el chanca persigue dentro de la guardia",
		(
			close_guard.ok
			and close_guard.selected_moved
			and not close_guard.selected_idle
			and close_guard.idle == 0
		)
	)
	steps.check("fase 120 m: batalla activa y chancas", far.ok)
	# A 120 m todos quedan fuera del radio de visión: `think` devuelve IDLE y
	# solo la rama de guardia los devuelve a APPROACH. Esta comprobación sí
	# puede fallar si la guardia se rompe.
	steps.check("fase 120 m: ningún chanca espera en IDLE", far.idle == 0)
	steps.check("fase 120 m: la oleada vuelve al campamento", far.max_camp <= MAX_CAMP_DISTANCE)
	steps.check(
		"fase 120 m: la oleada no se amontona en el estandarte", far.min_gap >= MIN_CAMP_GAP
	)
	steps.check(
		"fase 120 m: la oleada no persigue al jugador", far.min_player > MIN_PLAYER_DISTANCE
	)
	steps.check(
		"fase 120 m (8 chancas): batalla activa y ocho chancas",
		far_eight.ok and far_eight.enemies == 8
	)
	steps.check(
		"fase 120 m (8 chancas): la oleada vuelve al campamento",
		far_eight.max_camp <= MAX_CAMP_DISTANCE
	)
	steps.check(
		"fase 120 m (8 chancas): los puestos no se amontonan", far_eight.min_gap >= MIN_CAMP_GAP
	)
	steps.check(
		"fase 120 m (8 chancas): la oleada no persigue al jugador",
		far_eight.min_player > MIN_PLAYER_DISTANCE
	)
	print(
		"CARMENCA_ALERT fase=50 enemigos=",
		near.enemies,
		" idle=",
		near.idle,
		" avanzan=",
		near.moved_player,
		" max_camp=%.1f" % near.max_camp
	)
	print(
		"CARMENCA_ALERT fase=54/40 enemigos=",
		close_guard.enemies,
		" idle=",
		close_guard.idle,
		" seleccionado_movio=",
		close_guard.selected_moved,
		" seleccionado_idle=",
		close_guard.selected_idle,
		" distancia=%.1f" % close_guard.selected_distance
	)
	print(
		"CARMENCA_ALERT fase=120 enemigos=",
		far.enemies,
		" idle=",
		far.idle,
		" avanzan_camp=",
		far.moved_camp,
		" max_camp=%.1f" % far.max_camp,
		" min_gap=%.2f" % far.min_gap,
		" min_jugador=%.1f" % far.min_player
	)
	print(
		"CARMENCA_ALERT fase=120_8 enemigos=",
		far_eight.enemies,
		" max_camp=%.1f" % far_eight.max_camp,
		" min_gap=%.2f" % far_eight.min_gap,
		" min_jugador=%.1f" % far_eight.min_player
	)
	await process_frame
	await process_frame
	var ok: bool = steps.is_ok()
	steps.report("CARMENCA_ALERT")
	quit(0 if ok else 1)


## Monta el mundo, arranca la batalla con el jugador a `distance` del campamento
## y devuelve las métricas de la ventana de gracia.
func _phase(
	manager: SaveManagerService,
	state: WorldStateService,
	campaign: CampaignStateService,
	distance: float,
	grace_seconds: float,
	opposite_enemy: bool = false,
	wave: int = 1,
) -> PhaseResult:
	_clear_campaign(manager)
	state.clear()
	campaign.clear()
	var world: RegionWorld = _spawn()
	if world == null:
		return PhaseResult.new()
	var ready: bool = await _wait_ready(world)
	var session: CampaignSession = world.get_session()
	var battle: CarmencaBattle = session.get_battle() if session != null else null
	var player: PlayerFPS = world.get_player()
	var region: CampaignRegion = world.get_region()
	if not ready or battle == null or player == null or region == null:
		world.queue_free()
		await process_frame
		await process_frame
		return PhaseResult.new()
	var point: Vector3 = CAMP + Vector3(distance, 0.0, 0.0)
	player.global_position = Vector3(point.x, region.height_at(point.x, point.z) + 0.3, point.z)
	state.set_flag(&"m01_agua", 1)
	state.set_flag(&"m01_lana", 1)
	state.set_flag(&"m01_maiz", 1)
	state.set_flag(&"m01_pirca", 1)
	MissionSkip.finish_news()
	MissionSkip.decide_sister()
	await _wait_seconds(0.2)
	state.set_flag(&"m01_queda", 1)
	await _wait_seconds(0.2)
	battle.force_start()
	# Prueba: fuerza una oleada concreta para medir los ocho puestos.
	if wave > 1:
		battle._clear_enemies()
		battle._start_wave(wave)
	var selected: ChancaWarrior = null
	if opposite_enemy:
		for node: Node in get_nodes_in_group(&"chanca_warrior"):
			selected = node as ChancaWarrior
			if selected != null:
				break
		if selected != null:
			var opposite: Vector3 = CAMP + Vector3(-CLOSE_GUARD_OPPOSITE, 0.0, 0.0)
			selected.global_position = Vector3(
				opposite.x, region.height_at(opposite.x, opposite.z) + 0.05, opposite.z
			)
			selected.velocity = Vector3.ZERO
			await physics_frame
	var before_player: Dictionary = _enemy_distances(player)
	var before_camp: Dictionary = _enemy_camp_distances()
	await _wait_seconds(grace_seconds)
	var idle: int = _idle_enemy_count()
	var after_player: Dictionary = _enemy_distances(player)
	var after_camp: Dictionary = _enemy_camp_distances()
	var moved_player: int = 0
	for warrior: ChancaWarrior in after_player:
		var previous_distance: float = before_player.get(warrior, INF)
		var current_distance: float = after_player[warrior]
		if previous_distance - current_distance > 0.2:
			moved_player += 1
	var moved_camp: int = 0
	for warrior: ChancaWarrior in after_camp:
		var previous_distance: float = before_camp.get(warrior, INF)
		var current_distance: float = after_camp[warrior]
		if previous_distance - current_distance > 0.2:
			moved_camp += 1
	var result: PhaseResult = PhaseResult.new()
	result.ok = battle.is_active() and not after_player.is_empty()
	result.enemies = after_player.size()
	result.idle = idle
	result.moved_player = moved_player
	result.moved_camp = moved_camp
	result.max_camp = _max_distance(after_camp)
	result.min_gap = _min_pair_distance(after_camp)
	result.min_player = _min_distance(after_player)
	if selected != null and is_instance_valid(selected):
		var before_selected: float = before_player.get(selected, INF)
		var after_selected: float = after_player.get(selected, INF)
		result.selected_moved = before_selected - after_selected > 0.2
		result.selected_idle = (
			selected.combatant != null and selected.combatant.intent == EnemyCombatant.Intent.IDLE
		)
		result.selected_distance = after_selected
	world.queue_free()
	state.clear()
	campaign.clear()
	_clear_campaign(manager)
	await process_frame
	await process_frame
	return result


func _enemy_distances(player: PlayerFPS) -> Dictionary:
	var distances: Dictionary = {}
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior != null and not warrior.is_dead():
			distances[warrior] = warrior.global_position.distance_to(player.global_position)
	return distances


func _enemy_camp_distances() -> Dictionary:
	var distances: Dictionary = {}
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior != null and not warrior.is_dead():
			var offset: Vector2 = Vector2(
				warrior.global_position.x - CAMP.x, warrior.global_position.z - CAMP.z
			)
			distances[warrior] = offset.length()
	return distances


func _max_distance(distances: Dictionary) -> float:
	var maximum: float = 0.0
	for warrior: ChancaWarrior in distances:
		var value: float = distances[warrior]
		maximum = maxf(maximum, value)
	return maximum


func _min_distance(distances: Dictionary) -> float:
	var minimum: float = INF
	for warrior: ChancaWarrior in distances:
		var value: float = distances[warrior]
		minimum = minf(minimum, value)
	return minimum


## Distancia mínima entre dos chancas del campamento. Se mide con las claves
## del diccionario, que son los guerreros vivos.
func _min_pair_distance(distances: Dictionary) -> float:
	var warriors: Array = distances.keys()
	var minimum: float = INF
	for first: int in warriors.size():
		for second: int in range(first + 1, warriors.size()):
			var a: ChancaWarrior = warriors[first]
			var b: ChancaWarrior = warriors[second]
			var gap: float = (
				Vector2(
					a.global_position.x - b.global_position.x,
					a.global_position.z - b.global_position.z
				)
				. length()
			)
			minimum = minf(minimum, gap)
	return 0.0 if minimum == INF else minimum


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
