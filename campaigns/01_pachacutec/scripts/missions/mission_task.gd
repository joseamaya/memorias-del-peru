class_name MissionTask
extends Resource
## Un paso de una etapa, tal como lo cuenta el diario: dónde ir, qué falta y
## cuándo está hecho.
##
## Es solo texto: lo que completa la etapa siguen siendo sus banderas.

## Bandera que lo da por hecho.
@export var done_flag: StringName = &""
## Bandera que cambia la indicación, por ejemplo al hablar con quien lo pide.
@export var asked_flag: StringName = &""
## Para el mapa: con quién hay que hablar antes de que lo pida, y dónde se hace
## (metros desde el centro del Cusco; cero = lo dice el punto de encargo).
@export var npc: StringName = &""
@export var place: Vector2 = Vector2.ZERO
@export var start_key: StringName = &""
@export var asked_key: StringName = &""
@export var done_key: StringName = &""


func is_valid() -> bool:
	var is_split: bool = asked_flag != &""
	return (
		done_flag != &"" and start_key != &"" and done_key != &"" and is_split == (asked_key != &"")
	)


func is_done(flags: Dictionary[StringName, int]) -> bool:
	return flags.get(done_flag, 0) != 0


## Lo que el diario dice ahora de este paso.
func text_for(flags: Dictionary[StringName, int]) -> StringName:
	if is_done(flags):
		return done_key
	return asked_key if asked_flag != &"" and flags.get(asked_flag, 0) != 0 else start_key
