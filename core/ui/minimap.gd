class_name Minimap
extends Control
## Plano redondo de la esquina: lo que hay alrededor, girado hacia donde se mira.
##
## Usa la misma [MapSheet] que el ampliado. Los encargos lejanos se quedan en el
## borde, en su dirección.

const RADIUS: float = 125.0
const MARGIN: float = 34.0
## Metros del centro al borde.
const REACH: float = 45.0
const RING: float = 5.0
const RIM_GAP: float = 14.0

var _sheet: MapSheet = null
var _at: Vector2 = Vector2.INF
var _yaw: float = 0.0
var _land: MapLand = null
var _marks: Control = null


func _ready() -> void:
	theme = UiTheme.build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGIN
	offset_right = RADIUS * 2.0 + MARGIN
	offset_top = -RADIUS * 2.0 - MARGIN
	offset_bottom = -MARGIN
	# El rectángulo evita pintar fuera; el shader redondea las esquinas.
	var disc: Control = _layer("Disc")
	disc.clip_contents = true
	_land = MapLand.new()
	_land.name = "Land"
	disc.add_child(_land)
	item_rect_changed.connect(_place_round)
	_place_round()
	_marks = _layer("Marks")
	_marks.draw.connect(_draw_marks)


func show_sheet(sheet: MapSheet) -> void:
	_sheet = sheet
	_land.show_sheet(sheet)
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
	_land.look(at, yaw, RADIUS / REACH, Vector2.ONE * RADIUS)
	_marks.queue_redraw()


## Dónde cae un punto del mundo, en píxeles desde la esquina del mapa.
func to_disc(world: Vector2) -> Vector2:
	return _land.transform * world


## Dónde se pinta un encargo: en su sitio o, si queda fuera, junto al borde.
func mark_at(world: Vector2) -> Vector2:
	var center: Vector2 = Vector2.ONE * RADIUS
	var way: Vector2 = to_disc(world) - center
	var spot: Vector2 = center + way.limit_length(RADIUS - RIM_GAP)
	var touching: float = MapMarks.NORTH_RADIUS + MapMarks.GOAL_RADIUS
	if spot.distance_to(_north()) < touching:
		spot = center + way.limit_length(RADIUS - RIM_GAP - touching)
	return spot


func _north() -> Vector2:
	return Vector2.ONE * RADIUS + Vector2.UP.rotated(_yaw) * (RADIUS - RIM_GAP)


func _place_round() -> void:
	_land.clip_round(global_position + Vector2.ONE * RADIUS, RADIUS)


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


func _draw_marks() -> void:
	var center: Vector2 = Vector2.ONE * RADIUS
	_marks.draw_arc(center, RADIUS + RING * 0.4, 0.0, TAU, 96, MapMarks.PANEL, RING, true)
	if _sheet == null or not _at.is_finite():
		return
	MapMarks.draw_north(_marks, _north())
	for index: int in _sheet.goals.size():
		if _sheet.goals[index].at.is_finite():
			MapMarks.draw_goal(_marks, mark_at(_sheet.goals[index].at), index + 1)
	MapMarks.draw_player(_marks, center, 0.0, 10.0)
