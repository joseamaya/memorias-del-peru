class_name PlayerWading
extends RefCounted
## Lo que el agua frena al jugador. Core no sabe dónde hay agua: el mundo dice
## cuánta cubre los pies y el controlador pregunta aquí.

## Superficie de paso dentro del agua, para elegir el sonido.
const SURFACE: StringName = &"water"
## Hasta aquí solo se moja la suela; desde [constant DEEP] frena del todo.
const SHALLOW: float = 0.04
const DEEP: float = 0.20
const SPEED_FACTOR: float = 0.5
const JUMP_FACTOR: float = 0.65

var _depth: float = 0.0


## Metros de agua por encima de los pies; 0 o menos, en seco.
func set_depth(depth: float) -> void:
	_depth = depth


func is_wet() -> bool:
	return _depth > SHALLOW


func speed_factor() -> float:
	return lerpf(1.0, SPEED_FACTOR, smoothstep(SHALLOW, DEEP, _depth))


func jump_factor() -> float:
	return lerpf(1.0, JUMP_FACTOR, smoothstep(SHALLOW, DEEP, _depth))


## Superficie que suena al pisar: el agua tapa la del suelo.
func surface_over(ground: StringName) -> StringName:
	return SURFACE if is_wet() else ground
