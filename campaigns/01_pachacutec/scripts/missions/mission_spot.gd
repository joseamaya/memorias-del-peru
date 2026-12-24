class_name MissionSpot
extends Resource
## Punto del Cusco que cumple un encargo de la misión: un objeto que al usarlo pone
## una bandera.

## Bandera que pone, y la que debe estar puesta para poder usarlo.
@export var flag: StringName = &""
@export var requires_flag: StringName = &""
@export var text_key: StringName = &""
## Lo que se lee al usarlo antes de que lo pidan, y con qué rótulo. Sin ello, el
## punto no responde hasta entonces.
@export var early_text_key: StringName = &""
@export var early_notice_key: StringName = &""
## Posición local de S1 (X, Z); la altura sale del terreno.
@export var position: Vector2 = Vector2.ZERO
@export var size: Vector3 = Vector3.ONE
@export var color: Color = Color.WHITE
## Modelo a escala de [member size]; sin él se dibuja una caja de [member color].
@export var model: PackedScene = null


func is_valid() -> bool:
	return flag != &"" and text_key != &"" and size.x > 0.0 and size.y > 0.0 and size.z > 0.0
