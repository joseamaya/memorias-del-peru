class_name AlliedWarrior
extends CharacterBody3D
## Vecino que sale a la defensa junto al jugador.
##
## Versión mínima y legible: busca al chanca más cercano, se le acerca y golpea.
## Si no queda ninguno, vuelve junto al jugador. No muere: cuando recibe
## demasiado se retira herido y se sienta en el refugio hasta el momento
## siguiente.

signal wounded(ally: AlliedWarrior)

const BODY_RADIUS: float = 0.38
const BODY_HEIGHT: float = 1.72
const GRAVITY: float = 24.0
const ALLY_LAYER: int = 16
const ATTACK_RANGE: float = 1.8
const WOUNDED_SPEED: float = 1.9
const STOP_DISTANCE: float = 1.25
## Más lejos que esto de quien sigue, va por la ruta.
const ROUTE_DISTANCE: float = 12.0
## A quien tiene encima le pega aunque esté fuera de su puesto.
const OWN_REACH: float = 3.0
const BODY_COLOR: Color = Color(0.30, 0.45, 0.55)
const HEAD_COLOR: Color = Color(0.60, 0.52, 0.38)

var player: PlayerFPS = null
var rules: LineRules = LineRules.new()
var walk: BattleWalk = BattleWalk.new(Callable())
## Solo quien recibió piedras en la pausa.
var sling: AllySling = null

var _mesh: MeshInstance3D = null
var _head: MeshInstance3D = null
var _cooldown: float = 0.0
var _taken: float = 0.0
var _is_wounded: bool = false
var _retreat_path: Callable = Callable()
var _retreat: FleeRun = null
var _slot: int = 0
var _post: Vector3 = Vector3.ZERO
var _post_forward: Vector3 = Vector3.FORWARD
var _hold_radius: float = 0.0
var _tents: Array[CampLayout.Tent] = []
var _formation_forward: Vector3 = Vector3.FORWARD
var _last_player_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	collision_layer = ALLY_LAYER
	collision_mask = 3
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	# La cápsula sobre el trimesh de Terrain3D se engancha en algunas costuras
	# con el margen por defecto (1 mm): `move_and_slide` devuelve velocidad cero
	# aunque el aliado quiera avanzar. Con 2 cm la recuperación lo despega sin
	# un salto visible; con 5 cm ya se ve un salto vertical.
	safe_margin = 0.02
	_build_body()
	_ignore_tent_collisions()
	add_to_group(&"allied_warrior")


func setup(player_node: PlayerFPS, at: Vector3, slot: int = 0) -> void:
	player = player_node
	global_position = at
	_slot = slot
	if player_node != null:
		_formation_forward = -player_node.global_transform.basis.z
		_last_player_position = player_node.global_position


## Declara las tiendas que debe rodear.
func set_obstacles(tents: Array[CampLayout.Tent]) -> void:
	_tents = tents
	_ignore_tent_collisions()


## La colisión del cono atraparía a un aliado empujado dentro: la evitación es
## la que lo mantiene fuera, pero la excepción le permite salir si ya está
## dentro. Sin esto, `move_and_slide` lo dejaba clavado en el borde.
func _ignore_tent_collisions() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"camp_tent"):
		var body: StaticBody3D = node as StaticBody3D
		if body != null:
			add_collision_exception_with(body)


## Aguante de la línea y quién da la ruta al refugio: una función que recibe la
## posición y el hueco y devuelve los puntos.
func set_line(value: LineRules, retreat_path: Callable) -> void:
	rules = value
	_retreat_path = retreat_path


## Sostiene un puesto: solo pelea con quien se acerque a él.
func hold(at: Vector3, forward: Vector3, radius: float) -> void:
	_post = at
	_post_forward = forward
	_hold_radius = radius


## Deja el puesto y acompaña al jugador.
func release() -> void:
	_hold_radius = 0.0


func is_standing() -> bool:
	return not _is_wounded


## ¿Ha llegado herido al refugio?
func is_seated() -> bool:
	return _is_wounded and _mesh.scale.y < 1.0


func take_damage(amount: float) -> void:
	if _is_wounded or amount <= 0.0:
		return
	_taken += amount
	if _taken < rules.health:
		return
	var path: PackedVector3Array = PackedVector3Array()
	if _retreat_path.is_valid():
		path = _retreat_path.call(global_position, _slot)
	_fall_out(path)
	wounded.emit(self)


## Sigue herido, ya sentado en [param at].
func rest(at: Vector3) -> void:
	global_position = at
	_fall_out(PackedVector3Array())


func _fall_out(path: PackedVector3Array) -> void:
	_is_wounded = true
	collision_mask = 1
	_retreat = FleeRun.new(path)


## Vuelve a la línea, curado.
func recover() -> void:
	_taken = 0.0
	_is_wounded = false
	_retreat = null
	collision_mask = 3
	_sit(false)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	if _is_wounded:
		_walk_to_refuge(delta)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if sling != null:
		sling.advance(delta, self)
	var target: ChancaWarrior = _nearest_enemy()
	if target != null:
		_engage(target, delta)
	elif player != null and is_instance_valid(player):
		_follow(delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	var following: bool = target == null
	_separate_from_allies(following)
	_avoid_obstacles()
	_separate_from_allies(following)
	move_and_slide()
	_resolve_contact()
	if not following:
		_resolve_tent_overlap()


## Rodea las tiendas sin cambiar la velocidad vertical que aplica la gravedad.
func _avoid_obstacles() -> void:
	if _tents.is_empty():
		return
	var adjusted: Vector3 = CampAvoidance.steer(
		velocity, global_position, _tents, BODY_RADIUS, _slot
	)
	velocity.x = adjusted.x
	velocity.z = adjusted.z


func _walk_to_refuge(delta: float) -> void:
	var heading: Vector3 = _retreat.direction(global_position, delta)
	velocity.x = heading.x * WOUNDED_SPEED
	velocity.z = heading.z * WOUNDED_SPEED
	_face(heading)
	_sit(heading.is_zero_approx())
	_avoid_obstacles()
	move_and_slide()


## Maqueta: sentado, la cápsula baja a la mitad.
func _sit(value: bool) -> void:
	_mesh.scale.y = 0.55 if value else 1.0
	_mesh.position.y = BODY_HEIGHT * 0.5 * _mesh.scale.y
	_head.position.y = (BODY_HEIGHT - 0.04) * _mesh.scale.y


func _engage(target: ChancaWarrior, delta: float) -> void:
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var distance: float = to_target.length()
	var direction: Vector3 = to_target.normalized() if distance > 0.01 else Vector3.FORWARD
	if distance > STOP_DISTANCE:
		# Cada hueco flanquea por un lado distinto: sin esto, dos aliados con la
		# misma línea de avance se acercan en paralelo y la separación no basta.
		var heading: Vector3 = walk.heading(global_position, target.global_position, delta)
		var side: Vector3 = Vector3(-heading.z, 0.0, heading.x)
		var flank: float = float(posmod(_slot, 3) - 1) * 0.45
		var approach: Vector3 = (heading + side * flank).normalized()
		velocity.x = approach.x * AlliedFormation.SPEED
		velocity.z = approach.z * AlliedFormation.SPEED
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_face(direction)
		if distance <= ATTACK_RANGE and _cooldown <= 0.0 and target.is_fighting():
			target.take_damage(rules.damage)
			_cooldown = rules.cooldown


## En su puesto o detrás del jugador, en formación.
func _follow(delta: float) -> void:
	if _hold_radius > 0.0:
		_go_to_spot(_post, _post_forward, delta)
	else:
		_follow_player(delta)


## Con el hueco lejos puede haber muros en medio: se va por la ruta.
func _go_to_spot(leader: Vector3, forward: Vector3, delta: float) -> void:
	var desired: Vector3 = AlliedFormation.follow_velocity(
		global_position, leader, forward, _slot, _tents
	)
	if CampAvoidance.flat_distance(global_position, leader) > ROUTE_DISTANCE:
		desired = walk.heading(global_position, leader, delta) * AlliedFormation.SPEED
	velocity.x = desired.x
	velocity.z = desired.z


func _follow_player(delta: float) -> void:
	var view_forward: Vector3 = -player.global_transform.basis.z
	# Un teletransporte (derrota, carga o prueba) reinicia el rumbo; si no, la
	# formación se queda con el de la posición anterior.
	var player_moved: float = CampAvoidance.flat_distance(
		player.global_position, _last_player_position
	)
	if player_moved > 1.0:
		_formation_forward = view_forward
	_last_player_position = player.global_position
	_formation_forward = AlliedFormation.stable_forward(
		view_forward, player.velocity, _formation_forward
	)
	_go_to_spot(player.global_position, _formation_forward, delta)


## Empuja al aliado fuera de sus compañeros para que no se apilen.
##
## Al seguir usa el radio corto de [AlliedFormation.FOLLOW_AVOID]; en combate,
## el radio amplio, porque todos convergen en el mismo chanca. Si el aliado está
## dentro de una tienda, primero tiene que salir: la separación lo empujaría
## contra el borde y lo dejaría clavado. Fuera de la huella sí se aplica: omitir
## la separación en todo el margen (radio + 0,88 m) dejaba a dos aliados rodear
## el mismo cono y solaparse en la salida agrupada junto a la tienda 7.
func _separate_from_allies(following: bool) -> void:
	if following and CampAvoidance.inside_any(global_position, _tents, 0.0):
		return
	var others: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(&"allied_warrior"):
		var ally: AlliedWarrior = node as AlliedWarrior
		if ally == null or ally == self:
			continue
		others.append(ally.global_position)
	if others.is_empty():
		return
	var adjusted: Vector3 = AlliedFormation.separate_velocity(
		Vector3(velocity.x, 0.0, velocity.z), global_position, others, _slot, following
	)
	velocity.x = adjusted.x
	velocity.z = adjusted.z


## Corrige el solape residual entre dos cuerpos.
##
## La separación es una fuerza suave; con seis aliados convergiendo en el mismo
## chanca, dos podían cruzarse por 0,60 m, por debajo del contacto real
## (2 × BODY_RADIUS = 0,76 m). Es el último recurso: un desplazamiento pequeño
## después de move_and_slide, sin cambiar la velocidad ni la lógica de combate.
## El margen de 8 cm absorbe el cierre de un fotograma antes del siguiente.
func _resolve_contact() -> void:
	var correction: Vector3 = Vector3.ZERO
	var contact: float = BODY_RADIUS * 2.0 + 0.08
	for node: Node in get_tree().get_nodes_in_group(&"allied_warrior"):
		var ally: AlliedWarrior = node as AlliedWarrior
		if ally == null or ally == self:
			continue
		var away: Vector3 = global_position - ally.global_position
		away.y = 0.0
		var distance: float = away.length()
		if distance >= contact:
			continue
		var direction: Vector3 = Vector3.RIGHT if posmod(_slot, 2) == 0 else Vector3.LEFT
		if distance > 0.001:
			direction = away / distance
		correction += direction * ((contact - distance) * 0.5)
	if correction.length_squared() <= 0.0001:
		return
	global_position += correction.limit_length(0.25)


## Saca al aliado de la huella de una tienda.
##
## La evitación debería mantenerlo fuera, pero en combate la separación y el
## empuje de contacto pueden meterlo. El cuerpo no colisiona con el cono
## (excepción para poder salir), así que la corrección posicional es la última
## garantía: el protocolo pide que los aliados no pisen las tiendas.
func _resolve_tent_overlap() -> void:
	for tent: CampLayout.Tent in _tents:
		var away: Vector3 = global_position - tent.center
		away.y = 0.0
		var distance: float = away.length()
		var limit: float = tent.radius + BODY_RADIUS
		if distance >= limit:
			continue
		var direction: Vector3 = Vector3.FORWARD
		if distance > 0.001:
			direction = away / distance
		global_position += direction * (limit - distance + 0.01)


func _nearest_enemy() -> ChancaWarrior:
	var best: ChancaWarrior = null
	var best_distance: float = 32.0
	for node: Node in get_tree().get_nodes_in_group(&"chanca_warrior"):
		var enemy: ChancaWarrior = node as ChancaWarrior
		if enemy == null or not enemy.is_fighting():
			continue
		var distance: float = global_position.distance_to(enemy.global_position)
		if distance < best_distance and _is_mine(enemy.global_position, distance):
			best = enemy
			best_distance = distance
	return best


## En un puesto no se sale a por quien está lejos de él.
func _is_mine(at: Vector3, distance: float) -> bool:
	if _hold_radius <= 0.0 or distance <= OWN_REACH:
		return true
	return CampAvoidance.flat_distance(at, _post) <= _hold_radius


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta


func _face(direction: Vector3) -> void:
	if direction.length_squared() >= 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.2)


func _build_body() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.name = "Body"
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	capsule.radial_segments = 8
	capsule.rings = 4
	_mesh.mesh = capsule
	_mesh.material_override = BlockoutKit.material(BODY_COLOR)
	_mesh.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	add_child(_mesh)
	_head = MeshInstance3D.new()
	_head.name = "Head"
	var cap: CylinderMesh = CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 0.22
	cap.height = 0.24
	cap.radial_segments = 7
	_head.mesh = cap
	_head.material_override = BlockoutKit.material(HEAD_COLOR)
	_head.position = Vector3(0.0, BODY_HEIGHT - 0.04, 0.0)
	add_child(_head)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Collider"
	var box: CapsuleShape3D = CapsuleShape3D.new()
	box.radius = BODY_RADIUS
	box.height = BODY_HEIGHT
	shape.shape = box
	shape.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	add_child(shape)
