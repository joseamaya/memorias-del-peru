extends SceneTree
## Cierra la batalla de Carmenca sin que el jugador golpee: los aliados deben
## resolver las tres oleadas alrededor de las tiendas.
##
## `carmenca_check` mata a los chancas por código, así que no ve los atascos de
## movimiento. Este recorrido deja al jugador quieto y con salud alta, juega la
## batalla completa con dos obras (2, 4 y 6 chancas) y exige cerrar las tres
## oleadas en un tiempo acotado. También comprueba que los aliados ya no se apilan.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 600
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
const BUILT_WORKS: int = 2
const ALLIES: int = AlliedFormation.SLOT_COUNT
const MAX_SECONDS: float = 90.0
## Tras la última oleada se deja asentar el grupo y se muestrea un rato: una
## separación de un solo fotograma no vale.
const POST_BATTLE_SECONDS: float = 10.0
const STILL_SAMPLE_SECONDS: float = 3.0
const MAX_ALLY_DRIFT: float = 0.35
## Un temblor recorre mucho sin desplazarse: cuentan recorrido y reversos.
const MAX_ALLY_PATH: float = 0.30
const MAX_ALLY_REVERSALS: int = 6
const MIN_ALLY_GAP: float = 0.9
## Contacto de dos cápsulas de 0,38 m: por debajo hay solapamiento real.
const MIN_ALLY_CONTACT: float = AlliedWarrior.BODY_RADIUS * 2.0
## Un fotograma de tránsito no es una estancia: el aliado puede cambiar de
## seguir a combatir entre su lógica y la comprobación. El defecto medido antes
## del arreglo era de 641 fotogramas-aliado; se toleran dos.
const MAX_TENT_TRANSIT_FRAMES: int = 2
## Un hueco bajo 0,9 m se tolera mientras sea un cruce breve. Al huir un chanca,
## dos aliados buscan a la vez al mismo rival y se cruzan 0,27 s sin tocarse.
const COMBAT_GAP_GRACE_SECONDS: float = 0.4
## Posición original del fallo: jugador quieto a 8 m del campamento.
const CAMP_QUIET_POINT: Vector3 = CAMP + Vector3(8.0, 0.0, 0.0)
const TENT_MARGIN: float = 0.1
## Gracia antes de exigir que la oleada haya roto la formación y avanzado.
const IDLE_GRACE_SECONDS: float = 1.5
const WAVE_SIZES: Array[int] = [2, 4, 6]


## Resultado de una ventana de quietud.
class Stillness:
	var settled: bool = true
	var separated: bool = true
	var outside: bool = true
	var path: float = 0.0
	var reversals: int = 0
	var net: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("carmenca_flow_check")
	var manager: SaveManagerService = SaveManagerService.instance()
	var state: WorldStateService = WorldStateService.instance()
	var campaign: CampaignStateService = CampaignStateService.instance()
	var steps: CheckSteps = CheckSteps.new()
	steps.check("servicios disponibles", state != null and campaign != null and manager != null)
	if not steps.is_ok():
		steps.report("CARMENCA_FLOW")
		quit(1)
		return
	_clear_campaign(manager)
	state.clear()
	campaign.clear()
	var world: RegionWorld = _spawn()
	steps.check("mundo instanciado", world != null)
	if world == null:
		steps.report("CARMENCA_FLOW")
		quit(1)
		return
	steps.check("mundo listo", await _wait_ready(world))
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_FLOW")
		quit(1)
		return
	var session: CampaignSession = world.get_session()
	var battle: CarmencaBattle = session.get_battle() if session != null else null
	var works: DefenseWorks = session.get_defense_works() if session != null else null
	var combat: PlayerCombat = world.get_player_combat()
	var player: PlayerFPS = world.get_player()
	var region: CampaignRegion = world.get_region()
	steps.check("batalla, obras, combate y jugador", battle != null and works != null)
	steps.check("combate y región", combat != null and player != null and region != null)
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_FLOW")
		quit(1)
		return

	# Etapa 3 y dos obras: la oleada final queda en seis chancas.
	state.set_flag(&"m01_agua", 1)
	state.set_flag(&"m01_lana", 1)
	state.set_flag(&"m01_maiz", 1)
	state.set_flag(&"m01_pirca", 1)
	MissionSkip.finish_news()
	MissionSkip.decide_sister()
	await _wait_seconds(0.2)
	state.set_flag(&"m01_queda", 1)
	await _wait_seconds(0.2)
	steps.check("misión de Carmenca", state.get_flag(&"m04_etapa") == 1)
	for id: StringName in [&"defensa_1", &"defensa_2"]:
		var spot: ChangeInteractable = works.get_spot(id)
		if spot != null and spot.is_available():
			spot.interact(player)
		await process_frame
	steps.check("dos obras construidas", works.get_built_count() == BUILT_WORKS)
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_FLOW")
		quit(1)
		return

	# El jugador no ataca ni muere: la oleada debe caer por los aliados.
	if combat.character != null:
		combat.character.max_health = 100000.0
		combat.character.health = 100000.0
	# A 8 m del campamento: la posición original del fallo. El jugador queda
	# quieto en terreno abierto y la formación de espera cae detrás de él. Sigue
	# fuera del radio de victoria (3,5 m).
	var tents: Array[CampLayout.Tent] = CampLayout.tents(CAMP)
	var point: Vector3 = CAMP_QUIET_POINT
	player.global_position = Vector3(point.x, region.height_at(point.x, point.z) + 0.3, point.z)
	player.rotation.y = 0.0
	battle.force_start()
	steps.check("batalla activa", battle.is_active())
	steps.check("seis aliados", battle.get_ally_count() == ALLIES)
	if not steps.is_ok():
		world.queue_free()
		await process_frame
		steps.report("CARMENCA_FLOW")
		quit(1)
		return

	var started_ms: int = Time.get_ticks_msec()
	var seen: Array[int] = [0, 0, 0, 0]
	var cleared: bool = false
	var combat_gap: float = INF
	var combat_gap_low: float = 0.0
	var combat_gap_low_max: float = 0.0
	var combat_contact: bool = false
	var quiet_path: float = 0.0
	var quiet_reversals: int = 0
	var back_gap: float = INF
	var idle_found: bool = false
	var inside_combat_frames: int = 0
	var wave_since: Dictionary = {}
	var last_gap_ms: int = Time.get_ticks_msec()
	var deadline: float = float(Time.get_ticks_msec()) + MAX_SECONDS * 1000.0
	while float(Time.get_ticks_msec()) < deadline:
		var wave: int = battle.get_wave()
		var alive: int = battle.get_enemy_count()
		if wave > 0 and wave < seen.size() and alive > seen[wave]:
			seen[wave] = alive
		if wave > 0 and not wave_since.has(wave):
			wave_since[wave] = Time.get_ticks_msec()
		elif wave > 0 and not idle_found:
			var since: int = wave_since[wave]
			var wave_elapsed: float = float(Time.get_ticks_msec() - since) / 1000.0
			if wave_elapsed >= IDLE_GRACE_SECONDS and _idle_enemy_count() > 0:
				idle_found = true
		# Solo se mide la separación mientras hay enemigos vivos: entre oleadas
		# los aliados siguen al jugador y cruzan cerca de las tiendas, y eso no
		# es apilamiento de combate. La quietud se mide aparte, al final. Se
		# muestrea por fotograma de física: a 0,1 s un cruce de 0,58 m podía
		# caer entre dos muestras.
		var gap_now: int = Time.get_ticks_msec()
		var gap_delta: float = float(gap_now - last_gap_ms) / 1000.0
		last_gap_ms = gap_now
		var in_combat: bool = (
			battle.get_state() == CarmencaBattle.State.WAVE and battle.get_enemy_count() > 0
		)
		if in_combat:
			# Solo cuenta aliados con objetivo: un seguidor puede estar un
			# fotograma dentro mientras sale; la quietud exige 0 a los 10 s.
			for node: Node in get_nodes_in_group(&"allied_warrior"):
				var ally: AlliedWarrior = node as AlliedWarrior
				if ally == null:
					continue
				var enemy: ChancaWarrior = ally._nearest_enemy()
				if enemy != null and CampAvoidance.inside_any(ally.global_position, tents, 0.0):
					inside_combat_frames += 1
			var gap: float = _min_ally_gap()
			combat_gap = minf(combat_gap, gap)
			if gap < MIN_ALLY_GAP:
				combat_gap_low += gap_delta
			else:
				combat_gap_low = 0.0
			combat_gap_low_max = maxf(combat_gap_low_max, combat_gap_low)
			if gap < MIN_ALLY_CONTACT - 0.01:
				combat_contact = true
		else:
			combat_gap_low = 0.0
		if battle.get_state() == CarmencaBattle.State.STANDARD:
			cleared = true
			break
		await physics_frame
	var elapsed: float = float(Time.get_ticks_msec() - started_ms) / 1000.0
	steps.check("tres oleadas cerradas", cleared)
	steps.check("oleada 1 con dos chancas", seen[1] == WAVE_SIZES[0])
	steps.check("oleada 2 con cuatro chancas", seen[2] == WAVE_SIZES[1])
	steps.check("oleada 3 con seis chancas", seen[3] == WAVE_SIZES[2])
	steps.check("ningún chanca espera fuera de alcance", not idle_found)
	steps.check("aliados separados en combate", combat_gap_low_max <= COMBAT_GAP_GRACE_SECONDS)
	steps.check("aliados sin solaparse en combate", not combat_contact)
	steps.check(
		"aliados sin estancia en tiendas en combate",
		inside_combat_frames <= MAX_TENT_TRANSIT_FRAMES
	)
	if cleared:
		await create_timer(POST_BATTLE_SECONDS).timeout
		var camp_stillness: Stillness = await _probe_stillness(STILL_SAMPLE_SECONDS, tents)
		quiet_path = maxf(quiet_path, camp_stillness.path)
		quiet_reversals = maxi(quiet_reversals, camp_stillness.reversals)
		steps.check("aliados quietos a 8 m del campamento", camp_stillness.settled)
		steps.check("aliados separados a 8 m del campamento", camp_stillness.separated)
		steps.check("aliados fuera de las tiendas a 8 m", camp_stillness.outside)
		# Segunda posición del fallo: la tienda 7 a la espalda, con los seis
		# huecos de formación dentro de su huella.
		var tent: CampLayout.Tent = tents[7]
		var tent_point: Vector3 = tent.center + Vector3(-4.0, 0.0, 0.0)
		player.global_position = Vector3(
			tent_point.x, region.height_at(tent_point.x, tent_point.z) + 0.3, tent_point.z
		)
		player.rotation.y = PI * 0.5
		await create_timer(POST_BATTLE_SECONDS).timeout
		var tent_stillness: Stillness = await _probe_stillness(STILL_SAMPLE_SECONDS, tents)
		quiet_path = maxf(quiet_path, tent_stillness.path)
		quiet_reversals = maxi(quiet_reversals, tent_stillness.reversals)
		steps.check("aliados quietos junto a la tienda 7", tent_stillness.settled)
		steps.check("aliados separados junto a la tienda 7", tent_stillness.separated)
		steps.check("aliados fuera de las tiendas junto a la tienda 7", tent_stillness.outside)
		# Retroceso (F4 4.1.8): de espaldas, el jugador no atraviesa la formación.
		BackwardWalk.place(player, region, CAMP)
		await create_timer(POST_BATTLE_SECONDS).timeout
		back_gap = await BackwardWalk.closest_ally(self, player, _ally_positions)
		steps.check("no atraviesa a los aliados al retroceder", back_gap >= BackwardWalk.MIN_GAP)
		await create_timer(POST_BATTLE_SECONDS).timeout
		var back_stillness: Stillness = await _probe_stillness(STILL_SAMPLE_SECONDS, tents)
		steps.check("aliados quietos tras retroceder", back_stillness.settled)
		steps.check("aliados separados tras retroceder", back_stillness.separated)
	print(
		"CARMENCA_FLOW cerrada=",
		cleared,
		" segundos=%.1f" % elapsed,
		" hueco_min=%.2f" % combat_gap,
		" hueco_bajo=%.2fs" % combat_gap_low_max,
		" recorrido_max=%.2f" % quiet_path,
		" reversos_max=%d" % quiet_reversals,
		" hueco_retroceso=%.2f" % back_gap,
		" dentro_tiendas_combate=%d" % inside_combat_frames,
		" oleadas=",
		seen,
		" enemigos=",
		battle.get_enemy_count(),
		" aliados=",
		battle.get_ally_count()
	)
	world.queue_free()
	state.clear()
	campaign.clear()
	_clear_campaign(manager)
	await process_frame
	await process_frame
	var ok: bool = steps.is_ok()
	steps.report("CARMENCA_FLOW")
	quit(0 if ok else 1)


func _probe_stillness(seconds: float, tents: Array[CampLayout.Tent]) -> Stillness:
	var report: Stillness = Stillness.new()
	var start: Array[Vector3] = _ally_positions()
	if start.size() != ALLIES:
		report.settled = false
		return report
	var previous: Array[Vector3] = start.duplicate()
	var last_step: Array[Vector2] = []
	var traveled: Array[float] = []
	var reversals: Array[int] = []
	for _slot: int in ALLIES:
		last_step.append(Vector2.ZERO)
		traveled.append(0.0)
		reversals.append(0)
	var sample_deadline: float = float(Time.get_ticks_msec()) + seconds * 1000.0
	while float(Time.get_ticks_msec()) < sample_deadline:
		await physics_frame
		var positions: Array[Vector3] = _ally_positions()
		if positions.size() != ALLIES:
			report.settled = false
			return report
		for index: int in positions.size():
			var movement: Vector2 = Vector2(
				positions[index].x - previous[index].x, positions[index].z - previous[index].z
			)
			traveled[index] += movement.length()
			if (
				movement.length() > 0.001
				and last_step[index].length() > 0.001
				and movement.dot(last_step[index]) < 0.0
			):
				reversals[index] += 1
			last_step[index] = movement
			previous[index] = positions[index]
		if _min_gap(positions) < MIN_ALLY_GAP:
			report.separated = false
		for position: Vector3 in positions:
			if not CampAvoidance.is_clear(position, tents, TENT_MARGIN):
				report.outside = false
	for index: int in ALLIES:
		report.path = maxf(report.path, traveled[index])
		report.reversals = maxi(report.reversals, reversals[index])
		report.net = maxf(report.net, _flat_distance(start[index], previous[index]))
	if report.path > MAX_ALLY_PATH or report.reversals > MAX_ALLY_REVERSALS:
		report.settled = false
	if report.net > MAX_ALLY_DRIFT:
		report.settled = false
	return report


func _ally_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for node: Node in get_nodes_in_group(&"allied_warrior"):
		var ally: AlliedWarrior = node as AlliedWarrior
		if ally != null:
			positions.append(ally.global_position)
	return positions


func _min_ally_gap() -> float:
	return _min_gap(_ally_positions())


func _min_gap(positions: Array[Vector3]) -> float:
	var gap: float = INF
	for first: int in positions.size():
		for second: int in range(first + 1, positions.size()):
			gap = minf(gap, _flat_distance(positions[first], positions[second]))
	return gap


func _idle_enemy_count() -> int:
	var count: int = 0
	for node: Node in get_nodes_in_group(&"chanca_warrior"):
		var warrior: ChancaWarrior = node as ChancaWarrior
		if warrior == null or warrior.is_dead() or warrior.combatant == null:
			continue
		if warrior.combatant.intent == EnemyCombatant.Intent.IDLE:
			count += 1
	return count


func _flat_distance(first: Vector3, second: Vector3) -> float:
	return Vector2(first.x - second.x, first.z - second.z).length()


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
