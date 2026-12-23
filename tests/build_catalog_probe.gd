extends SceneTree
## Carga los catálogos de diálogos, POI, vecinos y misiones con los cargadores del juego e imprime
## cuántos recursos encontró (F4, tarea 4.1.3).
##
## Está pensada para ejecutarse sobre el **paquete exportado**, que guarda los
## recursos de texto como `.tres.remap`:
##
##   godot --headless --main-pack build/linux/memorias-del-peru.x86_64 \
##       --script "$PWD/tests/build_catalog_probe.gd"
##
## La plantilla de exportación ignora `--script`, así que se usa el binario del
## editor con el paquete del build. `tests/` no viaja en el build: el guion se
## pasa por su ruta en disco y solo usa clases que van en el paquete.
## `test_resource_catalog` cubre lo mismo sobre el árbol de origen; esto cubre el
## artefacto, que antes se comprobaba a mano. `origen=build` confirma que se
## leyó un paquete exportado y no el proyecto.

const DIALOGUE_DIR: String = "res://campaigns/01_pachacutec/data/dialogues"
const POI_DIR: String = "res://campaigns/01_pachacutec/data/pois"
const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const MISSIONS_PATH: String = "res://campaigns/01_pachacutec/data/missions/catalogo.tres"
const BARKS_PATH: String = "res://campaigns/01_pachacutec/data/barks/s1_cusco.tres"
const WALLS_PATH: String = "res://campaigns/01_pachacutec/data/pircas/s1_cusco.tres"
const DIALOGUE_COUNT: int = 56
const POI_COUNT: int = 31
const NPC_COUNT: int = 28
const MISSION_COUNT: int = 4
const BARK_SET_COUNT: int = 33
const WALL_COUNT: int = 3
const ERRANDS_PATH: String = "res://campaigns/01_pachacutec/data/encargos/s1_cusco.tres"
const ERRAND_COUNT: int = 6
const NOTES_PATH: String = "res://campaigns/01_pachacutec/data/memoria/fase_1.tres"
const NOTE_COUNT: int = 13


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var presenter: DialoguePresenter = DialoguePresenter.new()
	var dialogues: int = presenter.register_directory(DIALOGUE_DIR)
	presenter.free()
	var discovery: DiscoveryService = DiscoveryService.new()
	# `load_catalog` consulta `/root/WorldState`; el servicio debe estar en el árbol.
	root.add_child(discovery)
	var pois: int = discovery.load_catalog(POI_DIR)
	discovery.free()
	var population: PopulationDefinition = load(POPULATION_PATH) as PopulationDefinition
	var npcs: int = 0
	if population != null and population.get_problems().is_empty():
		npcs = population.npcs.size()
	var catalog: MissionCatalog = load(MISSIONS_PATH) as MissionCatalog
	var missions: int = catalog.missions.size() if catalog != null else 0
	var origin: String = "build" if _is_exported_pack() else "fuente"
	var ok: bool = dialogues == DIALOGUE_COUNT and pois == POI_COUNT and npcs == NPC_COUNT
	var summary: String = (
		"origen=%s dialogos=%d/%d poi=%d/%d vecinos=%d/%d"
		% [origin, dialogues, DIALOGUE_COUNT, pois, POI_COUNT, npcs, NPC_COUNT]
	)
	ok = ok and missions == MISSION_COUNT
	summary += " misiones=%d/%d" % [missions, MISSION_COUNT]
	var barks: BarkCatalog = load(BARKS_PATH) as BarkCatalog
	var bark_sets: int = barks.sets.size() if barks != null else 0
	ok = ok and bark_sets == BARK_SET_COUNT
	summary += " frases=%d/%d" % [bark_sets, BARK_SET_COUNT]
	var walls: WallRepairSet = load(WALLS_PATH) as WallRepairSet
	var wall_count: int = walls.walls.size() if walls != null else 0
	ok = ok and wall_count == WALL_COUNT
	summary += " pircas=%d/%d" % [wall_count, WALL_COUNT]
	var errands: DailyErrandSet = load(ERRANDS_PATH) as DailyErrandSet
	var errand_count: int = errands.errands.size() if errands != null else 0
	ok = ok and errand_count == ERRAND_COUNT
	summary += " encargos=%d/%d" % [errand_count, ERRAND_COUNT]
	var notes: JournalNoteSet = load(NOTES_PATH) as JournalNoteSet
	var note_count: int = notes.notes.size() if notes != null else 0
	ok = ok and note_count == NOTE_COUNT
	summary += " notas=%d/%d" % [note_count, NOTE_COUNT]
	var layouts: int = NeighborhoodLayout.all().size()
	ok = ok and layouts == NeighborhoodLayout.PATHS.size()
	summary += " barrios=%d/%d" % [layouts, NeighborhoodLayout.PATHS.size()]
	if ok:
		print("BUILD_CATALOG_OK ", summary)
	else:
		printerr("BUILD_CATALOG_FAIL ", summary)
	quit(0 if ok else 1)


## Un paquete exportado lista los recursos de texto como `.tres.remap`.
func _is_exported_pack() -> bool:
	for file_name: String in DirAccess.get_files_at(POI_DIR):
		if file_name.ends_with(".remap"):
			return true
	return false
