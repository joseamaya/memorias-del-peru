extends RefCounted
## Clasificación del contenido (F4 4.2.11): todo texto que piden los datos y el
## código existe, cada nota del diario lleva sello y ficha, y esa ficha está en el
## registro histórico con su estado aprobado.

const DATA_DIR: String = "res://campaigns/01_pachacutec/data"
const SCRIPTS_DIR: String = "res://campaigns/01_pachacutec/scripts"
const TEXTS_PATH: String = "res://campaigns/01_pachacutec/localization/pachacutec_texts.csv"
const REGISTRY_PATH: String = "res://campaigns/01_pachacutec/documentation/registro_historico.md"
const POI_DIR: String = "res://campaigns/01_pachacutec/data/pois"
const KEY_PATTERN: String = '&?"(PCH_[A-Z0-9_]*[A-Z0-9])"'
## Estados con los que una ficha todavía no puede sostener contenido del juego.
const OPEN_STATES: Array[String] = ["pendiente", "propuesto"]
const STATE_LABEL: String = "- Estado de verificación: "
const SOURCE_PATTERN: String = '&"(PCH-[0-9]{3})"'
## Lugares que se abren en la fase 1 del mundo.
const PHASE_POIS: Array[StringName] = [
	&"poi_09", &"poi_17", &"poi_18", &"poi_19", &"poi_20", &"poi_21", &"poi_22", &"poi_31"
]
## Nombres que la ficha PCH-027 reserva para después de la guerra.
const RESERVED_ON_SCREEN: Array[String] = ["Coricancha", "mercado"]


func test_every_text_exists() -> bool:
	var texts: Dictionary[String, String] = _read_texts()
	var missing: int = 0
	var used: Dictionary[String, String] = _find_all(KEY_PATTERN)
	for key: String in used:
		if not texts.has(key) or texts[key].strip_edges().is_empty():
			printerr("CONTENIDO sin texto: ", key, " en ", used[key])
			missing += 1
	return missing == 0 and used.size() > 100


## Una coma sin comillas parte el texto y en pantalla sale cortado.
func test_no_text_is_cut_by_a_comma() -> bool:
	for path: String in [TEXTS_PATH, "res://core/localization/core_texts.csv"]:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() > 2:
				printerr("CONTENIDO texto cortado por una coma: ", row[0])
				return false
	return true


func test_every_source_is_approved() -> bool:
	var registry: String = FileAccess.get_file_as_string(REGISTRY_PATH)
	var wrong: int = 0
	var used: Dictionary[String, String] = _find_all(SOURCE_PATTERN)
	for id: String in used:
		var start: int = registry.find("### %s " % id)
		var next: int = registry.find("\n### ", start + 1)
		if next < 0:
			next = registry.length()
		var card: String = registry.substr(start, next - start) if start >= 0 else ""
		if not card.contains("- Clasificación: ") or _is_open(card):
			printerr("CONTENIDO ficha ausente o sin aprobar: ", id, " en ", used[id])
			wrong += 1
	return wrong == 0 and used.size() > 5


func _is_open(card: String) -> bool:
	var at: int = card.find(STATE_LABEL)
	if at < 0:
		return true
	var state: String = card.substr(at + STATE_LABEL.length()).lstrip("*")
	for word: String in OPEN_STATES:
		if state.begins_with(word):
			return true
	return false


func test_notes_are_valid_and_unique() -> bool:
	var notes: JournalNoteSet = load(DiscoveryNotes.NOTES_PATH) as JournalNoteSet
	var seen: Dictionary[StringName, bool] = {}
	var places: Array[StringName] = []
	for note: JournalNote in notes.notes:
		if not note.is_valid() or seen.has(note.id):
			printerr("CONTENIDO nota no válida o repetida: ", note.id)
			return false
		seen[note.id] = true
		if note.poi != &"":
			places.append(note.poi)
	# Los StringName no se ordenan alfabéticamente: se compara como conjunto.
	for poi: StringName in PHASE_POIS:
		if not places.has(poi):
			printerr("CONTENIDO lugar de la fase sin nota: ", poi)
			return false
	return places.size() == PHASE_POIS.size()


func test_places_are_classified() -> bool:
	for file_name: String in ResourceLoader.list_directory(POI_DIR):
		var poi: PoiDefinition = load(POI_DIR.path_join(file_name)) as PoiDefinition
		if poi == null or poi.classification.is_empty() or poi.display_name.is_empty():
			printerr("CONTENIDO lugar sin clasificar: ", file_name)
			return false
	return true


func test_reserved_names_stay_off_screen() -> bool:
	var texts: Dictionary[String, String] = _read_texts()
	for key: String in texts:
		for word: String in RESERVED_ON_SCREEN:
			if texts[key].containsn(word):
				printerr("CONTENIDO nombre reservado en ", key, ": ", word)
				return false
	return true


func _read_texts() -> Dictionary[String, String]:
	var texts: Dictionary[String, String] = {}
	var file: FileAccess = FileAccess.open(TEXTS_PATH, FileAccess.READ)
	while file != null and not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 2:
			texts[row[0]] = row[1]
	return texts


## Lo que captura [param pattern] en los datos y el código, y dónde apareció.
func _find_all(pattern: String) -> Dictionary[String, String]:
	var regex: RegEx = RegEx.create_from_string(pattern)
	var found: Dictionary[String, String] = {}
	var pending: Array[String] = [DATA_DIR, SCRIPTS_DIR]
	while not pending.is_empty():
		var dir: String = pending.pop_back()
		for child: String in DirAccess.get_directories_at(dir):
			pending.append(dir.path_join(child))
		for file_name: String in DirAccess.get_files_at(dir):
			if not (file_name.ends_with(".tres") or file_name.ends_with(".gd")):
				continue
			var path: String = dir.path_join(file_name)
			for hit: RegExMatch in regex.search_all(FileAccess.get_file_as_string(path)):
				found[hit.get_string(1)] = path
	return found
