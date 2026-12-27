class_name MapLand
extends Node2D
## El plano visto desde arriba: suelo llano y ladera, agua, caminos, casas y muros.
##
## Se dibuja una vez, en metros, y luego solo se mueve, gira o escala. Todos los
## trazos van en una sola orden de dibujo, con el borde suavizado.

const SHADER: String = "res://shared_assets/ui/mapa_plano.gdshader"
const HILLSIDE: Color = Color8(205, 184, 148)
const GROUND: Color = Color8(228, 212, 180)
const STEEP: Color = Color8(194, 172, 135)
const WALL: Color = Color8(84, 56, 38)
const ROOM: Color = Color8(203, 160, 103)
const WATER: Color = Color8(116, 143, 146)
const FORD: Color = Color8(228, 212, 180)
const ROAD: Color = Color8(204, 176, 132)
const HOUSE_WALL: float = 0.9
const NARROWEST_ROAD: float = 3.0
const STRETCH: float = 2.0

var _sheet: MapSheet = null
var _ground: Node2D = null
var _strokes: Node2D = null
var _paper: Texture2D = null
var _materials: Array[ShaderMaterial] = []
## Metros que ocupa un píxel: lo que se difumina el borde de los trazos.
var _pixel: float = 0.0
var _corners: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	for is_ground: bool in [true, false]:
		var layer: Node2D = Node2D.new()
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = load(SHADER) as Shader
		paint.set_shader_parameter("is_ground", is_ground)
		paint.set_shader_parameter("ground_color", GROUND)
		paint.set_shader_parameter("hillside_color", HILLSIDE)
		paint.set_shader_parameter("steep_color", STEEP)
		layer.material = paint
		_materials.append(paint)
		add_child(layer)
		if is_ground:
			_ground = layer
		else:
			_strokes = layer
	_ground.draw.connect(_draw_ground)
	_strokes.draw.connect(_draw_strokes)


func show_sheet(sheet: MapSheet) -> void:
	_sheet = sheet
	_paper = load(sheet.paper_path) as Texture2D
	_ground.queue_redraw()
	_strokes.queue_redraw()


## Pone [param at] en [param middle], con lo que se mira hacia [param yaw] arriba.
func look(at: Vector2, yaw: float, pixels_per_meter: float, middle: Vector2) -> void:
	var turn: Transform2D = Transform2D(yaw, Vector2.ONE * pixels_per_meter, 0.0, Vector2.ZERO)
	transform = Transform2D(turn.x, turn.y, middle - turn * at)
	if not is_equal_approx(_pixel, 1.0 / pixels_per_meter):
		_pixel = 1.0 / pixels_per_meter
		_strokes.queue_redraw()


## Recorta el plano en redondo; [param center] en la pantalla.
func clip_round(center: Vector2, radius: float) -> void:
	for paint: ShaderMaterial in _materials:
		paint.set_shader_parameter("center", center)
		paint.set_shader_parameter("radius", radius)


func _draw_ground() -> void:
	if _sheet != null and _paper != null:
		_ground.draw_texture_rect(_paper, _sheet.bounds, false)


func _draw_strokes() -> void:
	if _sheet == null:
		return
	_corners.clear()
	_colors.clear()
	_indices.clear()
	for kind: MapSheet.Kind in [
		MapSheet.Kind.ROAD, MapSheet.Kind.WATER, MapSheet.Kind.FORD, MapSheet.Kind.WALL
	]:
		for line: MapSheet.Line in _sheet.lines:
			if line.kind == kind:
				_add_line(line)
	for plan: PackedVector2Array in _sheet.buildings:
		_add_building(plan)
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(
			_strokes.get_canvas_item(), _indices, _corners, _colors
		)


func _add_line(line: MapSheet.Line) -> void:
	match line.kind:
		MapSheet.Kind.WATER:
			_add_band(line.points, line.width, WATER)
		MapSheet.Kind.ROAD:
			_add_band(line.points, maxf(line.width, NARROWEST_ROAD), ROAD)
		MapSheet.Kind.FORD:
			_add_band(line.points, line.width, FORD)
		MapSheet.Kind.WALL:
			_add_band(line.points, line.width, WALL)


## Una casa: la paja del techo y sus cuatro muros.
func _add_building(plan: PackedVector2Array) -> void:
	var first: int = _corners.size()
	for index: int in Geometry2D.triangulate_polygon(plan):
		_indices.append(first + index)
	for corner: Vector2 in plan:
		_corners.append(corner)
		_colors.append(ROOM)
	var around: PackedVector2Array = plan.duplicate()
	around.append(plan[0])
	_add_band(around, HOUSE_WALL, WALL)


## Una banda con esquinas en pico y el borde difuminado un píxel.
func _add_band(points: PackedVector2Array, width: float, color: Color) -> void:
	var last: int = points.size() - 1
	var half: float = maxf(width * 0.5, _pixel * 0.5)
	var clear: Color = Color(color, 0.0)
	var is_closed: bool = points[0].is_equal_approx(points[last])
	var first: int = _corners.size()
	for index: int in points.size():
		var before: Vector2 = points[index - 1] if index > 0 else points[0]
		var after: Vector2 = points[index + 1] if index < last else points[last]
		if is_closed and (index == 0 or index == last):
			before = points[last - 1]
			after = points[1]
		var into: Vector2 = before.direction_to(points[index])
		var out: Vector2 = points[index].direction_to(after)
		into = out if into.is_zero_approx() else into
		out = into if out.is_zero_approx() else out
		var side: Vector2 = (into + out).normalized().orthogonal()
		if side.is_zero_approx():
			side = into.orthogonal()
		var stretch: float = minf(1.0 / maxf(side.dot(into.orthogonal()), 0.01), STRETCH)
		for reach: float in [-half - _pixel, -half, half, half + _pixel]:
			_corners.append(points[index] + side * reach * stretch)
			_colors.append(color if absf(reach) <= half else clear)
		if index == last:
			break
		var row: int = first + index * 4
		for lane: int in 3:
			var at: int = row + lane
			_indices.append_array([at, at + 1, at + 5, at, at + 5, at + 4])
