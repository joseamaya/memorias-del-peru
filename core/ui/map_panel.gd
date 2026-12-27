class_name MapPanel
extends Control
## Plano ampliado en el centro de la pantalla: a la izquierda los alrededores,
## girados hacia donde se mira; a la derecha la región entera y qué hacer.
##
## Se abre y se cierra con la acción `map` (M). No conoce la campaña: recibe una
## [MapSheet] ya rellena.

signal closed

const MARGIN: int = 34
## Lado de la lámina que gira, en partes del alto de la pantalla.
const SHEET_SHARE: float = 0.75
const SIDE_WIDTH: float = 520.0
## Un paso de persona, en metros.
const STRIDE: float = 0.7
const HERE: float = 12.0
const STEPS_ROUND: float = 10.0
const EIGHTH: float = TAU / 8.0

var canvas: MapCanvas = null
var region: MapCanvas = null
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
	region.custom_minimum_size.y = SIDE_WIDTH / sheet.bounds.size.aspect()
	region.show_sheet(sheet)
	_write_goals()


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
	var key: InputEventKey = event as InputEventKey
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	var turned: MouseButton = wheel.button_index if wheel != null else MOUSE_BUTTON_NONE
	if turned == MOUSE_BUTTON_WHEEL_UP or _is_key(key, 43, KEY_KP_ADD):
		canvas.zoom(1.0)
	elif turned == MOUSE_BUTTON_WHEEL_DOWN or _is_key(key, 45, KEY_KP_SUBTRACT):
		canvas.zoom(-1.0)
	else:
		return
	get_viewport().set_input_as_handled()


func _is_key(key: InputEventKey, unicode: int, keypad: Key) -> bool:
	return key != null and (key.unicode == unicode or key.keycode == keypad)


func _write_goals() -> void:
	for child: Node in _goals.get_children():
		child.queue_free()
	_heading.text = _sheet.heading
	_heading.visible = not _sheet.heading.is_empty()
	if _sheet.goals.is_empty():
		_goals.add_child(_label(tr("UI_MAP_NOTHING"), 18, MapMarks.PALE))
	for index: int in _sheet.goals.size():
		var goal: MapSheet.Goal = _sheet.goals[index]
		var text: String = "%d. %s" % [index + 1, goal.text]
		if goal.at.is_finite():
			text += "\n" + way_to(goal.at)
		_goals.add_child(_label(text, 18, MapMarks.PALE))


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var middle: CenterContainer = CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var board: PanelContainer = PanelContainer.new()
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = MapMarks.PANEL
	back.set_content_margin_all(MARGIN)
	back.content_margin_top = MARGIN * 0.5
	board.add_theme_stylebox_override("panel", back)
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	middle.add_child(board)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	board.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	top.add_child(_label(tr("UI_MAP_TITLE"), 30, MapMarks.PALE))
	var hint: Label = _label(tr("UI_MAP_HINT"), 19, MapMarks.PALE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	top.add_child(hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", MARGIN)
	column.add_child(row)
	canvas = MapCanvas.new()
	canvas.name = "Canvas"
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(canvas)
	row.add_child(_side())
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	canvas.custom_minimum_size = Vector2.ONE * roundf(size.y * SHEET_SHARE)


func _side() -> Control:
	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size.x = SIDE_WIDTH
	side.add_theme_constant_override("separation", 14)
	region = MapCanvas.new()
	region.name = "Region"
	region.is_region = true
	side.add_child(region)
	_heading = _label("", 25, UiTheme.GOLD)
	side.add_child(_heading)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_goals = VBoxContainer.new()
	_goals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goals.add_theme_constant_override("separation", 14)
	scroll.add_child(_goals)
	return side


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
