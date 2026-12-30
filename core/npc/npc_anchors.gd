class_name NpcAnchors
extends RefCounted
## Anclas de un sector y el puesto que ocupa cada NPC alrededor de ellas.
##
## Las anclas son puntos del suelo; los puestos son el centro del cuerpo. En un
## ancla interior —la puerta de una casa— no hay anillo: todos van al mismo punto
## y entran.

const RADIUS: float = 1.6
const RING_STEP: float = 0.65
const GOLDEN_ANGLE: float = 2.399963
## Separación entre dos que conversan, de centro a centro.
const TALK_DISTANCE: float = 1.2

## Altura del suelo para un XZ; sin ella se usa la altura del ancla.
var ground_sampler: Callable = Callable()

var _points: Dictionary[StringName, Vector3] = {}
var _indoor: Array[StringName] = []


func setup(points: Dictionary[StringName, Vector3], indoor: Array[StringName]) -> void:
	_points = points.duplicate()
	_indoor = indoor.duplicate()


func has(anchor_id: StringName) -> bool:
	return _points.has(anchor_id)


func is_indoor(anchor_id: StringName) -> bool:
	return _indoor.has(anchor_id)


## El ancla pedida si existe; si no, la casa del NPC.
func resolve(anchor_id: StringName, home: StringName) -> StringName:
	return home if not has(anchor_id) and has(home) else anchor_id


## La puerta más cercana a un ancla, o ella misma si no hay ninguna.
func nearest_door(anchor_id: StringName) -> StringName:
	var best: StringName = anchor_id
	var best_distance: float = INF
	for door: StringName in _indoor:
		var distance: float = center(door).distance_to(center(anchor_id))
		if distance < best_distance:
			best = door
			best_distance = distance
	return best


## Puesto del NPC número [param index] en un ancla.
func goal_for(index: int, anchor_id: StringName) -> Vector3:
	var goal: Vector3 = _points.get(anchor_id, Vector3.ZERO)
	goal.y += NpcDirector.BODY_OFFSET
	if not is_indoor(anchor_id):
		var radius: float = RADIUS + float(index % 4) * RING_STEP
		var angle: float = float(index) * GOLDEN_ANGLE
		goal += Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	# El anillo desplaza el punto en XZ: se muestrea el suelo del destino.
	goal.y = ground_y(goal.x, goal.z, goal.y)
	return goal


## Puesto de quien conversa con el NPC número [param index]: a su lado, hacia
## fuera del ancla, para no meterse en el puesto de otro.
func goal_beside(index: int, anchor_id: StringName) -> Vector3:
	var goal: Vector3 = goal_for(index, anchor_id)
	var angle: float = float(index) * GOLDEN_ANGLE
	goal += Vector3(cos(angle), 0.0, sin(angle)) * TALK_DISTANCE
	goal.y = ground_y(goal.x, goal.z, goal.y)
	return goal


## Centro del cuerpo de quien ocupa el punto [param at] cerca de un ancla.
func standing_at(at: Vector2, anchor_id: StringName) -> Vector3:
	var level: float = center(anchor_id).y + NpcDirector.BODY_OFFSET
	return Vector3(at.x, ground_y(at.x, at.y, level), at.y)


## Centro del ancla: hacia donde mira quien no tiene con quién hablar.
func center(anchor_id: StringName) -> Vector3:
	return _points.get(anchor_id, Vector3.ZERO)


## Altura del centro del cuerpo en XZ, o [param fallback] si no hay muestreador.
func ground_y(x: float, z: float, fallback: float) -> float:
	if not ground_sampler.is_valid():
		return fallback
	var terrain: Variant = ground_sampler.call(x, z)
	if terrain is float or terrain is int:
		var ground: float = str(terrain).to_float()
		if is_finite(ground):
			return ground + NpcDirector.BODY_OFFSET
	return fallback
