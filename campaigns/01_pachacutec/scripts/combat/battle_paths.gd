class_name BattlePaths
extends RefCounted
## Rutas de la batalla: por dónde se ataca, se huye y se retiran los heridos.

## Cuesta arriba, por el camino principal hacia el oeste.
const FLEE_GOAL: Vector3 = Vector3(600.0, 0.0, 120.0)
## Al este de aquí empieza el arrabal, con muros que hay que rodear.
const WALLS_FROM_X: float = 1026.0
const STEP_BACK: float = 16.0

## Donde se sientan los heridos. Cero: se apartan de la pelea.
var refuge_center: Vector3 = Vector3.ZERO

var _world: RegionWorld = null


func _init(world: RegionWorld) -> void:
	_world = world


func flee(from: Vector3) -> PackedVector3Array:
	return FleeRun.path_between(_world, from, on_ground(FLEE_GOAL))


## Salida por la entrada que forzaron: el paso, y de vuelta a donde salieron.
## [param route] es su camino de ida; su segundo punto está ya fuera del muro.
func flee_back(from: Vector3, group: BattleGroup) -> PackedVector3Array:
	var home: Vector3 = on_ground(group.get_center())
	var gate: Vector3 = on_ground(Vector3(group.route[1].x, 0.0, group.route[1].y))
	var path: PackedVector3Array = PackedVector3Array()
	if CampAvoidance.flat_distance(from, home) > CampAvoidance.flat_distance(gate, home):
		path = FleeRun.path_between(_world, from, gate)
		path.append(on_ground(Vector3(group.route[0].x, 0.0, group.route[0].y)))
	path.append(home)
	return path


## Camino hasta alguien. Vacío en campo abierto: se va recto.
func toward(from: Vector3, target: Vector3) -> PackedVector3Array:
	if maxf(from.x, target.x) < WALLS_FROM_X:
		return PackedVector3Array()
	return FleeRun.path_between(_world, from, target)


## Cada hueco de la línea tiene su sitio en el refugio.
func refuge(from: Vector3, slot: int) -> PackedVector3Array:
	if refuge_center == Vector3.ZERO:
		var back: Vector3 = Vector3(STEP_BACK, 0.0, 0.0)
		return PackedVector3Array([on_ground(refuge_spot(from + back, slot))])
	return FleeRun.path_between(_world, from, on_ground(refuge_spot(refuge_center, slot)))


static func refuge_spot(center: Vector3, slot: int) -> Vector3:
	return center + Vector3(floorf(slot / 2.0) * 1.8, 0.0, float(slot % 2) * 1.8)


func on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, _world.get_region().height_at(at.x, at.z), at.z)
