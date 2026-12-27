class_name MapPanel
extends Control
## Mapa a pantalla completa: el papel a la izquierda y qué hacer a la derecha.
##
## Se abre y se cierra con la acción `map` (M). No conoce la campaña: recibe una
## [MapSheet] ya rellena.

signal closed

const MARGIN: int = 36
const SIDE_WIDTH: float = 430.0
const PAN_STEP: float = 90.0
## Un paso de persona, en metros.
const STRIDE: float = 0.7
const HERE: float = 12.0
const STEPS_ROUND: float = 10.0
const EIGHTH: float = TAU / 8.0

var canvas: MapCanvas = null
var _heading: Label = null
var _goals: VBoxContainer = null
var _sheet: MapSheet = null


func _ready() -> void:
	theme = UiTheme.build()
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func open(sheet: MapSheet) -> void:
	_sheet = sheet
	visible = true
	canvas.show_sheet(sheet)
	_write_goals()
	canvas.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## Lo que enseña ahora, para las pruebas.
func get_sheet() -> MapSheet:
	return _sheet


## Textos de los encargos, uno por renglón.
func get_goal_texts() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for child: Node in _goals.get_children():
		if not child.is_queued_for_deletion():
			result.append((child as Label).text)
	return result


## Hacia dónde queda [param goal] y a cuántos pasos.
func way_to(goal: Vector2) -> String:
	var offset: Vector2 = goal - _sheet.player_at
	if offset.length() < HERE:
		return tr("UI_MAP_HERE")
	var eighth: int = posmod(roundi(offset.angle() / EIGHTH), 8)
	var steps: int = roundi(offset.length() / STRIDE / STEPS_ROUND) * int(STEPS_ROUND)
	return tr("UI_MAP_FAR") % [tr("UI_MAP_DIR_%d" % eighth), steps]


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	var middle: Vector2 = canvas.size * 0.5
	var key: InputEventKey = event as InputEventKey
	if event.is_action("ui_left") or event.is_action("move_left"):
		canvas.pan(Vector2.LEFT * PAN_STEP)
	elif event.is_action("ui_right") or event.is_action("move_right"):
		canvas.pan(Vector2.RIGHT * PAN_STEP)
	elif event.is_action("ui_up") or event.is_action("move_forward"):
		canvas.pan(Vector2.UP * PAN_STEP)
	elif event.is_action("ui_down") or event.is_action("move_backward"):
		canvas.pan(Vector2.DOWN * PAN_STEP)
	elif event.is_action("jump"):
		_toggle_region()
	elif key != null and (key.unicode == 43 or key.keycode == KEY_KP_ADD):
		canvas.zoom(1.0, middle)
	elif key != null and (key.unicode == 45 or key.keycode == KEY_KP_SUBTRACT):
		canvas.zoom(-1.0, middle)
	else:
		return
	get_viewport().set_input_as_handled()


func _toggle_region() -> void:
	if canvas.is_whole_region():
		canvas.look_at_player()
	else:
		canvas.look_at_region()


func _write_goals() -> void:
	for child: Node in _goals.get_children():
		child.queue_free()
	_heading.text = _sheet.heading
	_heading.visible = not _sheet.heading.is_empty()
	if _sheet.goals.is_empty():
		_goals.add_child(_label(tr("UI_MAP_NOTHING"), 20, UiTheme.TEXT_COLOR))
	for index: int in _sheet.goals.size():
		var goal: MapSheet.Goal = _sheet.goals[index]
		var text: String = "%d. %s" % [index + 1, goal.text]
		if goal.at.is_finite():
			text += "\n" + way_to(goal.at)
		_goals.add_child(_label(text, 20, UiTheme.TEXT_COLOR))


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	canvas = MapCanvas.new()
	canvas.name = "Canvas"
	canvas.focus_mode = Control.FOCUS_ALL
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(canvas)
	row.add_child(_side())
	column.add_child(_label(tr("UI_MAP_HINT"), 18, UiTheme.MUTED_COLOR))


func _side() -> Control:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size.x = SIDE_WIDTH
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 14)
	scroll.add_child(side)
	side.add_child(_label(tr("UI_MAP_TITLE"), 30, UiTheme.TEXT_COLOR))
	side.add_child(_label(tr("UI_MAP_NOW"), 18, UiTheme.MUTED_COLOR))
	_heading = _label("", 25, UiTheme.GOLD)
	side.add_child(_heading)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override("separation", 16)
	side.add_child(_goals)
	return scroll


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
