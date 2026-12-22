class_name MissionDefinition
extends Resource
## Misión principal de la campaña: etapas en orden, puntos de encargo y nombre.
##
## Su avance son dos banderas de [WorldState]: la etapa en curso (1 = primera) y
## el final. El final va aparte para poder añadir etapas sin que una partida ya
## terminada parezca a medias.

## Identificador estable de la misión.
@export var id: StringName = &""
## Título de la misión, para la bitácora de pruebas.
@export var title_key: StringName = &""
## Etapas en orden.
@export var stages: Array[MissionStage] = []
## Puntos del mundo que usan sus encargos.
@export var spots: Array[MissionSpot] = []


func stage_flag() -> StringName:
	return StringName("%s_etapa" % id)


func done_flag() -> StringName:
	return StringName("%s_fin" % id)


## Entrada del diario de una etapa.
func journal_id(stage: MissionStage) -> StringName:
	return StringName("%s_%s" % [id, stage.id])


## Etapa por índice (1 = primera). Devuelve `null` si no existe.
func get_stage(index: int) -> MissionStage:
	if index < 1 or index > stages.size():
		return null
	return stages[index - 1]


func get_stage_count() -> int:
	return stages.size()
