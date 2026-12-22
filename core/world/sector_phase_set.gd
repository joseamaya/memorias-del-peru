class_name SectorPhaseSet
extends Resource
## Estados de un sector, uno por fase del mundo.
##
## La lista de fases es de la campaña: Core solo comprueba que el sector las
## declare todas, incluso las que no cambian nada, y que no invente otras.

@export var sector: StringName = &""
@export var entries: Array[SectorPhaseEntry] = []


func get_entry(phase: StringName) -> SectorPhaseEntry:
	for entry: SectorPhaseEntry in entries:
		if entry != null and entry.phase == phase:
			return entry
	return null


## Problemas de los datos, en texto; vacío si el sector es utilizable.
func get_problems(phases: Array[StringName], npc_ids: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if sector == &"":
		problems.append("estados sin sector")
	var seen: Array[StringName] = []
	for entry: SectorPhaseEntry in entries:
		if entry == null:
			problems.append("%s: estado nulo" % sector)
			continue
		if not phases.has(entry.phase):
			problems.append("%s: fase desconocida «%s»" % [sector, entry.phase])
		if seen.has(entry.phase):
			problems.append("%s: fase repetida «%s»" % [sector, entry.phase])
		seen.append(entry.phase)
		var mentioned: Array[StringName] = entry.absent_npcs.duplicate()
		for absence: ConditionalAbsence in entry.conditional_absences:
			if absence == null or absence.conditions.is_empty():
				problems.append("%s: ausencia sin condición en «%s»" % [sector, entry.phase])
				continue
			mentioned.append_array(absence.npcs)
		for id: StringName in mentioned:
			if not npc_ids.has(id):
				problems.append("%s: NPC desconocido «%s»" % [sector, id])
		for prop: PhaseProp in entry.props:
			if prop == null or not prop.is_valid():
				problems.append("%s: objeto no válido en «%s»" % [sector, entry.phase])
	for phase: StringName in phases:
		if not seen.has(phase):
			problems.append("%s: falta la fase «%s»" % [sector, phase])
	return problems
