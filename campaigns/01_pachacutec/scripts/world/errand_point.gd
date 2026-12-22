class_name ErrandPoint
extends Interactable
## Un extremo de un encargo diario: donde se coge la carga o donde se deja.
##
## Solo pregunta y avisa a [DailyErrands], que lleva la cuenta.

const INTERACT_LAYER: int = 4
## Más ancho que los puntos de la misión que comparten sitio: el rayo del
## jugador tiene que dar antes en este.
const MARGIN: float = 0.12

var errand: DailyErrand = null
var is_delivery: bool = false

var _errands: DailyErrands = null


func setup(data: DailyErrand, delivery: bool, errands: DailyErrands) -> void:
	errand = data
	is_delivery = delivery
	_errands = errands
	highlight_parent_if_empty = false
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = INTERACT_LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(maxf(data.size.x, 1.3), maxf(data.size.y, 0.9), maxf(data.size.z, 1.3))
	box.size += Vector3.ONE * MARGIN
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	add_child(body)


func is_available() -> bool:
	if _errands == null:
		return false
	if _errands.is_carrying(errand):
		return true
	return not is_delivery and _errands.can_take(errand)


func interact(_interactor: Node3D) -> void:
	if not is_available():
		return
	if is_delivery:
		_errands.deliver(errand)
	elif _errands.is_carrying(errand):
		_errands.put_back(errand)
	else:
		_errands.take(errand)


func get_interaction_text() -> String:
	if is_delivery:
		return tr(String(errand.give_key))
	if _errands.is_carrying(errand):
		return tr("PCH_ENCARGO_DEVOLVER")
	return tr(String(errand.take_key))
