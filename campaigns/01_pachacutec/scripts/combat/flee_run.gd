class_name FleeRun
extends RefCounted
## Carrera de quien huye: sigue una ruta ya calculada y no se queda clavado.
##
## Si en un segundo apenas avanza, pasa al punto siguiente. Quien huye deja la
## escena cuando está lejos del jugador, o cuando lleva demasiado rato y no se
## le ve.

## Corto: con más, se corta la esquina y se topa con el muro que se rodea.
const REACH: float = 0.5
## El último punto no tiene esquina, y puede estar ocupado.
const END_REACH: float = 1.5
const STUCK_SECONDS: float = 1.0
const STUCK_DISTANCE: float = 0.6
## A esta distancia ya no se le echa en falta.
const GONE_DISTANCE: float = 60.0
const HIDDEN_SECONDS: float = 12.0
const HIDDEN_DISTANCE: float = 25.0
const MAX_SECONDS: float = 40.0

var _path: PackedVector3Array = PackedVector3Array()
var _index: int = 0
var _elapsed: float = 0.0
var _since_check: float = 0.0
var _checked_at: Vector3 = Vector3.INF


func _init(path: PackedVector3Array) -> void:
	_path = path


## Dirección plana de la carrera, o cero si no queda ruta.
func direction(at: Vector3, delta: float) -> Vector3:
	_elapsed += delta
	_since_check += delta
	if _checked_at == Vector3.INF:
		_checked_at = at
	elif _since_check >= STUCK_SECONDS:
		if _flat(at - _checked_at).length() < STUCK_DISTANCE:
			_index += 1
		_checked_at = at
		_since_check = 0.0
	while _index < _path.size() and _flat(_path[_index] - at).length() < _reach():
		_index += 1
	if _index >= _path.size():
		return Vector3.ZERO
	return _flat(_path[_index] - at).normalized()


func _reach() -> float:
	return END_REACH if _index == _path.size() - 1 else REACH


## ¿Puede desaparecer sin que se note?
func is_over(distance: float, on_screen: bool) -> bool:
	if distance >= GONE_DISTANCE or _elapsed >= MAX_SECONDS:
		return true
	return _elapsed >= HIDDEN_SECONDS and distance >= HIDDEN_DISTANCE and not on_screen


## Ruta por la malla de navegación de la región, o vacía si no la hay.
static func path_between(world: Node, from: Vector3, goal: Vector3) -> PackedVector3Array:
	var routes: CampaignRoutes = world.get_node_or_null("Routes") as CampaignRoutes
	return routes.get_navmesh_path(from, goal) if routes != null else PackedVector3Array()


static func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
