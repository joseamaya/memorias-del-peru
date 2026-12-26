class_name DressingQueue
extends Node
## Reparte el vestido de un sector en varios fotogramas.
##
## Montar la ciudad entera de una vez paraba el juego más de medio segundo. Los
## sectores se cargan a más de 500 m, así que hay tiempo de vestirlos sin que se
## vea. Si el jugador ya está cerca, se termina en el acto.

signal finished

## Lo que se trabaja en un fotograma antes de dejar el resto para el siguiente.
const BUDGET_USEC: int = 4000
const NEAR: float = 400.0

## A menos de esta distancia se monta de golpe.
var near: float = NEAR

var _tasks: Array[Callable] = []


func add(task: Callable) -> void:
	_tasks.append(task)


func is_finished() -> bool:
	return _tasks.is_empty()


## Empieza a repartir, o lo hace todo si el jugador está al lado.
func start() -> void:
	if _is_player_near():
		finish()


func finish() -> void:
	while not _tasks.is_empty():
		_step()


func _process(_delta: float) -> void:
	if _tasks.is_empty():
		set_process(false)
		return
	if _is_player_near():
		finish()
		return
	var start_usec: int = Time.get_ticks_usec()
	while not _tasks.is_empty() and Time.get_ticks_usec() - start_usec < BUDGET_USEC:
		_step()


func _step() -> void:
	var task: Callable = _tasks.pop_front()
	task.call()
	if _tasks.is_empty():
		finished.emit()


## Sin [SectorStreamer] por encima (pruebas, editor) se monta de golpe.
func _is_player_near() -> bool:
	var sector: Node3D = get_parent() as Node3D
	var streamer: SectorStreamer = sector.get_parent() as SectorStreamer if sector != null else null
	if streamer == null or streamer.get_target() == null:
		return true
	# En planta: el sector está a cota 0 y el jugador, a más de 3000 m.
	var away: Vector3 = streamer.get_target().global_position - sector.global_position
	return Vector2(away.x, away.z).length() < near
