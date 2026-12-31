class_name DailyErrand
extends Resource
## Encargo que se puede repetir una vez al día: coger algo aquí y dejarlo allí.

## Bandera con el último día en que se entregó, y cambio de [WorldState] con
## cuántas veces en total.
@export var id: StringName = &""
@export var take_key: StringName = &""
@export var give_key: StringName = &""
## Lo que se recuerda al cogerlo: qué es y a quién va.
@export var carry_key: StringName = &""
@export var thanks_key: StringName = &""
## Posiciones locales de S1 (X, Z); la altura sale del terreno.
@export var from: Vector2 = Vector2.ZERO
@export var to: Vector2 = Vector2.ZERO
@export var size: Vector3 = Vector3(0.9, 0.6, 0.6)
@export var color: Color = Color.WHITE
## Modelo a escala de [member size]; sin él se dibuja una caja de [member color].
@export var model: PackedScene = null
## Se entrega en casa de Yauri: ese día hay comida en el fuego.
@export var is_for_home: bool = false
## Condición del mundo ([method WorldPhases.conditions_for]) que tiene que valer más
## de cero. Vacía, el encargo está siempre.
@export var needs: StringName = &""


## Bandera que está puesta mientras se lleva encima.
func carry_flag() -> StringName:
	return StringName("%s_carga" % id)


func is_valid() -> bool:
	for key: StringName in [id, take_key, give_key, carry_key, thanks_key]:
		if key == &"":
			return false
	return from.distance_to(to) > 5.0 and size.x > 0.0 and size.y > 0.0 and size.z > 0.0
