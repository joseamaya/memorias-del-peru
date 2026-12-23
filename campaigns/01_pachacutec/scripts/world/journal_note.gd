class_name JournalNote
extends Resource
## Entrada de la «Memoria» del diario que se abre al descubrir un lugar o al
## ocurrir algo.

@export var id: StringName = &""
## Lugar que la abre, o bandera de [WorldState] con el valor que debe tener. Una
## de las dos; con `flag_value = 0` basta con que la bandera esté puesta.
@export var poi: StringName = &""
@export var flag: StringName = &""
@export var flag_value: int = 0
@export var title_key: StringName = &""
@export var body_key: StringName = &""
## Aviso al abrirla jugando; vacío = sin aviso.
@export var hint_key: StringName = &""
## Sello H/A/R/N y ficha del registro histórico.
@export var badge: StringName = &""
@export var source: StringName = &""


## Se cumple lo que la abre en el estado [param state].
func is_open(state: WorldStateService) -> bool:
	if poi != &"":
		return state.is_discovered(poi)
	var value: int = state.get_flag(flag)
	return value != 0 if flag_value == 0 else value == flag_value


func is_valid() -> bool:
	if id == &"" or title_key == &"" or body_key == &"" or source == &"":
		return false
	return Journal.BADGES.has(badge) and (poi == &"") != (flag == &"")
