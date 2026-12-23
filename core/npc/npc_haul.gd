class_name NpcHaul
extends RefCounted
## Acarreo de un vecino: se agacha, coge la carga, la lleva y vuelve a por otra.
##
## Mueve al actor entre los dos extremos de su puesto. No se guarda: al volver a
## la calle, empieza de nuevo por coger la carga.

## Lo que tarda en agacharse y levantarse: una vuelta del gesto de trabajar.
const BEND_TIME: float = 2.5
## Momento del gesto en que las manos llegan al suelo.
const GRASP_TIME: float = 1.2
const LOADED_SPEED: float = 1.0
const ARRIVED: float = 0.3

var _spot: WorkSpot = null
var _loaded: bool = false
var _bending: bool = false
var _time: float = 0.0
var _free_speed: float = 0.0


func _init(spot: WorkSpot, mover: NpcMover) -> void:
	_spot = spot
	_free_speed = mover.speed


func is_loaded() -> bool:
	return _loaded


func is_bending() -> bool:
	return _bending


## Un paso de la faena. Mientras el director lo lleva a su puesto, espera.
func advance(position: Vector3, mover: NpcMover, delta: float) -> void:
	if not mover.is_finished():
		return
	if _bending:
		_bend(mover, delta)
		return
	var goal: Vector2 = _spot.haul_to if _loaded else _spot.at
	if Vector2(position.x, position.z).distance_to(goal) <= ARRIVED:
		_bending = true
		_time = 0.0
		return
	mover.set_path(PackedVector3Array([Vector3(goal.x, position.y, goal.y)]))


func release(mover: NpcMover) -> void:
	mover.speed = _free_speed


func _bend(mover: NpcMover, delta: float) -> void:
	var before: float = _time
	_time += delta
	if before < GRASP_TIME and _time >= GRASP_TIME:
		_loaded = not _loaded
		mover.speed = LOADED_SPEED if _loaded else _free_speed
	if _time >= BEND_TIME:
		_bending = false
