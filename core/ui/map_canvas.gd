class_name MapCanvas
extends Control
## El papel del mapa: dibuja una [MapSheet] y deja acercarla y moverla.
##
## Solo pinta al abrirse o al moverlo; cerrado no cuesta nada.

const CLOSE_SCALE: float = 1.7
const MAX_SCALE: float = 5.0
const ZOOM_STEP: float = 1.2
const INK: Color = Color(0.25, 0.17, 0.10)
const WATER: Color = Color(0.27, 0.45, 0.52)
const ROAD: Color = Color(0.52, 0.30, 0.14)
const HOUSE: Color = Color(0.50, 0.33, 0.20)
const HALO: Color = Color(0.93, 0.87, 0.72, 0.95)
const GOAL: Color = Color(0.72, 0.13, 0.08)
const YOU: Color = Color(0.08, 0.22, 0.42)
const FORD: Color = Color(0.90, 0.84, 0.70)
const FONT_SIZE: int = 20
## Alrededor de un encargo: se busca por allí, no se pisa una cruz.
const GOAL_REACH: float = 14.0

var _sheet: MapSheet = null
var _paper: Texture2D = null
## Punto del mundo en el centro del papel, y píxeles por metro.
var _center: Vector2 = Vector2.ZERO
var _scale: float = CLOSE_SCALE


func _ready() -> void:
	clip_contents = true
	resized.connect(_apply_view)


func show_sheet(sheet: MapSheet) -> void:
	_sheet = sheet
	_paper = load(sheet.paper_path) as Texture2D
	look_at_player()


## Vista de cerca, con el jugador en medio.
func look_at_player() -> void:
	_center = _sheet.player_at
	_scale = CLOSE_SCALE
	_apply_view()


## Vista de toda la región.
func look_at_region() -> void:
	_center = _sheet.bounds.get_center()
	_scale = _smallest_scale()
	_apply_view()


func is_whole_region() -> bool:
	return is_equal_approx(_scale, _smallest_scale())


## Mueve el papel; [param pixels] en pantalla.
func pan(pixels: Vector2) -> void:
	_center += pixels / _scale
	_apply_view()


## Acerca o aleja sin mover lo que hay bajo [param anchor].
func zoom(steps: float, anchor: Vector2) -> void:
	var held: Vector2 = to_world(anchor)
	_scale = clampf(_scale * pow(ZOOM_STEP, steps), _smallest_scale(), MAX_SCALE)
	_center = held - (anchor - size * 0.5) / _scale
	_apply_view()


func to_paper(world: Vector2) -> Vector2:
	return (world - _center) * _scale + size * 0.5


func to_world(paper: Vector2) -> Vector2:
	return (paper - size * 0.5) / _scale + _center


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1.0, button.position)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(-1.0, button.position)
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pan(-motion.relative)


## El papel siempre llena el marco.
func _smallest_scale() -> float:
	return maxf(size.x / _sheet.bounds.size.x, size.y / _sheet.bounds.size.y)


func _apply_view() -> void:
	if _sheet == null or size.x < 1.0 or size.y < 1.0:
		return
	_scale = maxf(_scale, _smallest_scale())
	var half: Vector2 = size * 0.5 / _scale
	_center = _center.clamp(_sheet.bounds.position + half, _sheet.bounds.end - half)
	queue_redraw()


func _draw() -> void:
	if _sheet == null:
		return
	var corner: Vector2 = to_paper(_sheet.bounds.position)
	if _paper != null:
		draw_texture_rect(_paper, Rect2(corner, _sheet.bounds.size * _scale), false)
	_draw_lines()
	draw_set_transform(size * 0.5 - _center * _scale, 0.0, Vector2.ONE * _scale)
	for plan: PackedVector2Array in _sheet.buildings:
		draw_colored_polygon(plan, HOUSE)
	draw_set_transform(Vector2.ZERO)
	var taken: Array[Rect2] = []
	_draw_goals(taken)
	_draw_player(taken)
	_draw_places(taken)
	_draw_north()


func _draw_lines() -> void:
	for line: MapSheet.Line in _sheet.lines:
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in line.points:
			points.append(to_paper(point))
		match line.kind:
			MapSheet.Kind.WATER:
				draw_polyline(points, WATER, maxf(line.width * _scale, 2.0), true)
			MapSheet.Kind.FORD:
				# Se ve más grande de lo que es: por aquí se cruza.
				var width: float = maxf(line.width * _scale, 9.0)
				draw_polyline(points, INK, width + 3.0)
				draw_polyline(points, FORD, width)
			MapSheet.Kind.WALL:
				if _scale > 0.8:
					draw_polyline(points, INK, maxf(line.width * _scale, 1.0), true)
			MapSheet.Kind.ROAD:
				for index: int in points.size() - 1:
					draw_dashed_line(points[index], points[index + 1], ROAD, 2.5, 9.0, true, true)


func _draw_goals(taken: Array[Rect2]) -> void:
	for index: int in _sheet.goals.size():
		if not _sheet.goals[index].at.is_finite():
			continue
		var at: Vector2 = to_paper(_sheet.goals[index].at)
		var reach: float = maxf(GOAL_REACH * _scale, 13.0)
		draw_circle(at, reach, Color(GOAL, 0.16), true, -1.0, true)
		draw_arc(at, reach, 0.0, TAU, 40, GOAL, 2.5, true)
		var badge: Vector2 = _free_badge(at, taken)
		draw_circle(badge, 12.0, GOAL, true, -1.0, true)
		_write(str(index + 1), badge + Vector2(0.0, 6.0), Color.WHITE, Color.TRANSPARENT)
		taken.append(Rect2(badge - Vector2.ONE * 13.0, Vector2.ONE * 26.0))


## Dos encargos en el mismo sitio enseñan sus números uno al lado del otro.
func _free_badge(at: Vector2, taken: Array[Rect2]) -> Vector2:
	var badge: Vector2 = at
	while _is_taken(Rect2(badge - Vector2.ONE * 12.0, Vector2.ONE * 24.0), taken):
		badge.x += 26.0
	return badge


func _draw_player(taken: Array[Rect2]) -> void:
	var at: Vector2 = to_paper(_sheet.player_at)
	var arrow: PackedVector2Array = PackedVector2Array(
		[Vector2(0, -17), Vector2(11, 12), Vector2(0, 6), Vector2(-11, 12)]
	)
	arrow = Transform2D(-_sheet.player_yaw, at) * arrow
	draw_colored_polygon(arrow, YOU)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color.WHITE, 2.0, true)
	_label(tr("UI_MAP_YOU"), at, YOU, taken)


func _draw_places(taken: Array[Rect2]) -> void:
	for place: MapSheet.Place in _sheet.places:
		var at: Vector2 = to_paper(place.at)
		if not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var color: Color = YOU if place.is_home else INK
		draw_circle(at, 4.5, HALO, true, -1.0, true)
		draw_circle(at, 3.0, color, true, -1.0, true)
		_label(place.title, at, color, taken)


func _draw_north() -> void:
	var at: Vector2 = Vector2(size.x - 44.0, 62.0)
	draw_circle(at + Vector2(0.0, 2.0), 32.0, HALO, true, -1.0, true)
	draw_colored_polygon(
		PackedVector2Array([at + Vector2(0, -24), at + Vector2(8, 4), at + Vector2(-8, 4)]), INK
	)
	_write(tr("UI_MAP_NORTH"), at + Vector2(0.0, 23.0), INK, Color.TRANSPARENT)


## Escribe un nombre donde quepa: debajo, encima o a los lados. Si no cabe, se
## queda solo el punto y el nombre sale al acercarse.
func _label(text: String, at: Vector2, color: Color, taken: Array[Rect2]) -> void:
	var font: Font = get_theme_default_font()
	var extent: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var side: float = extent.x * 0.5 + 14.0
	for shift: Vector2 in [
		Vector2(0, 24), Vector2(0, -24), Vector2(side, 0), Vector2(-side, 0), Vector2(0, 44)
	]:
		var box: Rect2 = Rect2(at + shift - extent * 0.5, extent)
		if _is_taken(box, taken) or not Rect2(Vector2.ZERO, size).encloses(box):
			continue
		taken.append(box)
		_write(text, at + shift + Vector2(0.0, extent.y * 0.28), color, HALO)
		return


func _is_taken(box: Rect2, taken: Array[Rect2]) -> bool:
	for other: Rect2 in taken:
		if other.intersects(box):
			return true
	return false


## Texto centrado en [param at], con un borde claro para leerlo sobre el dibujo.
func _write(text: String, at: Vector2, color: Color, halo: Color) -> void:
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var start: Vector2 = at - Vector2(width * 0.5, 0.0)
	if halo.a > 0.0:
		draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 9, halo)
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
