class_name BattlePaths
extends RefCounted
## Por dónde se sale de la batalla: los chancas huyen y los heridos se retiran.

## Cuesta arriba, por el camino principal hacia el oeste.
const FLEE_GOAL: Vector3 = Vector3(600.0, 0.0, 120.0)
## Hacia el arrabal, a la espalda de la línea.
const REFUGE: Vector3 = Vector3(823.0, 0.0, 311.0)

var _world: RegionWorld = null


func _init(world: RegionWorld) -> void:
	_world = world


func flee(from: Vector3) -> PackedVector3Array:
	return FleeRun.path_between(_world, from, _on_ground(FLEE_GOAL))


## Cada hueco de la línea tiene su sitio en el refugio.
func refuge(from: Vector3, slot: int) -> PackedVector3Array:
	return FleeRun.path_between(_world, from, _on_ground(refuge_spot(slot)))


static func refuge_spot(slot: int) -> Vector3:
	return REFUGE + Vector3(floorf(slot / 2.0) * 1.8, 0.0, float(slot % 2) * 1.8)


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, _world.get_region().height_at(at.x, at.z), at.z)
