class_name ChancaGuard
extends RefCounted
## Zona que guarda un grupo de chancas.
##
## No persiguen al jugador por la región: fuera del radio vuelven a su puesto,
## cada uno al suyo, y cuando el jugador regresa reanudan la pelea.

const RADIUS: float = 60.0
## Sin margen, quien camina por el borde los haría dudar en cada fotograma.
const HYSTERESIS: float = 5.0

var anchor: Vector3 = Vector3.ZERO

var _slot: int = 0
var _count: int = 1
var _post: Vector3 = Vector3.ZERO
var _outside: bool = false


func _init(at: Vector3, slot: int, count: int, tents: Array[CampLayout.Tent]) -> void:
	anchor = at
	_slot = slot
	_count = maxi(count, 1)
	refresh(tents)


## Recalcula el puesto para que no caiga dentro de una tienda.
func refresh(tents: Array[CampLayout.Tent]) -> void:
	_post = ChancaPosts.position(anchor, _slot, _count, tents)


## ¿El jugador ha salido de la zona? Recuerda la respuesta anterior.
func is_outside(player_position: Vector3) -> bool:
	_outside = returns(player_position, anchor, _outside)
	return _outside


## Dirección a su puesto, o cero si ya está.
func heading(at: Vector3) -> Vector3:
	var to_post: Vector3 = Vector3(_post.x - at.x, 0.0, _post.z - at.z)
	return to_post.normalized() if to_post.length() > ChancaPosts.STOP_DISTANCE else Vector3.ZERO


static func within(position: Vector3, at: Vector3) -> bool:
	return CampAvoidance.flat_distance(position, at) <= RADIUS


## Sale a los 60 m y no vuelve a perseguir hasta los 55 m.
static func returns(player_position: Vector3, at: Vector3, was_outside: bool) -> bool:
	var limit: float = RADIUS - (HYSTERESIS if was_outside else 0.0)
	return CampAvoidance.flat_distance(player_position, at) > limit
