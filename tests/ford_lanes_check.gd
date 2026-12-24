extends SceneTree
## Los vados se cruzan por cualquier sitio: cinco carriles, tres ángulos y los
## dos sentidos. `river_check` solo prueba el centro y no veía los atascos.
## Con el `safe_margin` por defecto del jugador (0,001) fallan varios cruces.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 150
const LANES: Array[float] = [-0.7, -0.35, 0.1, 0.25, 0.7]
const SKEWS: Array[float] = [-0.15, 0.04, 0.12]
## Metros desde el eje del río donde empieza y acaba cada cruce.
const REACH: float = 6.8
const TRAVEL: float = 12.6
const MAX_FRAMES: int = 330
## Los vecinos también paran al jugador, y aquí solo se mira el suelo.
const NEIGHBOUR_LAYER: int = 32

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
var _world: RegionWorld = null
var _player: PlayerFPS = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("ford_lanes_check")
	WorldStateService.instance().clear()
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await physics_frame
	_player = _world.get_player()
	_player.collision_mask &= ~NEIGHBOUR_LAYER
	var tried: int = 0
	var stuck: int = 0
	for ford: Vector3 in CuscoRiver.fords():
		for way: float in [-1.0, 1.0]:
			for lane: float in LANES:
				for skew: float in SKEWS:
					tried += 1
					if not await _cross(ford, way, lane, skew):
						stuck += 1
						print("LANES atasco x=%.0f %.0f %.2f %.2f" % [ford.x, way, lane, skew])
	print("LANES cruces=%d atascos=%d" % [tried, stuck])
	var ok: bool = tried == 90 and stuck == 0
	print("LANES_OK" if ok else "LANES_FAIL")
	_world.queue_free()
	await process_frame
	quit(0 if ok else 1)


func _cross(ford: Vector3, way: float, lane: float, skew: float) -> bool:
	var along: Vector2 = CuscoRiver.heading(ford.x)
	var ahead: Vector2 = along.orthogonal() * way
	var start: Vector2 = Vector2(ford.x, ford.y) + along * lane * (ford.z - 0.2) - ahead * REACH
	var where: Vector3 = Vector3(_origin.x + start.x, 0.0, _origin.z + start.y)
	where.y = _world.get_region().height_at(where.x, where.z) + 0.1
	_player.global_position = where
	_player.velocity = Vector3.ZERO
	var look: Vector2 = ahead.rotated(skew)
	_player.rotation.y = atan2(-look.x, -look.y)
	Input.action_press("move_forward")
	var arrived: bool = false
	for _i: int in MAX_FRAMES:
		await physics_frame
		var walked: Vector3 = _player.global_position - where
		if Vector2(walked.x, walked.z).dot(ahead) > TRAVEL:
			arrived = true
			break
	Input.action_release("move_forward")
	return arrived
