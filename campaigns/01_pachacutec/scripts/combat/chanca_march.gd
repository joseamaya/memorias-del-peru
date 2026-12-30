class_name ChancaMarch
extends RefCounted
## Lo que hace un chanca antes de pelear: esperar, bajar por el camino o caer
## en el foso que no ha visto.

## Bajan corriendo: más que su paso de pelea.
const SPEED: float = 4.0
## Con alguien a esta distancia dejan el camino y van a por él.
const ENGAGE_DISTANCE: float = 9.0
const REACH: float = 2.0
## Desde aquí, el condenado va derecho al foso.
const PIT_SIGHT: float = 17.0
const PIT_REACH: float = 1.0

var _route: PackedVector2Array = PackedVector2Array()
var _index: int = 0
var _wake_radius: float = 0.0
var _is_waiting: bool = false
var _is_doomed: bool = false
var _pit: Vector3 = Vector3.ZERO


func _init(route: PackedVector2Array = PackedVector2Array(), wake_radius: float = 0.0) -> void:
	_route = route
	_wake_radius = wake_radius
	_is_waiting = wake_radius > 0.0


## Este no verá el foso.
func doom(pit: Vector3) -> void:
	_pit = pit
	_is_doomed = true


func is_waiting() -> bool:
	return _is_waiting


func is_doomed() -> bool:
	return _is_doomed


func is_over() -> bool:
	return not _is_waiting and not _is_doomed and _index >= _route.size()


func wake() -> void:
	_is_waiting = false


## Mira si toca despertar o dejar el camino. [param rival] es la distancia al
## más cercano.
func notice(rival: float) -> void:
	if _is_waiting and rival <= _wake_radius:
		_is_waiting = false
	if rival <= ENGAGE_DISTANCE:
		_index = _route.size()


func has_fallen(at: Vector3) -> bool:
	return _is_doomed and CampAvoidance.flat_distance(at, _pit) <= PIT_REACH


## Dirección de la marcha, o cero si espera.
func heading(at: Vector3) -> Vector3:
	if _is_waiting:
		return Vector3.ZERO
	var flat: Vector2 = Vector2(at.x, at.z)
	while _index < _route.size() and flat.distance_to(_route[_index]) < REACH:
		_index += 1
	var sees_pit: bool = CampAvoidance.flat_distance(at, _pit) <= PIT_SIGHT
	if _is_doomed and (sees_pit or _index >= _route.size()):
		return Vector3(_pit.x - at.x, 0.0, _pit.z - at.z).normalized()
	if _index >= _route.size():
		return Vector3.ZERO
	var to: Vector2 = (_route[_index] - flat).normalized()
	return Vector3(to.x, 0.0, to.y)
