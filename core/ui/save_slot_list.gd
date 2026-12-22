class_name SaveSlotList
extends VBoxContainer
## Lista de ranuras para guardar (pausa) o cargar (portada).
##
## Cada botón dice lo que hay en la ranura: lugar, día y hora. Al guardar solo
## se ofrecen las manuales, y pisar una ocupada pide una segunda pulsación.

signal slot_chosen(slot: StringName)
signal closed

enum Mode { SAVE, LOAD }

const BUTTON_WIDTH: float = 520.0

var _campaign: StringName = &""
var _mode: Mode = Mode.LOAD
var _buttons: Dictionary[StringName, Button] = {}
var _occupied: Dictionary[StringName, bool] = {}
var _armed: StringName = &""
var _back: Button = null


## Prepara la lista para una campaña y la rellena.
func setup(campaign: StringName, mode: Mode) -> void:
	_campaign = campaign
	_mode = mode
	refresh()


## Vuelve a leer las ranuras del disco y reconstruye los botones.
func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_occupied.clear()
	_armed = &""
	var slots: Array[StringName] = SaveSlots.MANUAL if _mode == Mode.SAVE else SaveSlots.all()
	for slot: StringName in slots:
		var info: Dictionary = SaveSlots.summary(_campaign, slot)
		var button: Button = _make_button(describe(slot, info))
		button.name = "Slot_" + String(slot)
		button.disabled = _mode == Mode.LOAD and info.is_empty()
		button.pressed.connect(press.bind(slot))
		add_child(button)
		_buttons[slot] = button
		_occupied[slot] = not info.is_empty()
	_back = _make_button(tr("UI_BACK"))
	_back.name = "Back"
	_back.pressed.connect(_on_back)
	add_child(_back)


## Pulsa una ranura. Devuelve si la ranura quedó elegida; al guardar sobre una
## ranura ocupada la primera pulsación solo pide confirmación.
func press(slot: StringName) -> bool:
	var button: Button = _buttons.get(slot, null)
	if button == null or button.disabled:
		return false
	if _mode == Mode.SAVE and _occupied.get(slot, false) and _armed != slot:
		refresh_texts()
		_armed = slot
		button.text = tr("UI_SLOT_OVERWRITE")
		return false
	_armed = &""
	slot_chosen.emit(slot)
	return true


## Quita la confirmación pendiente y devuelve cada botón a su texto.
func refresh_texts() -> void:
	_armed = &""
	for slot: StringName in _buttons:
		_buttons[slot].text = describe(slot, SaveSlots.summary(_campaign, slot))


func get_slot_button(slot: StringName) -> Button:
	return _buttons.get(slot, null)


func get_back_button() -> Button:
	return _back


## Deja el foco en la primera ranura que se pueda pulsar.
func focus_first() -> void:
	for slot: StringName in _buttons:
		if not _buttons[slot].disabled:
			_buttons[slot].grab_focus()
			return
	if _back != null:
		_back.grab_focus()


## Texto de una ranura: «Ranura 1 — Cerca de … · Día 3 · 07:30».
func describe(slot: StringName, info: Dictionary) -> String:
	var label: String = tr("UI_SLOT_AUTO")
	if SaveSlots.is_manual(slot):
		label = tr("UI_SLOT_MANUAL") % SaveSlots.manual_number(slot)
	if info.is_empty():
		return tr("UI_SLOT_LINE") % [label, tr("UI_SLOT_EMPTY")]
	var day: int = info.get("day", 1)
	var minute: int = info.get("minute", 0)
	var detail: String = tr("UI_SLEPT_DETAIL") % [day, SleepOverlay.format_minute(minute)]
	var place: String = info.get("place", "")
	if not place.is_empty():
		detail = tr("UI_SLOT_PLACE") % [tr("UI_PLACE_NEAR") % place, detail]
	return tr("UI_SLOT_LINE") % [label, detail]


func _on_back() -> void:
	_armed = &""
	closed.emit()


func _make_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return button
