class_name MapCanvas
extends Control
## Lámina de una [MapSheet]. La grande gira con el jugador, en el centro, y lleva
## los nombres; la de la región entera va con el norte arriba y solo nombra el
## lugar que señala el ratón.
##
## Solo pinta al abrirse o al acercarla; cerrada no cuesta nada.

## Metros del centro al borde.
const REACH: float = 95.0
const NEAREST: float = 45.0
const FARTHEST: float = 420.0
const ZOOM_STEP: float = 1.2
const RIM_GAP: float = 18.0
const HOVER: float = 16.0

## La región entera, en vez de los alrededores.
var is_region: bool = false
var _sheet: MapSheet = null
var _land: MapLand = null
var _marks: Control = null
var _reach: float = REACH
var _pointed: MapSheet.Place = null


func _ready() -> void:
	clip_contents = true
	_land = MapLand.new()
	_land.name = "Land"
	add_child(_land)
	_marks = Control.new()
	_marks.name = "Marks"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	resized.connect(_apply_view)


func show_sheet(sheet: MapSheet) -> void:
	_sheet = sheet
	_reach = REACH
	_pointed = null
	_land.show_sheet(sheet)
	_apply_view()


## Acerca (o aleja, en negativo) con el jugador siempre en el centro.
func zoom(steps: float) -> void:
	if is_region:
		return
	_reach = clampf(_reach * pow(ZOOM_STEP, -steps), NEAREST, FARTHEST)
	_apply_view()


## Metros del centro al borde, ahora.
func get_reach() -> float:
	return _reach


func to_paper(world: Vector2) -> Vector2:
	return _land.transform * world


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and is_region:
		_point_at(motion.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and is_region:
		_point_at(Vector2.INF)


func _point_at(spot: Vector2) -> void:
	var found: MapSheet.Place = null
	var nearest: float = HOVER
	for place: MapSheet.Place in _sheet.places if _sheet != null else []:
		var gap: float = to_paper(place.at).distance_to(spot)
		if gap < nearest:
			nearest = gap
			found = place
	if found != _pointed:
		_pointed = found
		_marks.queue_redraw()


func _apply_view() -> void:
	if _sheet == null or size.x < 1.0 or size.y < 1.0:
		return
	if is_region:
		var whole: float = maxf(size.x / _sheet.bounds.size.x, size.y / _sheet.bounds.size.y)
		_land.look(_sheet.bounds.get_center(), 0.0, whole, size * 0.5)
	else:
		_land.look(_sheet.player_at, _sheet.player_yaw, _side() / _reach, size * 0.5)
	_marks.queue_redraw()


func _side() -> float:
	return minf(size.x, size.y) * 0.5


func _draw_marks() -> void:
	if _sheet == null:
		return
	if is_region:
		_draw_region()
	else:
		_draw_around()


func _draw_around() -> void:
	var middle: Vector2 = size * 0.5
	var taken: Array[Rect2] = []
	var north: Vector2 = middle + Vector2.UP.rotated(_sheet.player_yaw) * (_side() - RIM_GAP)
	taken.append(Rect2(north, Vector2.ZERO).grow(MapMarks.NORTH_RADIUS))
	taken.append(Rect2(middle, Vector2.ZERO).grow(16.0))
	var frame: Rect2 = Rect2(Vector2.ZERO, size)
	var spots: PackedVector2Array = PackedVector2Array()
	for goal: MapSheet.Goal in _sheet.goals:
		spots.append(_free_spot(goal.at, frame, taken) if goal.at.is_finite() else Vector2.INF)
	for place: MapSheet.Place in _sheet.places:
		var at: Vector2 = to_paper(place.at)
		for shift: float in [24.0, -24.0, 0.0, 44.0]:
			var spot: Vector2 = at + Vector2(0.0, shift)
			var box: Rect2 = MapMarks.text_box(_marks, place.title, spot, MapMarks.FONT_SIZE)
			if frame.encloses(box) and not _is_taken(box, taken):
				taken.append(box)
				MapMarks.draw_text(
					_marks, place.title, spot, MapMarks.FONT_SIZE, MapMarks.INK, true
				)
				break
	MapMarks.draw_north(_marks, north)
	for index: int in spots.size():
		if spots[index].is_finite():
			MapMarks.draw_goal(_marks, spots[index], index + 1)
	MapMarks.draw_player(_marks, middle, 0.0, 12.0)


## El sitio de un encargo o, si queda fuera, el borde en su dirección. Dos en el
## mismo sitio enseñan sus números uno al lado del otro.
func _free_spot(world: Vector2, frame: Rect2, taken: Array[Rect2]) -> Vector2:
	var middle: Vector2 = size * 0.5
	var way: Vector2 = to_paper(world) - middle
	var room: Vector2 = middle - Vector2.ONE * RIM_GAP
	var over: float = maxf(absf(way.x) / room.x, absf(way.y) / room.y)
	var spot: Vector2 = middle + way / maxf(over, 1.0)
	var step: float = MapMarks.GOAL_RADIUS * 2.0 + 2.0
	if spot.x > middle.x:
		step = -step
	var box: Rect2 = Rect2(spot, Vector2.ZERO).grow(MapMarks.GOAL_RADIUS)
	while _is_taken(box, taken) and frame.intersects(box):
		spot.x += step
		box.position.x += step
	taken.append(box)
	return spot


func _is_taken(box: Rect2, taken: Array[Rect2]) -> bool:
	for other: Rect2 in taken:
		if other.intersects(box):
			return true
	return false


func _draw_region() -> void:
	for place: MapSheet.Place in _sheet.places:
		var at: Vector2 = to_paper(place.at)
		var is_pointed: bool = place == _pointed
		_marks.draw_circle(at, 6.0 if is_pointed else 4.5, MapMarks.PAPER, true, -1.0, true)
		var color: Color = MapMarks.HERE if is_pointed else MapMarks.INK
		_marks.draw_circle(at, 4.5 if is_pointed else 3.0, color, true, -1.0, true)
	var here: Vector2 = to_paper(_sheet.player_at)
	MapMarks.draw_player(_marks, here, -_sheet.player_yaw, 11.0)
	if _pointed == null:
		return
	var spot: Vector2 = to_paper(_pointed.at) - Vector2(0.0, 24.0)
	var box: Rect2 = MapMarks.text_box(_marks, _pointed.title, spot, MapMarks.FONT_SIZE).grow(4.0)
	var inside: Vector2 = box.position.clamp(Vector2.ZERO, (size - box.size).max(Vector2.ZERO))
	spot += inside - box.position
	box.position = inside
	_marks.draw_rect(box, MapMarks.PAPER)
	MapMarks.draw_text(_marks, _pointed.title, spot, MapMarks.FONT_SIZE, MapMarks.HERE)
