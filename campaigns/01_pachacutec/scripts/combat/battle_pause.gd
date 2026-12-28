class_name BattlePause
extends Resource
## El respiro entre dos momentos: qué se puede hacer y para cuánto da el tiempo.
## Solo datos; los puntos van en coordenadas de mundo (x, z).

## Tareas que caben. Al acabar la última, llaman desde la otra entrada.
@export_range(1, 3) var choices: int = 2
## Si no se hace nada, llaman igual.
@export_range(10.0, 600.0, 5.0, "suffix:s") var limit_seconds: float = 120.0
@export var start_key: StringName = &""
## Lleva dos cifras: tareas hechas y tareas que caben.
@export var status_key: StringName = &""

@export_group("Tapar la entrada")
@export var wall_from: Vector2 = Vector2.ZERO
@export var wall_to: Vector2 = Vector2.ZERO
@export_range(0.3, 2.0, 0.05, "suffix:m") var wall_height: float = 1.1
@export var course_keys: Array[StringName] = []
@export var wall_done_key: StringName = &""
## Vecinos que se quedan guardando la entrada si no se tapa, y dónde.
@export_range(0, 3) var guards: int = 2
@export var guard_post: Vector2 = Vector2.ZERO

@export_group("Llevar piedras")
@export var pile: Vector2 = Vector2.ZERO
@export var drop: Vector2 = Vector2.ZERO
@export var take_key: StringName = &""
@export var give_key: StringName = &""
@export var stones_done_key: StringName = &""
## Piedras con las que queda el jugador y vecinos que tiran con honda.
@export_range(0, 40) var stones: int = 12
@export_range(0, 6) var slingers: int = 2

@export_group("Levantar a los heridos")
@export var help_key: StringName = &""
@export var help_done_key: StringName = &""

## Vecinos que van al momento siguiente, pase lo que pase en la pausa.
@export_range(0, 6) var min_allies: int = 3
