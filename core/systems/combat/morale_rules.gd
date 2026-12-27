class_name MoraleRules
extends Resource
## Cuánto ánimo pierde un grupo en combate. Solo datos: los pone la campaña.

## Ánimo que se pierde por cada punto de daño recibido.
@export_range(0.0, 5.0, 0.05) var loss_per_damage: float = 0.6
## Ánimo que perdería quien viera caer o huir a todo su grupo. Cada baja quita
## la parte que le toca: en un grupo grande, una sola pesa menos.
@export_range(0.0, 300.0, 1.0) var loss_group: float = 130.0
## Ánimo que el grupo pierde antes de empezar por cada obra de defensa.
@export_range(0.0, 50.0, 1.0) var loss_per_work: float = 8.0
## Lo que tarda el grupo en reaccionar a una baja: sin espera, todos darían la
## vuelta en el mismo fotograma.
@export_range(0.0, 3.0, 0.05, "suffix:s") var reaction_seconds: float = 0.5
