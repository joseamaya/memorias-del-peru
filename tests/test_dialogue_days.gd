extends RefCounted
## Conversaciones que duran varios días: la primera línea tiene una forma por
## jornada, todas distintas y traducidas.

const DIALOGUES: String = "res://campaigns/01_pachacutec/data/dialogues"
## La familia ya cambia de conversación entera cada día.
const FAMILY: String = "casa_"
## La víspera dura una tarde: no se repite otro día.
const EVE: String = "m04_"
## Lo del día de la batalla tampoco; lo de los días siguientes, sí.
const BATTLE: String = "m05_"
## Lo que se contesta a una pregunta se oye una sola vez.
const ANSWER: String = "s02_pregunta_"
const AFTER: String = "_despues.tres"


func test_line_follows_the_day_turn() -> bool:
	var node: DialogueNode = DialogueNode.new()
	node.text_key = &"A"
	var ok: bool = node.text_for(0) == &"A" and node.text_for(5) == &"A"
	node.day_texts = [&"B", &"C"]
	ok = ok and node.text_for(0) == &"A" and node.text_for(1) == &"B"
	return ok and node.text_for(2) == &"C" and node.text_for(3) == &"A"


func test_every_lasting_dialogue_changes_with_the_day() -> bool:
	var count: int = 0
	for file: String in ResourceLoader.list_directory(DIALOGUES):
		if not file.ends_with(".tres") or file.begins_with(FAMILY) or file.begins_with(EVE):
			continue
		if file.begins_with(ANSWER):
			continue
		if file.begins_with(BATTLE) and not file.ends_with(AFTER):
			continue
		var graph: DialogueGraph = load(DIALOGUES.path_join(file)) as DialogueGraph
		var node: DialogueNode = graph.find_node(graph.entry_id)
		var lines: Array[String] = []
		for turn: int in WorldPhases.DAY_TURNS:
			var key: String = String(node.text_for(turn))
			var line: String = tr(key)
			if line == key or lines.has(line):
				printerr("DIALOGO %s: falta o se repite la jornada %d" % [file, turn])
				return false
			lines.append(line)
		count += 1
	return count > 30
