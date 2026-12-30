class_name BattleMoment
extends Resource
## Un momento de la batalla: dónde se pelea, quién llega y cómo acaba. Solo
## datos; los puntos van en coordenadas de mundo (x, z).

@export var id: StringName = &""
@export var start_key: StringName = &""
@export var end_key: StringName = &""
## Lo que se lee arriba mientras no hay nadie a quien combatir.
@export var status_key: StringName = &""
@export var groups: Array[BattleGroup] = []
## Entrada que se defiende ([DefenseEntry]). Su foso, si está hecho, traga a
## los primeros. Vacía: no hay foso.
@export var entry: StringName = &""
## El mismo momento en otra entrada. Se juega en la que no tenga foso; si las dos
## están igual, en esta.
@export var twin: BattleMoment = null

@export_group("Línea de vecinos")
## Puesto que sostienen y punto al que miran.
@export var line: Vector2 = Vector2.ZERO
@export var facing: Vector2 = Vector2.ZERO
## Hasta dónde salen del puesto. Cero: acompañan al jugador.
@export_range(0.0, 40.0, 0.5, "suffix:m") var hold_radius: float = 0.0
## Puesto al que retroceden cuando llega el segundo grupo. Cero: aguantan.
@export var fall_back: Vector2 = Vector2.ZERO
@export var fall_back_key: StringName = &""
## Donde se sientan los heridos. Cero: se apartan unos metros de la pelea.
@export var refuge: Vector2 = Vector2.ZERO

@export_group("Derrota y final")
@export var respawn: Vector2 = Vector2.ZERO
## Si tiene radio, el momento acaba al llegar aquí y no al romper los grupos.
@export var goal: Vector2 = Vector2.ZERO
@export_range(0.0, 40.0, 0.5, "suffix:m") var goal_radius: float = 0.0

@export_group("Después")
## Respiro antes del momento siguiente. Vacío: se encadenan.
@export var pause: BattlePause = null


## La peor preparada de las dos entradas. [param has_pit] recibe un ID de entrada.
func weakest(has_pit: Callable) -> BattleMoment:
	if twin != null and has_pit.call(entry) and not has_pit.call(twin.entry):
		return twin
	return self


## ¿Está el jugador donde acaba el momento?
func is_goal(at: Vector3) -> bool:
	return goal_radius > 0.0 and Vector2(at.x, at.z).distance_to(goal) <= goal_radius
