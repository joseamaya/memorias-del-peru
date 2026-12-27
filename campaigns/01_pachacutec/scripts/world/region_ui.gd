class_name RegionUi
extends Node
## Interfaz del mundo regional: HUD, diario y conversaciones.
##
## Vive aparte de [RegionWorld] para que el mundo no mezcle streaming, jugador
## e interfaz. La UI no conoce campañas: los grafos se registran por carpeta y
## los textos llegan por clave de localización.

signal journal_closed

const HUD_SCENE: String = "res://core/ui/hud.tscn"
## Grafos de diálogo de la campaña, con el nombre del archivo como ID.
const DIALOGUE_DIR: String = "res://campaigns/01_pachacutec/data/dialogues"

var hud: PlayerHud = null
var map: MapPanel = null
var minimap: MinimapFeed = null
var journal: Journal = null
var dialogue: DialoguePresenter = null
var player: PlayerFPS = null
var combat: PlayerCombat = null


## Monta HUD, diario y presentador. Debe llamarse con el jugador ya creado.
func setup(player_node: PlayerFPS) -> void:
	player = player_node
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "UI"
	add_child(layer)
	var packed: PackedScene = load(HUD_SCENE) as PackedScene
	if packed == null:
		push_error("RegionUi: no se encontró el HUD.")
		return
	hud = packed.instantiate() as PlayerHud
	if hud == null:
		push_error("RegionUi: el HUD no es PlayerHud.")
		return
	hud.name = "HUD"
	layer.add_child(hud)
	hud.bind(player, null)
	map = MapPanel.new()
	map.name = "Map"
	layer.add_child(map)
	map.closed.connect(_on_map_closed)
	minimap = MinimapFeed.new()
	minimap.name = "MinimapFeed"
	add_child(minimap)
	minimap.setup(get_parent() as RegionWorld, self, layer)
	hud.journal_closed.connect(_on_journal_closed)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	player.add_child(combat)
	combat.setup(player, hud)
	journal = Journal.new()
	journal.name = "Journal"
	add_child(journal)
	dialogue = DialoguePresenter.new()
	dialogue.name = "Dialogue"
	add_child(dialogue)
	dialogue.setup(hud, player)
	dialogue.register_directory(DIALOGUE_DIR)
	# Si alguien empieza a hablar con el mapa abierto, el HUD tiene que volver.
	dialogue.started.connect(func(_id: StringName) -> void: map.close())
	# La ayuda de controles es temporal: la etiqueta fija de revisión no se
	# dibuja durante la partida.
	hud.show_hint(tr("UI_CONTROLS_HINT"), 10.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle_map()
		get_viewport().set_input_as_handled()


## Abre o cierra el mapa. Mientras está abierto, el jugador no se mueve.
func toggle_map() -> void:
	if hud == null:
		return
	if map.is_open():
		map.close()
		return
	if dialogue != null and dialogue.is_active():
		return
	close_journal()
	var sheet: MapSheet = RegionMap.sheet_for(get_parent() as RegionWorld)
	# El HUD se esconde entero: sus avisos quedarían encima del papel.
	hud.visible = false
	map.open(sheet)
	player.set_controls_locked(true)
	player.set_pointer_visible(true)


## Abre o cierra el diario. Mientras está abierto, el jugador no se mueve.
func toggle_journal() -> void:
	if hud == null or journal == null:
		return
	if hud.is_journal_open():
		hud.hide_journal()
		return
	if dialogue != null and dialogue.is_active():
		return
	map.close()
	hud.show_journal(journal)
	if player != null:
		player.set_controls_locked(true)


func close_journal() -> void:
	if hud != null and hud.is_journal_open():
		hud.hide_journal()


## Esc cierra el mapa o el diario, o abre/cierra el menú de pausa.
func toggle_pause() -> void:
	if map != null and map.is_open():
		map.close()
		return
	if hud != null and hud.is_journal_open():
		close_journal()
		return
	var manager: GameManagerService = GameManagerService.instance()
	if manager != null:
		manager.set_paused(not manager.is_paused())


func is_journal_open() -> bool:
	return hud != null and hud.is_journal_open()


func _on_map_closed() -> void:
	hud.visible = true
	player.set_pointer_visible(false)
	journal_closed.emit()


func _on_journal_closed() -> void:
	journal_closed.emit()
