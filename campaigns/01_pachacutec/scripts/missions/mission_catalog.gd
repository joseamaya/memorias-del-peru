class_name MissionCatalog
extends Resource
## Misiones principales de la campaña, en el orden en que se juegan.

@export var missions: Array[MissionDefinition] = []


## Índice de una misión, o -1 si no está.
func index_of(id: StringName) -> int:
	for index: int in missions.size():
		if missions[index].id == id:
			return index
	return -1


## Problemas de los datos, en texto; vacío si el catálogo es utilizable.
## [param events] son las escenas que el controlador sabe empezar.
func get_problems(
	phases: Array[StringName], npc_ids: Array[StringName], events: Array[StringName]
) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var ids: Array[StringName] = []
	for mission: MissionDefinition in missions:
		if mission == null or mission.id == &"" or mission.stages.is_empty():
			problems.append("misión nula, sin ID o sin etapas")
			continue
		if ids.has(mission.id):
			problems.append("%s: ID repetido" % mission.id)
		ids.append(mission.id)
		var stage_ids: Array[StringName] = []
		for stage: MissionStage in mission.stages:
			var label: String = "%s/%s" % [mission.id, stage.id]
			if stage.id == &"" or stage_ids.has(stage.id):
				problems.append("%s: etapa sin ID o repetida" % label)
			stage_ids.append(stage.id)
			if stage.required_flags.is_empty():
				problems.append("%s: nada la completa" % label)
			if stage.phase != &"" and not phases.has(stage.phase):
				problems.append("%s: fase desconocida «%s»" % [label, stage.phase])
			if stage.event != &"" and not events.has(stage.event):
				problems.append("%s: escena desconocida «%s»" % [label, stage.event])
			for npc: StringName in stage.dialogues:
				if not npc_ids.has(npc):
					problems.append("%s: NPC desconocido «%s»" % [label, npc])
		for spot: MissionSpot in mission.spots:
			if spot == null or not spot.is_valid():
				problems.append("%s: punto de encargo no válido" % mission.id)
	return problems
