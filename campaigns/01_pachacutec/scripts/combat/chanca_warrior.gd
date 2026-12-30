class_name ChancaWarrior
extends CharacterBody3D
## Guerrero chanca de bloqueo: se acerca, ataca con porra y cae.
##
## Lo instancia [BattleHost], que le pasa el jugador y su combate.
## No conoce la batalla ni el HUD: pide la intención a [EnemyCombatant], se
## mueve sobre el terreno y aplica su golpe al jugador. La malla es una cápsula
## de blockout con un casco de tela, nada definitivo.

signal died(warrior: ChancaWarrior)
signal hit_player(damage: float)

const BODY_RADIUS: float = 0.42
const BODY_HEIGHT: float = 1.75
const SPEED: float = 2.4
## Más que el paso del jugador (3,5) y menos que su carrera (6,5).
const FLEE_SPEED: float = 4.4
## Cada cuánto vuelve a mirar a quién tiene más cerca.
const RIVAL_SECONDS: float = 0.4
const GRAVITY: float = 24.0
const ENEMY_LAYER: int = 8
const HEALTH: float = 60.0
const MORALE: float = 100.0
const CLUB_RANGE: float = 1.8
## Se detiene a esta distancia: el arma alcanza 1,8 m y no debe pegarse al
## jugador ni meterse dentro de la cámara.
const STOP_DISTANCE: float = 1.15
const DEATH_SECONDS: float = 1.4
const APART_SPEED: float = 3.0
const PIT_DEPTH: float = 0.5
## Radio de visión inicial del combatiente. Dentro de la guardia manda la
## guardia: si `think` devuelve IDLE, se fuerza APPROACH porque el jugador
## puede estar a 120 m (los dos en extremos opuestos de los 60 m). Fuera de la
## guardia la decisión la toma [method guard_returns] y el radio no decide.
const ALERT_RADIUS: float = 90.0

var player: PlayerFPS = null
var combat: PlayerCombat = null
var character: CharacterState = null
var combatant: EnemyCombatant = null
var director: EncounterDirector = null
var walk: BattleWalk = BattleWalk.new(Callable())
var march: ChancaMarch = ChancaMarch.new()

var _mesh: MeshInstance3D = null
var _body: CollisionShape3D = null
var _dead: bool = false
var _death_elapsed: float = 0.0
var _tents: Array[CampLayout.Tent] = []
var _side_hint: int = 0
var _guard: ChancaGuard = null
var _ground: Callable = Callable()
var _morale_per_damage: float = 0.0
var _flee_path: Callable = Callable()
var _run: FleeRun = null
var _rival: AlliedWarrior = null
var _since_rival: float = INF


func _ready() -> void:
	collision_layer = ENEMY_LAYER
	# Mundo y jugador: sin la capa del jugador el chanca lo atraviesa.
	collision_mask = 3
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	# Misma cápsula y mismo trimesh que los aliados: 2 cm de recuperación
	# evitan que `move_and_slide` devuelva velocidad cero en una costura.
	safe_margin = 0.02
	_build_body()
	character = CharacterState.new()
	character.name = "CharacterState"
	character.max_health = HEALTH
	character.health = HEALTH
	character.max_morale = MORALE
	character.morale = MORALE
	add_child(character)
	combatant = EnemyCombatant.new()
	combatant.name = "Combatant"
	combatant.team = &"chanca"
	combatant.alert_radius = ALERT_RADIUS
	add_child(combatant)
	combatant.character = character
	combatant.weapon = ChancaBody.club(CLUB_RANGE)
	combatant.defeated.connect(_on_defeated)
	combatant.fled.connect(_on_fled)
	add_to_group(&"chanca_warrior")


## Ata al jugador y a su combate. Debe llamarse después de añadirlo al árbol.
func setup(player_node: PlayerFPS, combat_node: PlayerCombat, at: Vector3) -> void:
	player = player_node
	combat = combat_node
	global_position = at


## Ata al director del encuentro, que reparte fichas de ataque y separa.
func set_director(value: EncounterDirector) -> void:
	director = value
	if director != null:
		director.register(self)


## Fija la zona que guarda: si el jugador se aleja, vuelve a su puesto.
func set_anchor(value: Vector3, slot: int = 0, count: int = 1) -> void:
	_guard = ChancaGuard.new(value, slot, count, _tents)


## De dónde saca la altura del suelo. Lejos del jugador, el terreno no tiene
## colisión y caería a través de él.
func set_ground(value: Callable) -> void:
	_ground = value


## Declara las tiendas que debe rodear. `side_hint` desempata el lado estable.
func set_obstacles(tents: Array[CampLayout.Tent], side_hint: int = 0) -> void:
	_tents = tents
	_side_hint = side_hint
	if _guard != null:
		_guard.refresh(tents)


## Ánimo que le quita cada punto de daño y quién le da la ruta de huida: una
## función que recibe su posición y devuelve los puntos por los que correr.
func set_morale(loss_per_damage: float, flee_path: Callable) -> void:
	_morale_per_damage = loss_per_damage
	_flee_path = flee_path


func is_dead() -> bool:
	return _dead


func is_fleeing() -> bool:
	return not _dead and combatant.is_fleeing()


## ¿Sigue en la pelea? Quien huye ya no cuenta ni se le busca.
func is_fighting() -> bool:
	return not _dead and not combatant.is_fleeing()


## ¿Espera quieto a que alguien se acerque?
func is_waiting() -> bool:
	return march.is_waiting()


func get_health() -> float:
	return character.get_health() if character != null else 0.0


## Golpe recibido. Lo aplica el rayo del jugador o una prueba.
func take_damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	march.wake()
	combatant.take_damage(amount, amount * _morale_per_damage)


func _physics_process(delta: float) -> void:
	if _dead:
		_death_elapsed += delta
		if _death_elapsed >= DEATH_SECONDS:
			queue_free()
		return
	_apply_gravity(delta)
	if player == null or not is_instance_valid(player) or combat == null:
		move_and_slide()
		return
	_pick_rival(delta)
	if is_fighting() and _march():
		move_and_slide()
		return
	var to_target: Vector3 = _rival_position() - global_position
	to_target.y = 0.0
	var distance: float = to_target.length()
	var direction: Vector3 = to_target.normalized() if distance > 0.01 else Vector3.FORWARD
	var intent: int = combatant.think(delta, distance, true)
	# Fuera de su zona vuelve a su puesto, salvo que tenga a un vecino a mano.
	# La moral manda: quien huye, sigue huyendo.
	if _guard != null and intent != EnemyCombatant.Intent.FLEE and not combatant.is_down():
		if _guard.is_outside(player.global_position) and not _has_rival():
			_return_to_post()
			return
		# La zona manda sobre la visión: un chanca en el borde contrario puede
		# estar a 120 m del jugador y `think` devolver IDLE.
		if intent == EnemyCombatant.Intent.IDLE:
			intent = EnemyCombatant.Intent.APPROACH
			combatant.intent = EnemyCombatant.Intent.APPROACH
	match intent:
		EnemyCombatant.Intent.APPROACH:
			# Se acerca, pero se detiene antes de tocar al jugador.
			if distance > STOP_DISTANCE:
				var heading: Vector3 = walk.heading(global_position, _rival_position(), delta)
				velocity.x = heading.x * SPEED
				velocity.z = heading.z * SPEED
			else:
				velocity.x = 0.0
				velocity.z = 0.0
		EnemyCombatant.Intent.ATTACK:
			velocity.x = 0.0
			velocity.z = 0.0
			_face(direction)
			_strike(distance)
		EnemyCombatant.Intent.FLEE:
			_flee(delta, -direction)
		_:
			velocity.x = 0.0
			velocity.z = 0.0
	_keep_apart()
	_avoid_obstacles()
	move_and_slide()


## Corre por la ruta de huida; sin ruta, en contra del jugador.
func _flee(delta: float, away: Vector3) -> void:
	var heading: Vector3 = _run.direction(global_position, delta) if _run != null else Vector3.ZERO
	if heading.is_zero_approx():
		heading = away
	velocity.x = heading.x * FLEE_SPEED
	velocity.z = heading.z * FLEE_SPEED
	_face(heading)
	var distance: float = global_position.distance_to(player.global_position)
	if _run != null and _run.is_over(distance, _on_screen()):
		queue_free()


func _on_screen() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(global_position + Vector3.UP)


func _on_fled() -> void:
	# Al huir no lo frenan ni el jugador ni las fichas de ataque.
	collision_mask = 1
	if director != null:
		director.unregister(self)
	var path: PackedVector3Array = PackedVector3Array()
	if _flee_path.is_valid():
		path = _flee_path.call(global_position)
	_run = FleeRun.new(path)


func _return_to_post() -> void:
	var heading: Vector3 = _guard.heading(global_position)
	velocity.x = heading.x * SPEED
	velocity.z = heading.z * SPEED
	_face(heading)
	combatant.intent = EnemyCombatant.Intent.APPROACH
	_avoid_obstacles()
	move_and_slide()


## Espera, baja por el camino o cae al foso. Devuelve si sigue en ello.
func _march() -> bool:
	march.notice(global_position.distance_to(_rival_position()))
	if march.is_over():
		return false
	if march.has_fallen(global_position):
		_fall_into_pit()
		return true
	var heading: Vector3 = march.heading(global_position)
	velocity.x = heading.x * ChancaMarch.SPEED
	velocity.z = heading.z * ChancaMarch.SPEED
	_face(heading)
	if not march.is_doomed():
		_keep_apart()
		_avoid_obstacles()
	return true


## Cae entre las púas y ya no se levanta.
func _fall_into_pit() -> void:
	velocity = Vector3.ZERO
	take_damage(character.max_health)
	create_tween().tween_property(self, "position:y", position.y - PIT_DEPTH, 0.3)


## Sin esto, media docena llega a la entrada metida en el mismo sitio.
func _keep_apart() -> void:
	if director != null and is_fighting():
		velocity += director.separation(self) * APART_SPEED


## Rodea las tiendas sin cambiar la velocidad vertical que aplica la gravedad.
func _avoid_obstacles() -> void:
	if _tents.is_empty():
		return
	var adjusted: Vector3 = CampAvoidance.steer(
		velocity, global_position, _tents, BODY_RADIUS, _side_hint
	)
	velocity.x = adjusted.x
	velocity.z = adjusted.z


## El rival es quien tenga más cerca: el jugador o un vecino en pie.
func _pick_rival(delta: float) -> void:
	_since_rival += delta
	if _since_rival < RIVAL_SECONDS and (_rival == null or _has_rival()):
		return
	_since_rival = 0.0
	_rival = null
	var best: float = global_position.distance_to(player.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"allied_warrior"):
		var ally: AlliedWarrior = node as AlliedWarrior
		var distance: float = global_position.distance_to(ally.global_position)
		if ally.is_standing() and distance < best and _is_in_zone(ally.global_position):
			_rival = ally
			best = distance


func _is_in_zone(at: Vector3) -> bool:
	return _guard == null or ChancaGuard.within(at, _guard.anchor)


func _has_rival() -> bool:
	return is_instance_valid(_rival) and _rival.is_standing()


func _rival_position() -> Vector3:
	return _rival.global_position if _has_rival() else player.global_position


## Contra el jugador se piden fichas; contra un vecino, cada uno a lo suyo.
func _strike(distance: float) -> void:
	if distance > CLUB_RANGE:
		return
	if _has_rival():
		if combatant.can_attack():
			_rival.take_damage(combatant.try_attack(distance))
		return
	if not _can_attack_now():
		return
	var damage: float = combatant.try_attack(distance)
	if damage > 0.0 and not combat.is_dead():
		combat.take_damage(damage)
		hit_player.emit(damage)
	if director != null:
		director.release_token(self)


## Con director, solo dos chancas atacan a la vez.
func _can_attack_now() -> bool:
	if not combatant.can_attack():
		return false
	if director == null:
		return true
	return director.request_token(self)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
		return
	velocity.y -= GRAVITY * delta
	if _ground.is_valid():
		var floor_at: Vector3 = _ground.call(global_position)
		if global_position.y < floor_at.y:
			global_position.y = floor_at.y
			velocity.y = 0.0


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.001:
		return
	var yaw: float = atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, yaw, 0.2)


func _on_defeated() -> void:
	if _dead:
		return
	_dead = true
	_death_elapsed = 0.0
	collision_layer = 0
	if director != null:
		director.unregister(self)
	if _body != null:
		_body.disabled = true
	if _mesh != null:
		var tween: Tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(_mesh, "rotation_degrees:x", 88.0, 0.5)
		tween.tween_property(_mesh, "position:y", 0.25, 0.5)
	died.emit(self)


func _build_body() -> void:
	_mesh = ChancaBody.build(self, BODY_RADIUS, BODY_HEIGHT)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Body"
	var box: CapsuleShape3D = CapsuleShape3D.new()
	box.radius = BODY_RADIUS
	box.height = BODY_HEIGHT
	shape.shape = box
	shape.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	_body = shape
	add_child(shape)
