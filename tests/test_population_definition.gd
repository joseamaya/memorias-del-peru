extends RefCounted
## La población del Cusco sale de recursos: catálogo completo, sin referencias
## rotas, y sin que una partida ensucie los datos de la siguiente.

const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const DIALOGUE_DIR: String = "res://campaigns/01_pachacutec/data/dialogues"
const NPC_DIR: String = "res://campaigns/01_pachacutec/data/npcs"
const TOTAL_NPCS: int = 28
const NAMED_NPCS: int = 12


func test_city_population_is_complete_and_consistent() -> bool:
	var population: PopulationDefinition = _load_city()
	if population == null:
		return false
	var problems: PackedStringArray = population.get_problems()
	for problem: String in problems:
		printerr("POBLACION ", problem)
	var named: int = 0
	for npc: NpcDefinition in population.npcs:
		if npc.name_key != &"":
			named += 1
	var ok: bool = problems.is_empty() and population.sector == &"s1_cusco"
	return ok and population.npcs.size() == TOTAL_NPCS and named == NAMED_NPCS


## Un vecino con archivo propio pero fuera de la lista no saldría en el juego.
func test_every_npc_file_is_listed_under_its_id() -> bool:
	var listed: Dictionary[String, bool] = {}
	for npc: NpcDefinition in _load_city().npcs:
		listed["%s.tres" % npc.id] = true
	var files: int = 0
	for file_name: String in ResourceLoader.list_directory(NPC_DIR):
		if not file_name.ends_with(".tres"):
			continue
		files += 1
		if not listed.has(file_name):
			printerr("POBLACION sin listar: ", file_name)
			return false
	return files == listed.size()


func test_named_npcs_have_text_and_dialogue() -> bool:
	for npc: NpcDefinition in _load_city().npcs:
		if npc.name_key != &"" and tr(String(npc.name_key)) == String(npc.name_key):
			printerr("POBLACION sin traducir: ", npc.name_key)
			return false
		if npc.dialogue_id != &"":
			if not ResourceLoader.exists("%s/%s.tres" % [DIALOGUE_DIR, npc.dialogue_id]):
				printerr("POBLACION diálogo inexistente: ", npc.dialogue_id)
				return false
	return true


## La misión cambia el diálogo de un vecino: el cambio es de esa partida.
func test_instances_do_not_touch_the_shared_resource() -> bool:
	var population: PopulationDefinition = _load_city()
	var first: Array[NpcDefinition] = population.instantiate_npcs()
	var original: StringName = population.npcs[0].dialogue_id
	first[0].dialogue_id = &"cambiado"
	var second: Array[NpcDefinition] = population.instantiate_npcs()
	return population.npcs[0].dialogue_id == original and second[0].dialogue_id == original


func test_problems_report_broken_references() -> bool:
	var entry: ScheduleEntry = ScheduleEntry.new()
	entry.anchor_id = &"plasa"
	var npc: NpcDefinition = NpcDefinition.new()
	npc.id = &"npc_prueba"
	npc.home_anchor = &"plaza"
	npc.work_anchor = &"plaza"
	npc.schedule = [entry]
	var population: PopulationDefinition = PopulationDefinition.new()
	population.sector = &"s1_cusco"
	population.anchors = {&"plaza": Vector2.ZERO}
	population.npcs = [npc, npc]
	var text: String = "\n".join(population.get_problems())
	return text.contains("plasa") and text.contains("ID repetido")


func _load_city() -> PopulationDefinition:
	return load(POPULATION_PATH) as PopulationDefinition
