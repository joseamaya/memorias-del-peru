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

@export_group("Honda")
## Solo para quien recibe piedras en la pausa.
@export_range(0.0, 60.0, 0.5) var sling_damage: float = 10.0
@export_range(0.2, 10.0, 0.1, "suffix:s") var sling_cooldown: float = 3.0
@export_range(1.0, 40.0, 0.5, "suffix:m") var sling_range: float = 20.0
@export_range(0.0, 10.0, 0.5, "suffix:m") var sling_min: float = 4.0
