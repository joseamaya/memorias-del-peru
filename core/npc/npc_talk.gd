class_name NpcTalk
extends Resource
## Lo que cuenta un NPC mientras se cumplen unas condiciones del mundo: una
## conversación por día, en orden y volviendo a empezar.

## Igual que en [ScheduleEntry]: `fase = 1`. Vacío = siempre.
@export var conditions: Dictionary[StringName, int] = {}
@export var dialogue_ids: Array[StringName] = []


func matches(world_conditions: Dictionary[StringName, int]) -> bool:
	for key: StringName in conditions:
		if world_conditions.get(key, 0) != conditions[key]:
			return false
	return not dialogue_ids.is_empty()


## Conversación del día [param day] (el primero es 1).
func pick(day: int) -> StringName:
	return dialogue_ids[maxi(day - 1, 0) % dialogue_ids.size()]
