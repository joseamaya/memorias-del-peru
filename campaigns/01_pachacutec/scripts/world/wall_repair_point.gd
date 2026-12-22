class_name WallRepairPoint
extends Interactable
## Punto de trabajo de una pirca: cada uso coloca una hilada.
##
## El avance vive en `WorldState.changes`, así que se puede dejar a medias,
## guardar y seguir otro día.

const INTERACT_LAYER: int = 4
const REACH: float = 1.6

var wall: WallRepair = null


func setup(data: WallRepair) -> void:
	wall = data
	highlight_parent_if_empty = false
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = INTERACT_LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(data.from.distance_to(data.to), data.size.y, REACH)
	shape.shape = box
	shape.position.y = data.size.y * 0.5
	body.add_child(shape)
	add_child(body)


func get_courses() -> int:
	var state: WorldStateService = WorldStateService.instance()
	return state.get_change(wall.id) if state != null else 0


func is_available() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	if state == null or wall == null:
		return false
	if wall.requires_flag != &"" and not state.has_flag(wall.requires_flag):
		return false
	if wall.rival != &"" and state.get_change(wall.rival) > 0:
		return false
	return get_courses() < wall.get_course_count()


func interact(_interactor: Node3D) -> void:
	if is_available():
		WorldStateService.instance().set_change(wall.id, get_courses() + 1)


func get_interaction_text() -> String:
	return tr(String(wall.course_keys[mini(get_courses(), wall.get_course_count() - 1)]))
