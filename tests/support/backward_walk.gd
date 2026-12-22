class_name BackwardWalk
extends RefCounted
## Tramo de retroceso del recorrido de Carmenca (F4 4.1.8).
##
## Camina de espaldas con la entrada real del jugador y mide lo cerca que pasa
## de sus aliados. Vive aparte porque `carmenca_flow_check.gd` está en el
## límite de 400 líneas.

## Terreno abierto al este del campamento.
const OPEN_OFFSET: Vector3 = Vector3(30.0, 0.0, 0.0)
const SECONDS: float = 5.0
## Jugador (0,4 m) y aliado (0,35 m) tocándose quedan a 0,75 m.
const MIN_GAP: float = 0.9


## Lleva al jugador a terreno abierto junto al campamento, mirando a -Z.
static func place(player: PlayerFPS, region: CampaignRegion, camp: Vector3) -> void:
	var point: Vector3 = camp + OPEN_OFFSET
	player.global_position = Vector3(point.x, region.height_at(point.x, point.z) + 0.3, point.z)
	player.rotation.y = 0.0


## Menor distancia en planta entre el jugador y un aliado durante el tramo.
## [param allies] devuelve las posiciones de los aliados (`Array[Vector3]`).
static func closest_ally(tree: SceneTree, player: PlayerFPS, allies: Callable) -> float:
	var closest: float = INF
	Input.action_press("move_backward")
	var frames: int = int(SECONDS * float(Engine.physics_ticks_per_second))
	for _frame: int in frames:
		await tree.physics_frame
		var positions: Array[Vector3] = allies.call()
		for ally: Vector3 in positions:
			var offset: Vector3 = ally - player.global_position
			closest = minf(closest, Vector2(offset.x, offset.z).length())
	Input.action_release("move_backward")
	return closest
