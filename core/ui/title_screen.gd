class_name TitleScreen
extends Control
## Pantalla de título (ADR-0024): nombre del juego, subtítulo de la campaña y
## dos botones, Comenzar y Salir. Es la escena principal del proyecto.
##
## No conoce ninguna campaña: lee la configurada en el proyecto mediante
## [CampaignInfo]. Comenzar tiene el foco, así que Intro también empieza.

const TITLE_KEY: StringName = &"UI_GAME_TITLE"
const START_KEY: StringName = &"UI_START"
const CONTINUE_KEY: StringName = &"UI_CONTINUE"
const QUIT_KEY: StringName = &"UI_QUIT"
const BACKGROUND_COLOR: Color = Color(0.05, 0.04, 0.035, 1.0)
const BACKGROUND_TEXTURE: String = "res://shared_assets/ui/title_background.png"
const MUSIC_PATH: String = "res://shared_assets/audio/musica_intro_over_the_andes.ogg"
const TITLE_FONT_SIZE: int = 82
const SUBTITLE_FONT_SIZE: int = 32
const BUTTON_FONT_SIZE: int = 26
const BUTTON_WIDTH: float = 300.0
const OVERLAY_COLOR: Color = Color(0.02, 0.018, 0.015, 0.62)
const TITLE_COLOR: Color = Color(0.98, 0.94, 0.84, 1.0)

var _campaign: CampaignInfo = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _start_button: Button = null
var _continue_button: Button = null
var _load_button: Button = null
var _slot_list: SaveSlotList = null
var _quit_button: Button = null
var _music: AudioStreamPlayer = null


func _ready() -> void:
	theme = UiTheme.build()
	# Debe responder aunque una pausa anterior hubiera quedado activa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Al volver al título desde la partida, el ratón puede seguir capturado.
	# El título se maneja con el puntero.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_campaign = CampaignInfo.load_configured()
	_build()
	_start_music()
	_start_button.disabled = _campaign == null or not _campaign.has_entry_scene()
	_continue_button.disabled = not can_continue()
	_load_button.disabled = _continue_button.disabled
	_start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# En el título, Esc no pausa: no hay partida que detener.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()


## Campaña que empezará al pulsar Comenzar, o `null` si no hay ninguna válida.
func get_campaign() -> CampaignInfo:
	return _campaign


## Texto visible del título del juego.
func get_title_text() -> String:
	return _title_label.text


## Texto visible del subtítulo de la campaña.
func get_subtitle_text() -> String:
	return _subtitle_label.text


## Botón Comenzar, para las pruebas.
func get_start_button() -> Button:
	return _start_button


## Botón Continuar, para las pruebas.
func get_continue_button() -> Button:
	return _continue_button


## Botón Salir, para las pruebas.
func get_quit_button() -> Button:
	return _quit_button


## Indica si hay una partida guardada que se pueda continuar.
func can_continue() -> bool:
	if _campaign == null or _campaign.id == &"":
		return false
	var manager: SaveManagerService = SaveManagerService.instance()
	return manager != null and SaveSlots.latest(_campaign.id) != &""


## Escena de inicio de la campaña configurada.
func get_start_scene() -> String:
	return _campaign.entry_scene if _campaign != null else ""


## Empieza una partida nueva. Devuelve si se pudo pedir el cambio.
##
## Deja el mundo en su estado inicial: las banderas de la sesión anterior, la
## hora y una carga pendiente no deben sobrevivir a «Comenzar».
func start_campaign() -> bool:
	if _campaign == null or not _campaign.has_entry_scene():
		return false
	var manager: SaveManagerService = SaveManagerService.instance()
	if manager != null:
		manager.cancel_pending_load()
	var campaign_state: CampaignStateService = CampaignStateService.instance()
	if campaign_state != null:
		campaign_state.clear()
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state != null:
		world_state.clear()
	var clock: WorldClockService = WorldClockService.instance()
	if clock != null:
		clock.reset()
	return _enter_scene(&"campaign_start")


## Continúa la partida guardada más reciente, manual o automática. Devuelve si
## se pudo pedir el cambio.
func continue_campaign() -> bool:
	if not can_continue():
		return false
	return load_slot(SaveSlots.latest(_campaign.id))


## Carga una ranura concreta. Devuelve si se pudo pedir el cambio.
func load_slot(slot: StringName) -> bool:
	if _campaign == null or slot == &"":
		return false
	var manager: SaveManagerService = SaveManagerService.instance()
	if manager == null or not manager.has_slot(_campaign.id, slot):
		return false
	if not manager.request_load(_campaign.id, slot):
		return false
	return _enter_scene(&"campaign_continue")


func get_load_button() -> Button:
	return _load_button


func get_slot_list() -> SaveSlotList:
	return _slot_list


## Cambia entre los botones de la portada y la lista de partidas.
func show_slot_list(shown: bool) -> void:
	if shown:
		_slot_list.setup(_campaign.id if _campaign != null else &"", SaveSlotList.Mode.LOAD)
	_slot_list.visible = shown
	for button: Button in [_start_button, _continue_button, _load_button, _quit_button]:
		button.visible = not shown
	if shown:
		_slot_list.focus_first()
	else:
		_load_button.grab_focus()


func _enter_scene(mark: StringName) -> bool:
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.call("set_paused", false)
	_stop_music()
	var scene: String = get_start_scene()
	if scene.is_empty():
		return false
	var changed: bool = get_tree().change_scene_to_file(scene) == OK
	if changed:
		var log_service: SessionLogService = SessionLogService.instance()
		if log_service != null:
			log_service.mark(mark)
	return changed


func _on_quit_pressed() -> void:
	_stop_music()
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.call("request_quit")
	else:
		get_tree().quit()


func _on_start_pressed() -> void:
	start_campaign()


func _on_continue_pressed() -> void:
	continue_campaign()


func _start_music() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream: AudioStream = load(MUSIC_PATH) as AudioStream
	if stream == null:
		return
	_music = AudioStreamPlayer.new()
	_music.name = "TitleMusic"
	_music.stream = stream
	_music.volume_db = -12.0
	if AudioServer.get_bus_index(&"Music") >= 0:
		_music.bus = &"Music"
	add_child(_music)
	_music.play()


func _stop_music() -> void:
	if _music != null and _music.playing:
		_music.stop()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.name = "Background"
	background.color = BACKGROUND_COLOR
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	if ResourceLoader.exists(BACKGROUND_TEXTURE):
		var photo: TextureRect = TextureRect.new()
		photo.name = "Backdrop"
		photo.texture = load(BACKGROUND_TEXTURE) as Texture2D
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.set_anchors_preset(Control.PRESET_FULL_RECT)
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.modulate = Color(0.88, 0.86, 0.82, 1.0)
		add_child(photo)
	var overlay: ColorRect = ColorRect.new()
	overlay.name = "Overlay"
	overlay.color = OVERLAY_COLOR
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	add_child(column)

	_title_label = _make_label("Title", tr(String(TITLE_KEY)), TITLE_FONT_SIZE)
	_title_label.add_theme_color_override("font_color", TITLE_COLOR)
	_title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_title_label.add_theme_constant_override("outline_size", 8)
	column.add_child(_title_label)
	var subtitle: String = ""
	if _campaign != null and not String(_campaign.subtitle_key).is_empty():
		subtitle = tr(String(_campaign.subtitle_key))
	_subtitle_label = _make_label("Subtitle", subtitle, SUBTITLE_FONT_SIZE)
	_subtitle_label.add_theme_color_override("font_color", Color(0.92, 0.84, 0.68, 1.0))
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_subtitle_label.add_theme_constant_override("outline_size", 5)
	column.add_child(_subtitle_label)

	var rule: ColorRect = ColorRect.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(180.0, 1.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = Color(0.84, 0.70, 0.40, 0.8)
	column.add_child(rule)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 40.0)
	column.add_child(spacer)

	_start_button = _make_button("Start", tr(String(START_KEY)))
	_start_button.pressed.connect(_on_start_pressed)
	column.add_child(_start_button)
	_continue_button = _make_button("Continue", tr(String(CONTINUE_KEY)))
	_continue_button.pressed.connect(_on_continue_pressed)
	column.add_child(_continue_button)
	_load_button = _make_button("Load", tr("UI_LOAD"))
	_load_button.pressed.connect(show_slot_list.bind(true))
	column.add_child(_load_button)
	_slot_list = SaveSlotList.new()
	_slot_list.name = "SaveSlots"
	_slot_list.add_theme_constant_override("separation", 14)
	_slot_list.visible = false
	_slot_list.slot_chosen.connect(load_slot)
	_slot_list.closed.connect(show_slot_list.bind(false))
	column.add_child(_slot_list)
	_quit_button = _make_button("Quit", tr(String(QUIT_KEY)))
	_quit_button.pressed.connect(_on_quit_pressed)
	column.add_child(_quit_button)


func _make_label(node_name: String, text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(node_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	return button
