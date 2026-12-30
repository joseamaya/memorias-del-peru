class_name EveRecount
extends RefCounted
## El recuento de Chanan (M04): una línea por entrada, según esté su foso.
##
## Las líneas son datos de [DefenseEntry]. El grafo se rehace con cada foso porque
## una conversación no sabe preguntar por las obras.

const GRAPH: StringName = &"m04_recuento"
const SPEAKER: StringName = &"PCH_NPC_CURACA"


static func build() -> DialogueGraph:
	var graph: DialogueGraph = DialogueGraph.new()
	var entries: Array[DefenseEntry] = DefenseWorks.ENTRIES.entries
	for index: int in entries.size():
		var entry: DefenseEntry = entries[index]
		var is_ready: bool = WorldStateService.instance().has_change(entry.work_id)
		var line: DialogueNode = DialogueNode.new()
		line.id = &"start" if index == 0 else entry.id
		line.speaker_key = SPEAKER
		line.text_key = entry.ready_key if is_ready else entry.open_key
		line.next_id = entries[index + 1].id if index + 1 < entries.size() else &"end"
		graph.nodes.append(line)
	return graph
