class_name DiscoveryNotes
extends Node
## Entradas de la «Memoria» que se abren al descubrir un lugar o con la historia.
##
## Qué se escribe, con qué sello y con qué ficha está en `data/memoria/`. Al
## cargar se reconstruye desde [WorldState], sin serializar el diario.

const NOTES_PATH: String = "res://campaigns/01_pachacutec/data/memoria/fase_1.tres"
const HINT_SECONDS: float = 5.0

var _world: RegionWorld = null
var _set: JournalNoteSet = null


## Ata el servicio de descubrimiento y reconstruye lo ya abierto.
func setup(world: RegionWorld) -> void:
	_world = world
	_set = load(NOTES_PATH) as JournalNoteSet
	var state: WorldStateService = WorldStateService.instance()
	if state == null or _set == null or world == null:
		push_error("No se pudieron cargar las notas del diario: %s" % NOTES_PATH)
		return
	var discovery: DiscoveryService = world.get_discovery()
	if discovery != null:
		discovery.poi_discovered.connect(_on_discovered)
		# La sesión ya restauró WorldState; el catálogo se cargó antes.
		discovery.sync_discovered()
	state.flag_changed.connect(_on_flag_changed)
	for note: JournalNote in _set.notes:
		if note.is_open(state):
			_open(note, false)


func _on_discovered(id: StringName) -> void:
	for note: JournalNote in _set.notes:
		if note.poi == id:
			_open(note, true)


func _on_flag_changed(key: StringName, value: int) -> void:
	if value == 0:
		return
	for note: JournalNote in _set.notes:
		if note.flag == key and note.is_open(WorldStateService.instance()):
			_open(note, true)


func _open(note: JournalNote, live: bool) -> void:
	var journal: Journal = _world.get_journal()
	if journal == null:
		return
	var added: bool = journal.add_memory(
		note.id, note.title_key, note.body_key, note.badge, note.source
	)
	var hud: PlayerHud = _world.get_player_hud()
	if live and added and hud != null and note.hint_key != &"":
		hud.show_hint(tr(String(note.hint_key)), HINT_SECONDS)
