class_name PauseMenu
extends Control
## Menú de pausa del HUD.
##
## Vive en el nodo `PausePanel` y no conoce campañas: habla con
## [GameManagerService] para reanudar, volver al título o salir, y con el
## [ManualSaveHost] de la escena para guardar. El HUD lo muestra cuando
## `GameManager` emite `pause_changed`.

## Separación entre el rótulo de pausa y la lista de ranuras.
const SLOTS_TOP: float = 34.0

var _slots: SaveSlotList = null
var _status: Label = null

@onready var _label: Label = $PauseLabel
@onready var _menu: VBoxContainer = $PauseMenu
@onready var _resume: Button = $PauseMenu/Resume
@onready var _save: Button = $PauseMenu/Save
@onready var _title: Button = $PauseMenu/Title
@onready var _quit: Button = $PauseMenu/Quit


func _ready() -> void:
	# Los textos del `.tscn` son claves; se traducen aquí para que el panel
	# funcione también en pruebas que instancian el HUD sin el editor.
	_label.text = tr("UI_PAUSED")
	_resume.text = tr("UI_RESUME")
	_save.text = tr("UI_SAVE")
	_title.text = tr("UI_TITLE")
	_quit.text = tr("UI_QUIT")
	_resume.pressed.connect(_on_resume)
	_save.pressed.connect(request_save)
	_title.pressed.connect(_on_title)
	_quit.pressed.connect(_on_quit)
	_status = Label.new()
	_status.name = "Status"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.add_child(_status)
	_slots = SaveSlotList.new()
	_slots.name = "SaveSlots"
	_slots.set_anchors_preset(Control.PRESET_CENTER)
	_slots.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_slots.offset_top = SLOTS_TOP
	_slots.offset_bottom = SLOTS_TOP
	_slots.add_theme_constant_override("separation", 14)
	_slots.visible = false
	_slots.slot_chosen.connect(_on_slot_chosen)
	_slots.closed.connect(_show_slots.bind(false))
	add_child(_slots)


## Muestra u oculta el menú y deja el foco en «Continuar».
func show_menu(paused: bool) -> void:
	visible = paused
	_show_slots(false)
	_status.text = ""
	# Sin sesión que sepa guardar (pruebas, escenas sueltas) no se ofrece.
	_save.visible = ManualSaveHost.find(get_tree()) != null
	if paused:
		_resume.grab_focus()
	var parent: CanvasItem = get_parent() as CanvasItem
	if parent != null:
		parent.queue_redraw()


## Abre la lista de ranuras, o explica por qué no se puede guardar ahora.
## Devuelve si la lista quedó abierta.
func request_save() -> bool:
	var host: ManualSaveHost = ManualSaveHost.find(get_tree())
	if host == null:
		return false
	var reason: StringName = host.get_save_block_reason()
	if reason != &"":
		_status.text = tr(String(reason))
		return false
	_status.text = ""
	_slots.setup(host.get_save_campaign(), SaveSlotList.Mode.SAVE)
	_show_slots(true)
	return true


## Texto del último aviso de guardado.
func get_status_text() -> String:
	return _status.text


## Lista de ranuras, para las pruebas.
func get_slot_list() -> SaveSlotList:
	return _slots


func _on_slot_chosen(slot: StringName) -> void:
	var host: ManualSaveHost = ManualSaveHost.find(get_tree())
	var saved: bool = host != null and host.save_manual(slot)
	_show_slots(false)
	_status.text = tr("UI_SAVED" if saved else "UI_SAVE_FAILED")


func _show_slots(shown: bool) -> void:
	_slots.visible = shown
	_menu.visible = not shown
	if not visible:
		return
	if shown:
		_slots.focus_first()
	else:
		_save.grab_focus()


func _on_resume() -> void:
	var manager: GameManagerService = GameManagerService.instance()
	if manager != null:
		manager.set_paused(false)
	else:
		visible = false


func _on_title() -> void:
	var manager: GameManagerService = GameManagerService.instance()
	if manager != null:
		manager.return_to_title()
	else:
		get_tree().change_scene_to_file(GameManagerService.TITLE_SCENE)


func _on_quit() -> void:
	var manager: GameManagerService = GameManagerService.instance()
	if manager != null:
		manager.request_quit()
	else:
		get_tree().quit()
