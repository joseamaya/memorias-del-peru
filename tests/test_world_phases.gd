extends RefCounted
## Fases del mundo por datos (F4 4.2.2): lista cerrada, estados de cada sector
## completos, y horarios y POI que solo piden fases existentes.

const PHASES_DIR: String = "res://campaigns/01_pachacutec/data/sector_phases"
const SECTORS_DIR: String = "res://campaigns/01_pachacutec/data/sectors"
const POI_DIR: String = "res://campaigns/01_pachacutec/data/pois"
const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"


func test_order_is_the_closed_list() -> bool:
	var ok: bool = WorldPhases.ORDER.size() == 5
	ok = ok and WorldPhases.ORDER[0] == WorldStateService.INITIAL_PHASE
	ok = ok and WorldPhases.index_of(&"noticia") == 1
	return ok and WorldPhases.index_of(&"notisia") == -1


func test_history_does_not_go_back() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return false
	state.clear()
	var ok: bool = WorldPhases.advance_to(WorldPhases.GUERRA)
	ok = ok and not WorldPhases.advance_to(WorldPhases.NOTICIA)
	ok = ok and state.get_phase() == WorldPhases.GUERRA
	state.clear()
	return ok


func test_sector_files_are_valid() -> bool:
	var files: int = 0
	for file_name: String in ResourceLoader.list_directory(PHASES_DIR):
		if not file_name.ends_with(".tres"):
			continue
		files += 1
		var phase_set: SectorPhaseSet = load(PHASES_DIR.path_join(file_name)) as SectorPhaseSet
		if phase_set == null:
			return false
		var problems: PackedStringArray = phase_set.get_problems(WorldPhases.ORDER, _npc_ids())
		for problem: String in problems:
			printerr("FASES ", problem)
		if not problems.is_empty():
			return false
		if not ResourceLoader.exists("%s/%s.tres" % [SECTORS_DIR, phase_set.sector]):
			printerr("FASES sector inexistente: ", phase_set.sector)
			return false
	return files > 0


func test_problems_report_bad_names() -> bool:
	var entry: SectorPhaseEntry = SectorPhaseEntry.new()
	entry.phase = &"notisia"
	entry.absent_npcs = [&"npc_nadie"]
	var phase_set: SectorPhaseSet = SectorPhaseSet.new()
	phase_set.sector = &"s1_cusco"
	phase_set.entries = [entry]
	var text: String = "\n".join(phase_set.get_problems(WorldPhases.ORDER, _npc_ids()))
	var ok: bool = text.contains("fase desconocida «notisia»")
	ok = ok and text.contains("falta la fase «noticia»")
	return ok and text.contains("NPC desconocido «npc_nadie»")


## Una clave o un índice mal escritos dejarían la franja muda para siempre.
func test_schedules_ask_for_existing_phases() -> bool:
	var conditioned: int = 0
	for npc: NpcDefinition in _city().npcs:
		for entry: ScheduleEntry in npc.schedule:
			for key: StringName in entry.conditions:
				conditioned += 1
				var index: int = entry.conditions[key]
				var limit: int = WorldPhases.ORDER.size()
				if key == WorldPhases.NEWS_KEY or key == WorldPhases.SISTER_KEY:
					limit = 3
				elif key == WorldPhases.LEFT_KEY:
					limit = 2
				elif key == WorldPhases.STORE_KEY:
					limit = WorldPhases.STORE_FULL + 1
				elif key == WorldPhases.EVE_KEY:
					limit = EveNight.BATTLE_DAY + 1
				elif key == WorldPhases.SLINGERS_KEY:
					limit = EveNight.SLINGER_POSTS.size()
				elif key == WorldPhases.AFTER_KEY:
					limit = Aftermath.LATER + 1
				elif key == WorldPhases.WOUNDED_KEY:
					limit = Aftermath.MAX_WOUNDED + 1
				elif key == WorldPhases.TURN_KEY:
					limit = FarmTurn.FALLOW + 1
				elif key == WorldPhases.ELDER_KEY:
					limit = ElderReproach.AWAY + 1
				elif key == WorldPhases.DAY_KEY:
					limit = WorldPhases.DAY_TURNS
				elif key != WorldPhases.CONDITION_KEY:
					limit = 0
				if index < 0 or index >= limit:
					printerr("FASES condición no válida en ", npc.id, ": ", key, "=", index)
					return false
	return conditioned > 0


## Quien se va solo si se avisó al barrio falta con esa condición y no sin ella.
func test_conditional_absences_need_their_condition() -> bool:
	var phase_set: SectorPhaseSet = load(PHASES_DIR.path_join("s1_cusco.tres")) as SectorPhaseSet
	var entry: SectorPhaseEntry = phase_set.get_entry(WorldPhases.NOTICIA)
	var silent: Dictionary[StringName, int] = {WorldPhases.NEWS_KEY: WorldPhases.NEWS_CURACA_ONLY}
	var told: Dictionary[StringName, int] = {WorldPhases.NEWS_KEY: WorldPhases.NEWS_EVERYONE}
	var ok: bool = entry.get_absent({}).is_empty() and entry.get_absent(silent).is_empty()
	ok = ok and entry.get_absent(told).size() == 4
	entry = SectorPhaseEntry.new()
	entry.phase = WorldPhases.PAZ
	entry.conditional_absences = [ConditionalAbsence.new()]
	var broken: SectorPhaseSet = SectorPhaseSet.new()
	broken.entries = [entry]
	var text: String = "\n".join(broken.get_problems(WorldPhases.ORDER, _npc_ids()))
	return ok and text.contains("ausencia sin condición")


func test_pois_use_the_phase_range() -> bool:
	for file_name: String in ResourceLoader.list_directory(POI_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var poi: PoiDefinition = load(POI_DIR.path_join(file_name)) as PoiDefinition
		if poi == null or poi.phase_min < 0 or poi.phase_max >= WorldPhases.ORDER.size():
			return false
		if poi.phase_min > poi.phase_max:
			return false
	return true


## Los objetos de fase no tienen colisión: dentro de una casa no se verían.
func test_props_stay_out_of_houses() -> bool:
	var phase_set: SectorPhaseSet = load(PHASES_DIR.path_join("s1_cusco.tres")) as SectorPhaseSet
	var houses: Array[PackedVector3Array] = CuscoBlockout.house_footprints(Vector3.ZERO, 0.5)
	for entry: SectorPhaseEntry in phase_set.entries:
		for prop: PhaseProp in entry.props:
			for house: PackedVector3Array in houses:
				var outline: PackedVector2Array = PackedVector2Array()
				for corner: Vector3 in house:
					outline.append(Vector2(corner.x, corner.z))
				if Geometry2D.is_point_in_polygon(prop.position, outline):
					printerr("FASES objeto dentro de una casa: ", prop.id)
					return false
	return true


func _city() -> PopulationDefinition:
	return load(POPULATION_PATH) as PopulationDefinition


func _npc_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for npc: NpcDefinition in _city().npcs:
		ids.append(npc.id)
	return ids
