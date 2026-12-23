class_name PhaseProp
extends Resource
## Objeto que un sector enseña solo en ciertas fases del mundo.
##
## No lleva colisión: el navmesh no se vuelve a hornear al cambiar de fase.

@export var id: StringName = &""
## Posición local del sector (X, Z); la altura sale del terreno.
@export var position: Vector2 = Vector2.ZERO
@export var size: Vector3 = Vector3.ONE
@export var yaw_degrees: float = 0.0
@export var color: Color = Color.WHITE
## Modelo a escala de [member size], apoyado en el suelo; sin él se dibuja una caja
## de [member color].
@export var scene: PackedScene = null
## Igual que en [ScheduleEntry]; vacío = toda la fase.
@export var conditions: Dictionary[StringName, int] = {}


func matches(world_conditions: Dictionary[StringName, int]) -> bool:
	for key: StringName in conditions:
		if world_conditions.get(key, 0) != conditions[key]:
			return false
	return true


func is_valid() -> bool:
	return id != &"" and size.x > 0.0 and size.y > 0.0 and size.z > 0.0
