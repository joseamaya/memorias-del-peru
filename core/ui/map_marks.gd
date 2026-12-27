class_name MapMarks
extends RefCounted
## Signos que comparten los mapas: tú, el norte, los encargos y los nombres.

const PANEL: Color = Color(0.09, 0.07, 0.055, 0.92)
const PALE: Color = Color(0.93, 0.83, 0.70)
const PAPER: Color = Color(0.89, 0.82, 0.69)
const INK: Color = Color(0.24, 0.15, 0.09)
const HERE: Color = Color(0.72, 0.16, 0.08)
const GOAL: Color = Color(0.93, 0.67, 0.20)
const FONT_SIZE: int = 20
const NORTH_RADIUS: float = 12.0
const GOAL_RADIUS: float = 12.0


## Una flecha que mira hacia [param angle]; cero es arriba.
static func draw_player(on: Control, at: Vector2, angle: float, reach: float) -> void:
	var arrow: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, -1.4), Vector2(0.8, 1.0), Vector2(0.0, 0.5), Vector2(-0.8, 1.0)]
	)
	arrow = Transform2D(angle, Vector2.ONE * reach, 0.0, at) * arrow
	on.draw_colored_polygon(arrow, HERE)
	arrow.append(arrow[0])
	on.draw_polyline(arrow, PALE, 1.5, true)


static func draw_north(on: Control, at: Vector2) -> void:
	on.draw_circle(at, NORTH_RADIUS, PANEL, true, -1.0, true)
	draw_text(on, on.tr("UI_MAP_NORTH"), at, 16, PALE)


static func draw_goal(on: Control, at: Vector2, number: int) -> void:
	on.draw_circle(at, GOAL_RADIUS, INK, true, -1.0, true)
	on.draw_circle(at, GOAL_RADIUS - 2.0, GOAL, true, -1.0, true)
	draw_text(on, str(number), at, 18, INK)


## Texto centrado en [param at]; con [param halo] se lee encima del dibujo.
static func draw_text(
	on: Control, text: String, at: Vector2, size: int, color: Color, halo: bool = false
) -> void:
	var font: Font = on.get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var start: Vector2 = (at + Vector2(-width * 0.5, float(size) * 0.31)).round()
	if halo:
		on.draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, PAPER)
	on.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func text_box(on: Control, text: String, at: Vector2, size: int) -> Rect2:
	var font: Font = on.get_theme_default_font()
	var extent: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	return Rect2(at - extent * 0.5, extent)
