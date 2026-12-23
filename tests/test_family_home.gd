extends RefCounted
## La casa de Yauri (F4 4.2.4): siempre hay alguien y cada fase tiene más de una
## conversación, con textos y grafos que existen.

const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const DIALOGUE_DIR: String = "res://campaigns/01_pachacutec/data/dialogues"
const HOME: StringName = &"casa"
const FAMILY: Array[StringName] = [&"npc_madre", &"npc_hermana"]
const PLAYED_PHASES: Array[StringName] = [WorldPhases.PAZ, WorldPhases.NOTICIA, WorldPhases.GUERRA]
## Lo que tarda en llegar quien vuelve andando, en minutos de juego.
const WALK_MINUTES: int = 45


func test_someone_is_always_home() -> bool:
	# Una sola lectura: con modelo, releerlos en cada minuto cuesta minutos.
	var family: Array[NpcDefinition] = _family()
	for phase: StringName in WorldPhases.ORDER:
		var conditions: Dictionary[StringName, int] = _conditions(phase)
		for minute: int in 1440:
			var home: bool = false
			for npc: NpcDefinition in family:
				var before: int = posmod(minute - WALK_MINUTES, 1440)
				home = (
					home
					or (
						npc.get_anchor(minute, conditions) == HOME
						and npc.get_anchor(before, conditions) == HOME
					)
				)
			if not home:
				printerr("CASA vacía en ", phase, " a las ", minute)
				return false
	return true


## Con la hermana lejos, la madre no deja la casa vacía ninguna hora.
func test_mother_stays_home_when_alone() -> bool:
	var conditions: Dictionary[StringName, int] = _conditions(WorldPhases.GUERRA)
	conditions[WorldPhases.SISTER_KEY] = WorldPhases.SISTER_GONE
	var mother: NpcDefinition = null
	for npc: NpcDefinition in _family():
		if npc.id == &"npc_madre":
			mother = npc
	for minute: int in 1440:
		if mother.get_anchor(minute, conditions) != HOME:
			return false
	return mother.get_talk(1, conditions) == &"casa_madre_sola_guerra_1"


func test_talks_change_with_day_and_phase() -> bool:
	for npc: NpcDefinition in _family():
		var seen: Array[StringName] = []
		for phase: StringName in PLAYED_PHASES:
			var conditions: Dictionary[StringName, int] = _conditions(phase)
			var first: StringName = npc.get_talk(1, conditions)
			var second: StringName = npc.get_talk(2, conditions)
			if seen.has(first) or seen.has(second) or first == second:
				printerr("CASA conversación repetida: ", npc.id, " en ", phase)
				return false
			if npc.get_talk(3, conditions) != first:
				return false
			seen.append_array([first, second])
	return true


func test_talk_graphs_and_texts_exist() -> bool:
	for npc: NpcDefinition in _family():
		for talk: NpcTalk in npc.talks:
			for id: StringName in talk.dialogue_ids:
				var graph: DialogueGraph = load("%s/%s.tres" % [DIALOGUE_DIR, id]) as DialogueGraph
				if graph == null or graph.find_node(graph.entry_id) == null:
					printerr("CASA grafo no válido: ", id)
					return false
				if not _is_translated(graph):
					return false
	return true


func test_talk_without_match_keeps_the_current_one() -> bool:
	var npc: NpcDefinition = NpcDefinition.new()
	npc.dialogue_id = &"actual"
	return npc.get_talk(1, _conditions(WorldPhases.PAZ)) == &"actual"


func _is_translated(graph: DialogueGraph) -> bool:
	for node: DialogueNode in graph.nodes:
		var keys: Array[StringName] = [node.speaker_key, node.text_key]
		for choice: DialogueChoice in node.choices:
			keys.append(choice.text_key)
			if choice.next_id != &"end" and graph.find_node(choice.next_id) == null:
				printerr("CASA opción sin destino: ", choice.text_key)
				return false
		for key: StringName in keys:
			if tr(String(key)) == String(key):
				printerr("CASA sin traducir: ", key)
				return false
	return true


func _conditions(phase: StringName) -> Dictionary[StringName, int]:
	return {WorldPhases.CONDITION_KEY: WorldPhases.index_of(phase)}


func _family() -> Array[NpcDefinition]:
	var result: Array[NpcDefinition] = []
	for npc: NpcDefinition in (load(POPULATION_PATH) as PopulationDefinition).npcs:
		if FAMILY.has(npc.id):
			result.append(npc)
	return result
