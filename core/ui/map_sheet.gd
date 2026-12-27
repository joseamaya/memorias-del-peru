class_name MapSheet
extends RefCounted
## Lo que enseña el mapa: papel, trazos, lugares conocidos y adónde ir. Todo en
## metros del mundo, en planta (x, z). No conoce la campaña que lo rellena.


## Trazo del plano: un camino, un río, un vado o un muro.
class Line:
	var points: PackedVector2Array = PackedVector2Array()
	var width: float = 1.0
	var kind: Kind = Kind.ROAD


## Lugar con nombre.
class Place:
	var at: Vector2 = Vector2.ZERO
	var title: String = ""
	var is_home: bool = false


## Un paso pendiente: dónde es y qué dice el diario.
class Goal:
	var at: Vector2 = Vector2.ZERO
	var text: String = ""


enum Kind { ROAD, WATER, WALL, FORD }

var paper_path: String = ""
var bounds: Rect2 = Rect2()
var lines: Array[Line] = []
var buildings: Array[PackedVector2Array] = []
var places: Array[Place] = []
var goals: Array[Goal] = []
## Encargo en curso.
var heading: String = ""
var player_at: Vector2 = Vector2.ZERO
var player_yaw: float = 0.0


func add_line(points: PackedVector2Array, width: float, kind: Kind) -> void:
	if points.size() < 2:
		return
	var line: Line = Line.new()
	line.points = points
	line.width = width
	line.kind = kind
	lines.append(line)


func add_place(at: Vector2, title: String, is_home: bool = false) -> void:
	var place: Place = Place.new()
	place.at = at
	place.title = title
	place.is_home = is_home
	places.append(place)


func add_goal(at: Vector2, text: String) -> void:
	var goal: Goal = Goal.new()
	goal.at = at
	goal.text = text
	goals.append(goal)
