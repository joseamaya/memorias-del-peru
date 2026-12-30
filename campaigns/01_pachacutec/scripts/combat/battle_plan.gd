class_name BattlePlan
extends Resource
## La batalla entera: dónde empieza y sus momentos, en orden. Solo datos.

@export var start: Vector2 = Vector2.ZERO
@export_range(1.0, 60.0, 0.5, "suffix:m") var start_radius: float = 16.0
@export var moments: Array[BattleMoment] = []


func is_start(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(start) <= start_radius
