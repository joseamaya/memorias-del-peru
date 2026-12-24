class_name NpcSolidBody
extends AnimatableBody3D
## Cuerpo de un vecino para el jugador: no se le atraviesa ni se le sube encima.
##
## Solo estorba al jugador, no a otros vecinos. Se retira mientras los dos están
## uno dentro del otro (al aparecer, al cargar) y cuando el vecino se cansa de
## esperar a que lo dejen pasar: nadie puede quedar encerrado por él.

## Capa propia: la de `npc` es la que hieren las armas.
const LAYER: int = 32
const PLAYER_GROUP: StringName = &"player"
const RADIUS: float = 0.3
## Más alto que un salto: arrodillado o de pie, no hay dónde subirse.
const HEIGHT: float = 4.0
const CENTER: float = 0.9
## Distancia entre los dos ejes a la que ya no se tocan.
const CLEARANCE: float = 0.68
## A esta distancia, un vecino en marcha se para ante el jugador.
const STOP_DISTANCE: float = 0.95
## Segundos que espera antes de seguir su camino.
const PATIENCE: float = 2.5
## Coseno del ángulo con que el jugador cuenta como «delante».
const AHEAD: float = 0.3

var _waited: float = 0.0
var _is_passing: bool = false


func _init() -> void:
	name = "Solid"
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	position.y = CENTER
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = HEIGHT
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = cylinder
	add_child(shape)


func _physics_process(_delta: float) -> void:
	var gap: float = _way_to_player().length()
	if _is_passing and gap > STOP_DISTANCE:
		_is_passing = false
	if _is_passing:
		collision_layer = 0
	elif gap >= CLEARANCE:
		collision_layer = LAYER


## El vecino quiere andar hacia [param heading]. Devuelve si debe esperar.
func should_wait(heading: Vector3, delta: float) -> bool:
	var way: Vector3 = _way_to_player()
	var is_near: bool = way.length() <= STOP_DISTANCE
	var is_ahead: bool = is_near and way.normalized().dot(heading.normalized()) > AHEAD
	if _is_passing or not is_ahead:
		_waited = 0.0
		return false
	_waited += delta
	if _waited < PATIENCE:
		return true
	_waited = 0.0
	_is_passing = true
	collision_layer = 0
	return false


## Vector horizontal hasta el jugador; infinito si no hay o está a otra altura.
func _way_to_player() -> Vector3:
	var player: Node3D = null
	if is_inside_tree():
		player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player == null:
		return Vector3.INF
	var way: Vector3 = player.global_position - global_position
	if absf(way.y) > HEIGHT:
		return Vector3.INF
	return Vector3(way.x, 0.0, way.z)
