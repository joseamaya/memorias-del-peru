class_name ConditionalAbsence
extends Resource
## Vecinos que faltan en una fase solo si se cumplen unas condiciones.

## Igual que en [ScheduleEntry]: clave del mundo → valor. No puede estar vacío;
## para una ausencia fija está [member SectorPhaseEntry.absent_npcs].
@export var conditions: Dictionary[StringName, int] = {}
@export var npcs: Array[StringName] = []


func matches(world_conditions: Dictionary[StringName, int]) -> bool:
	for key: StringName in conditions:
		if world_conditions.get(key, 0) != conditions[key]:
			return false
	return not conditions.is_empty()
