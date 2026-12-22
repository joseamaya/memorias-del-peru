class_name SectorPhaseEntry
extends Resource
## Lo que cambia en un sector durante una fase del mundo.
##
## Las rutinas no van aquí: cada franja del horario de un NPC declara su fase en
## [member ScheduleEntry.conditions].

@export var phase: StringName = &""
@export var absent_npcs: Array[StringName] = []
@export var props: Array[PhaseProp] = []
