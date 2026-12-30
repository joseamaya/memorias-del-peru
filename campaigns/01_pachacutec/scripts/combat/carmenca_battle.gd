class_name CarmencaBattle
extends Node
## La batalla de Carmenca: tres oleadas, vecinos aliados y el estandarte.
##
## No simula un ejército: como mucho 8 chancas por oleada y 6 vecinos. Una
## oleada acaba cuando nadie sigue en pie o los que quedan huyen. Las
## obras de defensa (3.8) quitan un enemigo por oleada cada una, hasta dos; la
## manta de la defensa (3.6) reduce el daño recibido. Perder reinicia la oleada,
## no la partida. Ganar fija `m01_victoria` y cierra la misión.
##
## La batalla no se serializa: si se guarda durante el combate, al cargar se
## vuelve a la etapa 3 antes de empezar.

enum State {
	IDLE,
	WAVE,
	BETWEEN,
	STANDARD,
	FINISHED,
}

## Centro del campamento: el mismo que [method CarmencaOverlook.camp_center].
## El estandarte y el radio de activación cuelgan de aquí, no de un punto
## intermedio. `carmenca_check` comprueba que ambos centros coinciden.
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
## Al caer se vuelve al borde este del campamento, del lado del arrabal y fuera
## del anillo de aparición (13 m): así ningún chanca nace a la espalda. La
## oleada se reinicia y el jugador no tiene que recorrer medio valle.
const DEFEAT_RESPAWN_OFFSET: Vector3 = Vector3(20.0, 0.0, 0.0)
const DEFEAT_RESPAWN_YAW: float = PI * 0.5
## La honda no alcanza a menos de 3 m y los chancas se detienen a 1,15 m. La
## batalla empieza con la porra para que el primer golpe sea posible.
const START_WEAPON_INDEX: int = 1
const WAVES: Array[int] = [4, 6, 8]
const MAX_WORKS_BONUS: int = 2
const ALLY_COUNT: int = AlliedFormation.SLOT_COUNT
## Dentro del campamento: el mirador, a 42 m, se descubre antes.
const TRIGGER_RADIUS: float = 30.0
const WAVE_DELAY: float = 4.0
const STANDARD_RADIUS: float = 3.5
const MANTA_SCALE: float = 0.85
const DEFEAT_DELAY: float = 2.5
## Como mucho 8 chancas a la vista, contando a los que aún corren.
const MAX_CHANCAS: int = 8
const MORALE_RULES: MoraleRules = preload(
	"res://campaigns/01_pachacutec/data/batalla/chancas_moral.tres"
)
## Huyen cuesta arriba, por el camino principal hacia el oeste.
const FLEE_GOAL: Vector3 = Vector3(600.0, 0.0, 120.0)
const MISSION_FLAG: StringName = &"m04_etapa"
const VICTORY_FLAG: StringName = &"m01_victoria"
const MANTA_FLAG: StringName = &"s01_manta"

var _world: RegionWorld = null
var _works: DefenseWorks = null
var _director: EncounterDirector = null
var _morale: GroupMorale = null
var _standard: Node3D = null
var _tents: Array[CampLayout.Tent] = []
var _enemies: Array[ChancaWarrior] = []
var _allies: Array[AlliedWarrior] = []
var _state: State = State.IDLE
var _wave: int = 0
var _next_wave: int = 0
var _delay: float = 0.0
var _last_alive: int = -1


func setup(world: RegionWorld, works: DefenseWorks) -> void:
	_world = world
	_works = works
	_tents = CampLayout.tents(CAMP)
	_director = EncounterDirector.new()
	_director.name = "Director"
	_director.max_attackers = 2
	_director.separation_distance = 1.5
	add_child(_director)
	_morale = GroupMorale.new()
	_morale.name = "Morale"
	_morale.rules = MORALE_RULES
	add_child(_morale)
	_build_standard()
	var combat: PlayerCombat = _combat()
	if combat != null:
		combat.died.connect(_on_player_died)
	# Una partida cargada después de ganar no debe volver a empezar la batalla.
	if _has_flag(VICTORY_FLAG):
		_state = State.FINISHED


func is_active() -> bool:
	return _state == State.WAVE or _state == State.BETWEEN or _state == State.STANDARD


func is_finished() -> bool:
	return _state == State.FINISHED


func get_state() -> int:
	return int(_state)


func get_wave() -> int:
	return _wave


func get_enemy_count() -> int:
	return _alive_enemies()


func get_ally_count() -> int:
	return _allies.size()


func get_standard_position() -> Vector3:
	return _standard.global_position if _standard != null else CAMP


## Arranca sin esperar a que el jugador llegue. Para pruebas y capturas.
func force_start() -> void:
	if _state != State.IDLE or _has_flag(VICTORY_FLAG):
		return
	_start()


func _process(delta: float) -> void:
	match _state:
		State.IDLE:
			_check_trigger()
		State.WAVE:
			_refresh_status()
			if _alive_enemies() == 0:
				_on_wave_cleared()
		State.BETWEEN:
			_delay -= delta
			if _delay <= 0.0 and _has_room(_next_wave):
				_start_wave(_next_wave)
		State.STANDARD:
			_check_standard()


func _check_trigger() -> void:
	if _world == null:
		return
	var state: WorldStateService = WorldStateService.instance()
	var player: PlayerFPS = _world.get_player()
	if state == null or player == null:
		return
	if state.get_flag(MISSION_FLAG) < 1 or state.get_flag(VICTORY_FLAG) != 0:
		return
	var flat: Vector2 = Vector2(
		player.global_position.x - CAMP.x, player.global_position.z - CAMP.z
	)
	if flat.length() <= TRIGGER_RADIUS:
		_start()


func _start() -> void:
	var combat: PlayerCombat = _combat()
	if combat == null:
		return
	combat.set_armed(true)
	combat.select_weapon(START_WEAPON_INDEX)
	combat.set_damage_scale(MANTA_SCALE if _has_flag(MANTA_FLAG) else 1.0)
	_spawn_allies()
	_subtitle(&"PCH_BATALLA_ALIADOS")
	_hint(&"PCH_BATALLA_ARMA")
	_start_wave(1)


func _start_wave(index: int) -> void:
	_wave = index
	_state = State.WAVE
	_last_alive = -1
	var count: int = _wave_count(index)
	var group: Array[EnemyCombatant] = []
	for slot: int in count:
		group.append(_spawn_enemy(slot, count).combatant)
	_morale.begin(group, _built_works())
	_subtitle(&"PCH_BATALLA_OLEADA", index)
	_refresh_status()


func _built_works() -> int:
	return _works.get_built_count() if _works != null else 0


func _wave_count(index: int) -> int:
	return maxi(1, WAVES[index - 1] - mini(_built_works(), MAX_WORKS_BONUS))


func _has_room(index: int) -> bool:
	return _enemies.size() + _wave_count(index) <= MAX_CHANCAS


## Por dónde corre quien huye desde [param from].
func get_flee_path(from: Vector3) -> PackedVector3Array:
	var goal: Vector3 = Vector3(FLEE_GOAL.x, _ground(FLEE_GOAL.x, FLEE_GOAL.z), FLEE_GOAL.z)
	return FleeRun.path_between(_world, from, goal)


func _spawn_enemy(slot: int, count: int) -> ChancaWarrior:
	var player: PlayerFPS = _world.get_player()
	var origin: Vector3 = player.global_position if player != null else CAMP
	var point: Vector3 = CarmencaSpawn.offset(CAMP, slot, count, origin, _tents)
	point.y = _ground(point.x, point.z) + 0.05
	var warrior: ChancaWarrior = ChancaWarrior.new()
	warrior.name = "Chanca_%d_%d" % [_wave, slot]
	_world.add_child(warrior)
	warrior.setup(_world.get_player(), _combat(), point)
	# La oleada asalta el campamento: el ancla es el estandarte y la guardia
	# decide hasta dónde persigue. Fuera de 60 m, el chanca vuelve al campamento
	# a su puesto del anillo, no al mismo punto que toda la oleada.
	warrior.set_anchor(CAMP, slot, count)
	warrior.set_obstacles(_tents, slot)
	warrior.set_director(_director)
	warrior.set_morale(MORALE_RULES.loss_per_damage, get_flee_path)
	warrior.tree_exited.connect(_forget_enemy.bind(warrior))
	_enemies.append(warrior)
	return warrior


func _spawn_allies() -> void:
	var player: PlayerFPS = _world.get_player()
	if player == null:
		return
	var forward: Vector3 = -player.global_transform.basis.z
	var spots: Array[Vector3] = AlliedFormation.follow_spots(
		player.global_position, forward, _tents
	)
	for slot: int in ALLY_COUNT:
		var point: Vector3 = spots[slot]
		point.y = _ground(point.x, point.z) + 0.05
		var ally: AlliedWarrior = AlliedWarrior.new()
		ally.name = "Aliado_%d" % slot
		_world.add_child(ally)
		ally.setup(player, point, slot)
		ally.set_obstacles(_tents)
		_allies.append(ally)


func _on_wave_cleared() -> void:
	if _wave < WAVES.size():
		_next_wave = _wave + 1
		_state = State.BETWEEN
		_delay = WAVE_DELAY
		# Sin texto si cayeron todos: la oleada siguiente ya se anuncia sola.
		if _morale.is_broken():
			_subtitle(&"PCH_BATALLA_HUYEN")
		return
	_state = State.STANDARD
	_subtitle(&"PCH_BATALLA_ESTANDARTE")
	_refresh_status()


func _check_standard() -> void:
	var player: PlayerFPS = _world.get_player()
	if player == null or _standard == null:
		return
	var flat: Vector2 = Vector2(
		player.global_position.x - _standard.global_position.x,
		player.global_position.z - _standard.global_position.z
	)
	if flat.length() <= STANDARD_RADIUS:
		_victory()


func _victory() -> void:
	_state = State.FINISHED
	var state: WorldStateService = WorldStateService.instance()
	if state != null:
		state.set_flag(VICTORY_FLAG, 1)
	_subtitle(&"PCH_BATALLA_VICTORIA")
	var combat: PlayerCombat = _combat()
	if combat != null:
		combat.set_armed(false)
		combat.set_damage_scale(1.0)
		# La salud no se regenera: sin esto, quien gana con poca vida recorre
		# el resto de la región con la viñeta roja de herido. Tras la batalla
		# el barrio atiende al jugador, como hace la derrota al reaparecer.
		combat.revive()
	_clear_allies()
	var hud: PlayerHud = _hud()
	if hud != null:
		hud.set_status("")


func _on_player_died() -> void:
	if _state != State.WAVE and _state != State.STANDARD:
		return
	_clear_enemies()
	_state = State.BETWEEN
	_next_wave = maxi(_wave, 1)
	_delay = DEFEAT_DELAY
	_last_alive = -1
	_subtitle(&"PCH_BATALLA_DERROTA")
	var combat: PlayerCombat = _combat()
	if combat != null:
		combat.revive()
		combat.set_armed(true)
	_defeat_respawn()
	# Los aliados se rehacen aquí: se quedaban donde cayó el jugador.
	_clear_allies()
	_spawn_allies()
	var hud: PlayerHud = _hud()
	if hud != null:
		hud.set_status("")


func _defeat_respawn() -> void:
	var player: PlayerFPS = _world.get_player()
	if player == null:
		return
	var point: Vector3 = CAMP + DEFEAT_RESPAWN_OFFSET
	point.y = _ground(point.x, point.z) + 0.2
	player.global_position = point
	# Mirando al estandarte: desde el borde este el frente es -X.
	player.rotation.y = DEFEAT_RESPAWN_YAW


func _refresh_status() -> void:
	var alive: int = _alive_enemies()
	if alive == _last_alive:
		return
	_last_alive = alive
	var hud: PlayerHud = _hud()
	if hud == null:
		return
	if alive <= 0:
		hud.set_status("")
		return
	hud.set_status(tr("PCH_BATALLA_ESTADO") % [alive, _wave])


func _alive_enemies() -> int:
	var count: int = 0
	for enemy: ChancaWarrior in _enemies:
		if enemy.is_fighting():
			count += 1
	return count


## Saca al chanca de la lista antes de que se libere. Sin esto, la lista
## conserva referencias muertas y recorrerla lanza un error al caer varios.
func _forget_enemy(enemy: ChancaWarrior) -> void:
	_enemies.erase(enemy)


func _clear_enemies() -> void:
	for enemy: ChancaWarrior in _enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_enemies.clear()


func _clear_allies() -> void:
	for ally: AlliedWarrior in _allies:
		if is_instance_valid(ally):
			ally.queue_free()
	_allies.clear()


func _build_standard() -> void:
	_standard = CampStandard.new()
	_standard.name = "Estandarte"
	_standard.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.z), CAMP.z)
	add_child(_standard)


func _has_flag(flag: StringName) -> bool:
	var state: WorldStateService = WorldStateService.instance()
	return state != null and state.has_flag(flag)


func _combat() -> PlayerCombat:
	return _world.get_player_combat() if _world != null else null


func _hud() -> PlayerHud:
	return _world.get_player_hud() if _world != null else null


func _ground(x: float, z: float) -> float:
	return _world.get_region().height_at(x, z) if _world != null else 0.0


func _subtitle(key: StringName, wave: int = 0) -> void:
	var hud: PlayerHud = _hud()
	if hud == null:
		return
	# Un aviso de la batalla no espera a los atrasados; el número de oleada, sí.
	if wave == 0:
		hud.clear_subtitle()
	hud.show_subtitle(tr(String(key)) % wave if wave > 0 else tr(String(key)), 5.0)


func _hint(key: StringName) -> void:
	var hud: PlayerHud = _hud()
	if hud != null:
		hud.show_hint(tr(String(key)), 7.0)
