extends RefCounted
## Misiones por datos (F4 4.2.3): catálogo sin referencias rotas y conversión de
## las banderas de una partida de la versión 1.

const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const DIALOGUE_DIR: String = "res://campaigns/01_pachacutec/data/dialogues"


func test_catalog_is_valid_and_ordered() -> bool:
	var catalog: MissionCatalog = _load_catalog()
	if catalog == null:
		return false
	var problems: PackedStringArray = _problems(catalog)
	for problem: String in problems:
		printerr("MISIONES ", problem)
	var ok: bool = problems.is_empty() and catalog.index_of(&"m01") == 0
	ok = ok and catalog.index_of(&"m02") == 1
	ok = ok and catalog.index_of(&"m03") < catalog.index_of(&"m04")
	ok = ok and catalog.index_of(&"m04") < catalog.index_of(&"m05")
	return ok and catalog.index_of(&"m99") == -1


func test_texts_and_dialogues_exist() -> bool:
	for mission: MissionDefinition in _load_catalog().missions:
		var keys: Array[StringName] = [mission.title_key]
		for stage: MissionStage in mission.stages:
			keys.append_array([stage.title_key, stage.body_key])
			if stage.notice_key != &"":
				keys.append(stage.notice_key)
			for task: MissionTask in stage.tasks:
				keys.append_array([task.start_key, task.done_key])
				if task.asked_key != &"":
					keys.append(task.asked_key)
			for npc: StringName in stage.dialogues:
				# El recuento de la víspera no es un archivo: sale de las entradas.
				if stage.dialogues[npc] in [&"", EveRecount.GRAPH]:
					continue
				if not ResourceLoader.exists("%s/%s.tres" % [DIALOGUE_DIR, stage.dialogues[npc]]):
					printerr("MISIONES diálogo inexistente: ", stage.dialogues[npc])
					return false
		for spot: MissionSpot in mission.spots:
			keys.append(spot.text_key)
			if spot.early_text_key != &"":
				keys.append_array([spot.early_text_key, spot.early_notice_key])
		for key: StringName in keys:
			if tr(String(key)) == String(key):
				printerr("MISIONES sin traducir: ", key)
				return false
	return true


## El diario cuenta los mismos pasos que piden las banderas de la etapa.
func test_tasks_match_the_stage() -> bool:
	for mission: MissionDefinition in _load_catalog().missions:
		for stage: MissionStage in mission.stages:
			var told: int = 0
			for task: MissionTask in stage.tasks:
				if not task.is_valid() or not stage.required_flags.has(task.done_flag):
					printerr("MISIONES paso no válido en ", stage.id, ": ", task.done_flag)
					return false
				told += 1
			if told > 0 and told != stage.required_flags.size():
				printerr("MISIONES faltan pasos en ", stage.id)
				return false
			if stage.required_flags.size() > 1 and told == 0:
				printerr("MISIONES etapa con varias tareas y sin pasos: ", stage.id)
				return false
	return true


func test_problems_report_bad_references() -> bool:
	var stage: MissionStage = MissionStage.new()
	stage.id = &"prueba"
	stage.phase = &"notisia"
	stage.event = &"fiesta"
	stage.dialogues = {&"npc_nadie": &"m01_curaca"}
	var mission: MissionDefinition = MissionDefinition.new()
	mission.id = &"m90"
	mission.stages = [stage]
	var catalog: MissionCatalog = MissionCatalog.new()
	catalog.missions = [mission, mission]
	var text: String = "\n".join(_problems(catalog))
	var ok: bool = text.contains("nada la completa") and text.contains("notisia")
	ok = ok and text.contains("fiesta") and text.contains("npc_nadie")
	return ok and text.contains("ID repetido")


func test_migration_splits_the_old_mission() -> bool:
	var first: Dictionary = _migrated({"m01_etapa": 1.0, "m01_agua": 1.0})
	var ok: bool = first == {"m01_etapa": 1.0, "m01_agua": 1.0}
	var second: Dictionary = _migrated({"m01_etapa": 2.0})
	ok = ok and second == {"m01_etapa": 1, "m01_fin": 1, "m03_etapa": 1}
	var third: Dictionary = _migrated({"m01_etapa": 3.0})
	ok = ok and third.get("m03_fin", 0) == 1 and third.get("m04_etapa", 0) == 1
	ok = ok and not third.has("m04_fin")
	var won: Dictionary = _migrated({"m01_etapa": 3.0, "m01_victoria": 1.0})
	return ok and won.get("m04_fin", 0) == 1


## La batalla deja de ser `m04`: sin ganar se vuelve a la víspera; ganada, están
## las dos hechas y la víspera no deja diario.
func test_migration_splits_the_battle() -> bool:
	var before: Dictionary = _migrated({"m03_etapa": 1.0}, 3)
	var ok: bool = before == {"m03_etapa": 1.0}
	var waiting: Dictionary = _migrated({"m04_etapa": 1.0}, 3)
	ok = ok and waiting == {"m04_etapa": 1.0}
	var won: Dictionary = _migrated({"m04_etapa": 1.0, "m04_fin": 1.0}, 3)
	ok = ok and won == {"m04_fin": 1.0, "m05_etapa": 1, "m05_fin": 1}
	var oldest: Dictionary = _migrated({"m01_etapa": 3.0, "m01_victoria": 1.0})
	return ok and _migrated(oldest, 3).get("m05_fin", 0) == 1


## Un archivo dañado no debe romper la carga.
func test_migration_tolerates_broken_data() -> bool:
	var ok: bool = MissionSaveMigration.migrate({}, 2) == {}
	return ok and MissionSaveMigration.migrate({"world": []}, 2) == {"world": []}


func _migrated(flags: Dictionary, version: int = 2) -> Dictionary:
	var world: Dictionary = {"flags": flags}
	MissionSaveMigration.migrate({"world": world}, version)
	return flags


func _problems(catalog: MissionCatalog) -> PackedStringArray:
	var ids: Array[StringName] = []
	for npc: NpcDefinition in (load(POPULATION_PATH) as PopulationDefinition).npcs:
		ids.append(npc.id)
	return catalog.get_problems(WorldPhases.ORDER, ids, MissionController.EVENTS)


func _load_catalog() -> MissionCatalog:
	return load(MissionController.CATALOG_PATH) as MissionCatalog
