class_name PopulationDefinition
extends Resource
## Población de un sector: sus anclas y sus NPC.
##
## Es contenido de campaña. El orden de [member npcs] importa: el director
## reparte los puestos alrededor de cada ancla según el orden de alta, así que
## un vecino nuevo se añade al final para no mover a los demás.

@export var sector: StringName = &""
## Anclas en coordenadas locales del sector (X, Z). Los IDs son estables: se
## guardan con la partida.
@export var anchors: Dictionary[StringName, Vector2] = {}
## Anclas que son la puerta de una casa: quien llega, entra.
@export var indoor_anchors: Array[StringName] = []
@export var npcs: Array[NpcDefinition] = []


## Copias propias de las definiciones. La misión cambia el diálogo de un vecino
## durante la partida; sobre el recurso compartido, ese cambio pasaría a la
## siguiente partida sin haberse guardado.
func instantiate_npcs() -> Array[NpcDefinition]:
	var result: Array[NpcDefinition] = []
	for npc: NpcDefinition in npcs:
		if npc != null:
			result.append(npc.duplicate() as NpcDefinition)
	return result


## Problemas de los datos, en texto; vacío si la población es utilizable. Un
## ancla mal escrita no falla en el juego —el vecino se queda en su casa—, así
## que solo se detecta aquí.
func get_problems() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if sector == &"":
		problems.append("población sin sector")
	for anchor: StringName in indoor_anchors:
		if not anchors.has(anchor):
			problems.append("puerta desconocida «%s»" % anchor)
	var seen: Dictionary[StringName, bool] = {}
	for npc: NpcDefinition in npcs:
		if npc == null or not npc.is_valid():
			problems.append("NPC nulo o no válido")
			continue
		if seen.has(npc.id):
			problems.append("%s: ID repetido" % npc.id)
		seen[npc.id] = true
		if npc.schedule.is_empty():
			problems.append("%s: sin horario" % npc.id)
		var used: Array[StringName] = [npc.home_anchor, npc.work_anchor]
		for entry: ScheduleEntry in npc.schedule:
			used.append(entry.anchor_id)
		for anchor: StringName in used:
			if not anchors.has(anchor):
				problems.append("%s: ancla desconocida «%s»" % [npc.id, anchor])
	return problems
