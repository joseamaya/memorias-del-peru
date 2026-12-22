class_name BarkSet
extends Resource
## Frases sueltas de los vecinos para una actividad y un estado del mundo.
##
## Con [member replies], la frase del mismo lugar contesta quien conversa.

@export var activity: StringName = &""
## Igual que en [ScheduleEntry]: `fase = 1`. Vacío = siempre.
@export var conditions: Dictionary[StringName, int] = {}
@export var lines: Array[StringName] = []
@export var replies: Array[StringName] = []


func matches(shown: StringName, world_conditions: Dictionary[StringName, int]) -> bool:
	for key: StringName in conditions:
		if world_conditions.get(key, 0) != conditions[key]:
			return false
	return shown == activity and not lines.is_empty()


func get_reply(line: StringName) -> StringName:
	var index: int = lines.find(line)
	return replies[index] if index >= 0 and index < replies.size() else &""
