class_name WallRepair
extends Resource
## Un tramo caído de pirca que el jugador levanta por hiladas.

## Cambio de [WorldState]: su valor es cuántas hiladas hay puestas.
@export var id: StringName = &""
## Bandera que se pone al coronar el muro.
@export var done_flag: StringName = &""
## Valor de esa bandera: dos trazos del mismo muro comparten bandera.
@export var done_value: int = 1
## El otro trazo posible. Asentar la primera hilada en uno descarta el otro.
@export var rival: StringName = &""
## Bandera que debe estar puesta para poder repararlo; vacía = siempre.
@export var requires_flag: StringName = &""
## Si esta bandera ya está al cargar, el muro se da por reparado: así una partida
## anterior a la obra no lo encuentra caído.
@export var implied_by: StringName = &""
## Extremos del tramo en coordenadas locales de S1 (X, Z).
@export var from: Vector2 = Vector2.ZERO
@export var to: Vector2 = Vector2.ZERO
## Grosor y altura del muro terminado.
@export var size: Vector2 = Vector2(0.6, 1.2)
## Texto de cada hilada, de abajo arriba. Hay tantas hiladas como textos.
@export var course_keys: Array[StringName] = []
## Aviso al terminar.
@export var done_key: StringName = &""


func get_course_count() -> int:
	return course_keys.size()


func is_valid() -> bool:
	return id != &"" and not course_keys.is_empty() and from.distance_to(to) > 0.5
