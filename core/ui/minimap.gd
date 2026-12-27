class_name Minimap
extends Control
## Mapa redondo de la esquina: lo que hay alrededor, girado hacia donde se mira.
##
## Usa la misma [MapSheet] que el mapa grande. El terreno se dibuja una vez, en
## metros, y al andar solo se mueve; los encargos lejanos se quedan en el borde.

const ROUND_SHADER: String = "res://shared_assets/ui/mapa_redondo.gdshader"
const RADIUS: float = 104.0
const MARGIN: float = 30.0
const PIXELS_PER_METER: float = 1.25
const RIM: Color = Color(0.09, 0.07, 0.05)
const RIM_WIDTH: float = 5.0
const NORTH_RADIUS: float = 12.0
const GOAL_RADIUS: float = 11.0
const ROAD_WIDTH: float = 2.0
const DASH: float = 6.0
const FONT_SIZE: int = 17

var _sheet: MapSheet = null
var _paper: Texture2D = null
var _at: Vector2 = Vector2.INF
var _yaw: float = 0.0
var _round: ShaderMaterial = null
var _land: Node2D = null
var _marks: Control = null


func _ready() -> void:
	theme = UiTheme.build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGIN
	offset_right = RADIUS * 2.0 + MARGIN
	offset_top = -RADIUS * 2.0 - MARGIN
	offset_bottom = -MARGIN
	var disc: Control = _layer("Disc")
	# El rectángulo evita pintar fuera; el shader redondea las esquinas.
	disc.clip_contents = true
	_round = ShaderMaterial.new()
	_round.shader = load(ROUND_SHADER) as Shader
	_round.set_shader_parameter("radius", RADIUS)
	_land = Node2D.new()
	_land.name = "Land"
	_land.material = _round
	_land.position = Vector2.ONE * RADIUS
	_land.draw.connect(_draw_land)
	disc.add_child(_land)
	item_rect_changed.connect(_place_round)
	_place_round()
	_marks = _layer("Marks")
	_marks.draw.connect(_draw_marks)


func show_sheet(sheet: MapSheet) -> void:
	_sheet = sheet
	_paper = load(sheet.paper_path) as Texture2D
	_land.queue_redraw()
	_marks.queue_redraw()


## Los encargos de la hoja han cambiado.
func refresh_marks() -> void:
	_marks.queue_redraw()


## Sigue al jugador. Quieto no cuesta nada.
func follow(at: Vector2, yaw: float) -> void:
	if at.is_equal_approx(_at) and is_equal_approx(yaw, _yaw):
		return
	_at = at
	_yaw = yaw
	var turn: Transform2D = Transform2D(yaw, Vector2.ONE * PIXELS_PER_METER, 0.0, Vector2.ZERO)
	_land.transform = Transform2D(turn.x, turn.y, Vector2.ONE * RADIUS - turn * at)
	_marks.queue_redraw()


## Dónde cae un punto del mundo, en píxeles desde la esquina del mapa.
func to_disc(world: Vector2) -> Vector2:
	return _land.transform * world


## Dónde se pinta una marca: en su sitio o, si queda fuera, junto al borde (sin tapar la N).
func mark_at(world: Vector2) -> Vector2:
	var center: Vector2 = Vector2.ONE * RADIUS
	return center + (to_disc(world) - center).limit_length(RADIUS - NORTH_RADIUS - GOAL_RADIUS)


func _place_round() -> void:
	_round.set_shader_parameter("center", global_position + Vector2.ONE * RADIUS)


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


func _draw_land() -> void:
	if _sheet == null:
		return
	if _paper != null:
		_land.draw_texture_rect(_paper, _sheet.bounds, false)
	var roads: PackedVector2Array = PackedVector2Array()
	var walls: PackedVector2Array = PackedVector2Array()
	for line: MapSheet.Line in _sheet.lines:
		if line.kind == MapSheet.Kind.WATER:
			_land.draw_polyline(line.points, MapCanvas.WATER, line.width)
		elif line.kind == MapSheet.Kind.FORD:
			_land.draw_polyline(line.points, MapCanvas.INK, line.width + 2.5)
			_land.draw_polyline(line.points, MapCanvas.FORD, line.width)
		for index: int in line.points.size() - 1:
			if line.kind == MapSheet.Kind.WALL:
				walls.append_array([line.points[index], line.points[index + 1]])
			elif line.kind == MapSheet.Kind.ROAD:
				_add_dashes(roads, line.points[index], line.points[index + 1])
	if not roads.is_empty():
		_land.draw_multiline(roads, MapCanvas.ROAD, ROAD_WIDTH)
	if not walls.is_empty():
		_land.draw_multiline(walls, MapCanvas.INK, 1.2)
	_draw_buildings()


func _add_dashes(into: PackedVector2Array, from: Vector2, to: Vector2) -> void:
	var way: Vector2 = from.direction_to(to)
	var length: float = from.distance_to(to)
	var done: float = 0.0
	while done < length:
		into.append(from + way * done)
		into.append(from + way * minf(done + DASH, length))
		done += DASH * 1.8


## Todas las casas en una sola orden de dibujo.
func _draw_buildings() -> void:
	var corners: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for plan: PackedVector2Array in _sheet.buildings:
		var first: int = corners.size()
		for index: int in Geometry2D.triangulate_polygon(plan):
			indices.append(first + index)
		corners.append_array(plan)
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		_land.get_canvas_item(), indices, corners, PackedColorArray([MapCanvas.HOUSE])
	)


func _draw_marks() -> void:
	var center: Vector2 = Vector2.ONE * RADIUS
	_marks.draw_arc(center, RADIUS, 0.0, TAU, 96, RIM, RIM_WIDTH, true)
	if _sheet == null or not _at.is_finite():
		return
	for place: MapSheet.Place in _sheet.places:
		var spot: Vector2 = to_disc(place.at)
		if spot.distance_to(center) < RADIUS - 8.0:
			_marks.draw_circle(spot, 5.0, MapCanvas.HALO, true, -1.0, true)
			var color: Color = MapCanvas.YOU if place.is_home else MapCanvas.INK
			_marks.draw_circle(spot, 3.5, color, true, -1.0, true)
	_draw_badge(center + Vector2.UP.rotated(_yaw) * RADIUS, NORTH_RADIUS, RIM, tr("UI_MAP_NORTH"))
	for index: int in _sheet.goals.size():
		if _sheet.goals[index].at.is_finite():
			var goal: Vector2 = mark_at(_sheet.goals[index].at)
			_draw_badge(goal, GOAL_RADIUS, MapCanvas.GOAL, str(index + 1))
	var arrow: PackedVector2Array = PackedVector2Array(
		[Vector2(0, -12), Vector2(8, 9), Vector2(0, 5), Vector2(-8, 9)]
	)
	arrow = Transform2D(0.0, center) * arrow
	_marks.draw_colored_polygon(arrow, MapCanvas.YOU)
	arrow.append(arrow[0])
	_marks.draw_polyline(arrow, Color.WHITE, 1.5, true)


func _draw_badge(at: Vector2, radius: float, color: Color, text: String) -> void:
	_marks.draw_circle(at, radius, color, true, -1.0, true)
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var start: Vector2 = at + Vector2(-width * 0.5, FONT_SIZE * 0.32)
	_marks.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
