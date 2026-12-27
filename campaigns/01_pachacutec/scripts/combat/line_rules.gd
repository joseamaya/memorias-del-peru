class_name LineRules
extends Resource
## Lo que aguantan y pegan los vecinos de la línea. Solo datos.
##
## La línea resiste, pero no gana sola: con el jugador quieto debe acabar
## cediendo (F4-3, C5).

## Daño que aguanta un vecino antes de retirarse herido.
@export_range(1.0, 500.0, 1.0) var health: float = 60.0
@export_range(0.0, 50.0, 0.5) var damage: float = 4.0
@export_range(0.1, 5.0, 0.05, "suffix:s") var cooldown: float = 1.4
