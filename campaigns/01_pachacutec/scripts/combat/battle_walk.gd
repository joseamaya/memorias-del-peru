class_name BattleWalk
extends RefCounted
## Rumbo de quien va a por alguien: recto si puede, por la ruta si hay muros.
##
## En campo abierto, la función de rutas no devuelve puntos y se va recto. En el
## arrabal se pide la ruta una vez por segundo y solo se sigue si el objetivo
## está lejos o si rodear es bastante más largo que ir recto: hay una pirca.

const REFRESH_SECONDS: float = 1.0
const NEAR: float = 5.0
const REACH: float = 0.9
const DETOUR: float = 1.5
const DETOUR_MARGIN: float = 2.0

var _route: Callable = Callable()
var _path: PackedVector3Array = PackedVector3Array()
var _index: int = 0
var _since: float = REFRESH_SECONDS


## [param route] recibe origen y destino y devuelve los puntos.
func _init(route: Callable, slot: int = 0) -> void:
	_route = route
	# Cada uno pregunta en su momento: así no caen todas las rutas juntas.
	_since += float(slot % 8) * REFRESH_SECONDS / 8.0


func heading(at: Vector3, target: Vector3, delta: float) -> Vector3:
	var straight: Vector3 = _flat(target - at)
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = fmod(_since, REFRESH_SECONDS)
		_refresh(at, target, straight.length())
	while _index < _path.size() and _flat(_path[_index] - at).length() < REACH:
		_index += 1
	if _index < _path.size():
		return _flat(_path[_index] - at).normalized()
	return straight.normalized()


func _refresh(at: Vector3, target: Vector3, distance: float) -> void:
	_index = 0
	_path = _route.call(at, target) if _route.is_valid() else PackedVector3Array()
	var length: float = 0.0
	for index: int in range(1, _path.size()):
		length += _flat(_path[index] - _path[index - 1]).length()
	if distance < NEAR and length < distance * DETOUR + DETOUR_MARGIN:
		_path.clear()


static func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
