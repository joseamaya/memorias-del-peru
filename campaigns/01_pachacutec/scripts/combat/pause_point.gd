class_name PausePoint
extends Interactable
## Un sitio donde se hace algo en la pausa de la batalla. Solo avisa; quien
## lleva la cuenta es [PauseTasks].

signal used

const INTERACT_LAYER: int = 4

var text_key: StringName = &""
## Función sin argumentos: ¿se puede usar ahora?
var condition: Callable = Callable()


func setup(size: Vector3, key: StringName, can_use: Callable) -> void:
	text_key = key
	condition = can_use
	highlight_parent_if_empty = false
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = INTERACT_LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	body.add_child(shape)
	add_child(body)


func is_available() -> bool:
	return condition.is_valid() and condition.call()


func interact(_interactor: Node3D) -> void:
	if is_available():
		used.emit()


func get_interaction_text() -> String:
	return tr(String(text_key))
