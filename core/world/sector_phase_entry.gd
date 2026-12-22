class_name SectorPhaseEntry
extends Resource
## Lo que cambia en un sector durante una fase del mundo.
##
## Las rutinas no van aquí: cada franja del horario de un NPC declara su fase en
## [member ScheduleEntry.conditions].

@export var phase: StringName = &""
@export var absent_npcs: Array[StringName] = []
## Quién falta, además, según lo que decidió el jugador.
@export var conditional_absences: Array[ConditionalAbsence] = []
@export var props: Array[PhaseProp] = []


## Todos los que faltan con las condiciones dadas.
func get_absent(world_conditions: Dictionary[StringName, int]) -> Array[StringName]:
	var absent: Array[StringName] = absent_npcs.duplicate()
	for absence: ConditionalAbsence in conditional_absences:
		if absence != null and absence.matches(world_conditions):
			absent.append_array(absence.npcs)
	return absent
