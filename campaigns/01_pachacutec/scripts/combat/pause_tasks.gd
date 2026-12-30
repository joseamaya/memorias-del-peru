class_name PauseTasks
extends Node3D
## La pausa de la batalla (F4-3, C6): tres tareas y tiempo para dos.
##
## Pone los puntos donde se trabaja, cuenta lo hecho y avisa cuando se acaba el
## tiempo. Lo que cambia en el momento siguiente lo aplica [CarmencaBattle].

signal finished
signal task_done(key: StringName)

enum Task { WALL, STONES, WOUNDED }

const STONE_PILE: int = 16
const SLING_STONE: Vector3 = Vector3(0.14, 0.12, 0.13)
const PILE_RADIUS: float = 0.45

var _pause: BattlePause = null
var _paths: BattlePaths = null
var _line: BattleLine = null
var _barricade: EntryBarricade = null
var _points: Array[PausePoint] = []
var _stone_pile: Node3D = null
var _done: Array[Task] = []
var _is_open: bool = false
var _is_carrying: bool = false
var _elapsed: float = 0.0


func setup(paths: BattlePaths, line: BattleLine) -> void:
	_paths = paths
	_line = line


func open(pause: BattlePause) -> void:
	clear()
	_pause = pause
	_is_open = true
	_open_wall()
	_open_stones()
	for ally: AlliedWarrior in _line.get_wounded():
		_open_wounded(ally)


func is_open() -> bool:
	return _is_open


func has_done(task: Task) -> bool:
	return _done.has(task)


func get_done_count() -> int:
	return _done.size()


func is_carrying() -> bool:
	return _is_carrying


## Puntos que se pueden usar ahora.
func get_points() -> Array[PausePoint]:
	return _points.filter(func(one: PausePoint) -> bool: return one.is_available())


func advance(delta: float) -> void:
	if not _is_open:
		return
	_elapsed += delta
	if _done.size() >= _pause.choices or _elapsed >= _pause.limit_seconds:
		close()


## Quita también el muro: la entrada queda abierta otra vez.
func clear() -> void:
	_remove_points()
	if _barricade != null:
		_barricade.queue_free()
		_barricade = null
	_done.clear()
	_is_open = false
	_is_carrying = false
	_elapsed = 0.0


## Se acabó el tiempo. El muro se queda hasta el final del momento siguiente.
func close() -> void:
	_is_open = false
	_is_carrying = false
	_remove_points()
	_barricade.clear_loose()
	finished.emit()


func _remove_points() -> void:
	for point: PausePoint in _points:
		point.queue_free()
	_points.clear()
	if _stone_pile != null:
		_stone_pile.queue_free()
		_stone_pile = null


func _finish(task: Task, key: StringName) -> void:
	_done.append(task)
	task_done.emit(key)


func _open_wall() -> void:
	_barricade = EntryBarricade.new()
	_barricade.name = "Barricade"
	add_child(_barricade)
	_barricade.setup(_pause, _height)
	var middle: Vector2 = (_pause.wall_from + _pause.wall_to) * 0.5
	var size: Vector3 = Vector3(3.4, 1.0, _pause.wall_from.distance_to(_pause.wall_to))
	var point: PausePoint = _add_point(self, middle, size, _pause.course_keys[0])
	point.condition = func() -> bool: return _is_open and not _barricade.is_done()
	point.highlight_target = _barricade.get_loose()
	point.used.connect(_on_wall_used.bind(point))


func _on_wall_used(point: PausePoint) -> void:
	_barricade.add_course()
	if _barricade.is_done():
		_finish(Task.WALL, _pause.wall_done_key)
	else:
		point.text_key = _pause.course_keys[_barricade.get_courses()]


func _open_stones() -> void:
	var spots: Array[Vector2] = []
	for index: int in STONE_PILE:
		var turn: float = float(index) * 2.4
		var reach: float = PILE_RADIUS * sqrt(float(index) / float(STONE_PILE))
		spots.append(_pause.pile + Vector2.from_angle(turn) * reach)
	_stone_pile = EntryBarricade.scatter(spots, SLING_STONE, _height)
	add_child(_stone_pile)
	var size: Vector3 = Vector3(1.4, 0.8, 1.4)
	var take: PausePoint = _add_point(self, _pause.pile, size, _pause.take_key)
	take.condition = func() -> bool:
		return _is_open and not _is_carrying and not has_done(Task.STONES)
	take.highlight_target = _stone_pile
	take.used.connect(
		func() -> void:
			_is_carrying = true
			_stone_pile.visible = false
	)
	var give: PausePoint = _add_point(self, _pause.drop, Vector3(3.6, 1.8, 3.6), _pause.give_key)
	give.condition = func() -> bool: return _is_open and _is_carrying
	give.used.connect(
		func() -> void:
			_is_carrying = false
			_finish(Task.STONES, _pause.stones_done_key)
	)


## El punto va con el herido; hasta que no se sienta no se le puede ayudar.
func _open_wounded(ally: AlliedWarrior) -> void:
	var point: PausePoint = _add_point(ally, Vector2.ZERO, Vector3.ONE * 1.3, _pause.help_key)
	point.condition = func() -> bool: return _is_open and ally.is_seated()
	point.used.connect(
		func() -> void:
			ally.recover()
			if _line.get_wounded().is_empty():
				_finish(Task.WOUNDED, _pause.help_done_key)
	)


func _add_point(parent: Node3D, at: Vector2, size: Vector3, key: StringName) -> PausePoint:
	var point: PausePoint = PausePoint.new()
	parent.add_child(point)
	if parent == self:
		point.global_position = _paths.on_ground(Vector3(at.x, 0.0, at.y))
	point.setup(size, key, Callable())
	_points.append(point)
	return point


func _height(x: float, z: float) -> float:
	return _paths.on_ground(Vector3(x, 0.0, z)).y
