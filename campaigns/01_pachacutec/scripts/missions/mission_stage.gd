class_name MissionStage
extends Resource
## Una etapa de misión: encargo del diario, banderas que la completan y lo que
## cambia en el mundo al empezarla.
##
## Es solo un dato; [MissionController] decide cuándo entra y cuándo sale. Sin
## motor genérico: las condiciones son banderas de [WorldState].

## Identificador de la etapa, único dentro de su misión.
@export var id: StringName = &""
## Clave del título y del cuerpo del encargo en el diario.
@export var title_key: StringName = &""
@export var body_key: StringName = &""
## Banderas que deben estar puestas para completar la etapa.
@export var required_flags: Array[StringName] = []
## Pasos que el diario enseña mientras dura la etapa; vacío = solo el cuerpo.
@export var tasks: Array[MissionTask] = []
## Al ponerse, un aviso recuerda que el encargo está en el diario.
@export var brief_flag: StringName = &""
## Fase a la que avanza el mundo al empezar la etapa; vacía = no cambia.
@export var phase: StringName = &""
## Conversación que toma cada NPC desde esta etapa: ID del NPC → grafo. Vacío =
## deja de tener conversación.
@export var dialogues: Dictionary[StringName, StringName] = {}
## Para el mapa, en las etapas sin pasos: con quién hay que hablar o a dónde ir
## (metros desde el centro del Cusco).
@export var npc: StringName = &""
@export var place: Vector2 = Vector2.ZERO
## Aviso en pantalla y escena que empiezan con la etapa. Solo jugando: al cargar
## una partida no se repiten.
@export var notice_key: StringName = &""
@export var event: StringName = &""


## Indica si todas las banderas de la etapa están puestas.
func is_complete(flags: Dictionary[StringName, int]) -> bool:
	for flag: StringName in required_flags:
		if flags.get(flag, 0) == 0:
			return false
	return not required_flags.is_empty()
