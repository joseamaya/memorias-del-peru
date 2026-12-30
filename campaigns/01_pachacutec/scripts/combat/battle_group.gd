class_name BattleGroup
extends Resource
## Un grupo de chancas dentro de un momento de la batalla. Solo datos; los
## puntos van en coordenadas de mundo (x, z).

@export_range(1, 8) var count: int = 4
## Centro del que sale el grupo y cuánto se abre: con 1, un anillo de 13 m.
@export var at: Vector2 = Vector2.ZERO
@export_range(0.1, 1.0, 0.05) var spread: float = 1.0
## Camino hasta el arrabal. Lo dejan en cuanto tienen a alguien cerca.
@export var route: PackedVector2Array = PackedVector2Array()
## Punto que guardan: si el jugador se aleja, vuelven a él.
@export var anchor: Vector2 = Vector2.ZERO
## Esperan quietos hasta que alguien se acerca a esta distancia. Cero: atacan ya.
@export_range(0.0, 60.0, 1.0, "suffix:m") var wake_radius: float = 0.0
## Sale sin esperar a que caiga el grupo anterior, si hay sitio.
@export var early: bool = false

## Al romperse salen por donde entraron. Si no, huyen por el camino de Carmenca.
@export var flees_back: bool = false


func get_anchor() -> Vector3:
	return Vector3(anchor.x, 0.0, anchor.y)


func get_center() -> Vector3:
	return Vector3(at.x, 0.0, at.y)
