extends SceneTree
## El jugador suena según lo que pisa: tierra en el campo y en casa, piedra en
## los vados y en el santuario, agua en el río y nada si está quieto.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
const DROP_FRAMES: int = 45
const WALK_FRAMES: int = 75

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null
var _player: PlayerFPS = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("footstep_floor_check")
	WorldStateService.instance().clear()
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await physics_frame
		if _world.get_population() != null and _world.get_population().is_built():
			break
	_player = _world.get_player()
	var earth: Array[AudioStream] = FootstepFloors.EARTH_SOUNDS
	var stone: Array[AudioStream] = FootstepFloors.STONE_SOUNDS
	var river: Vector2 = CuscoRiver.axis_at(-155.0)
	await _check_floor("campo", Vector2(-112.0, -106.0), Vector2.LEFT, earth)
	await _check_floor("orilla", river + Vector2(0.0, 7.0), Vector2.RIGHT, earth)
	await _check_floor("río", river, CuscoRiver.heading(-155.0), RiverWading.SOUNDS)
	for ford: Vector3 in CuscoRiver.fords():
		var across: Vector2 = CuscoRiver.heading(ford.x).orthogonal()
		var from: Vector2 = Vector2(ford.x, ford.y) - across * 2.2
		await _check_floor("vado de x=%.0f" % ford.x, from, across, stone)
	var stair: Vector2 = Vector2(CuscoSanctuary.CENTER.x, CuscoSanctuary.STAIR_FOOT_Z + 1.5)
	await _check_floor("escalinata", stair, Vector2.DOWN, stone, 3.0)
	await _check_floor(
		"terraza", CuscoSanctuary.CENTER + Vector2(-15.0, 0.0), Vector2.DOWN, stone, 5.0
	)
	await _check_home(earth)
	for _i: int in DROP_FRAMES:
		await physics_frame
	_clear()
	for _i: int in WALK_FRAMES:
		await physics_frame
	_steps.check("quieto no suena", _heard().is_empty())
	var ok: bool = _steps.is_ok()
	_steps.report("FLOOR")
	_world.queue_free()
	await process_frame
	quit(0 if ok else 1)


## Anda desde [param at] y comprueba que solo suenan los sonidos esperados.
func _check_floor(
	title: String, at: Vector2, way: Vector2, expected: Array[AudioStream], above: float = 0.7
) -> void:
	var where: Vector3 = Vector3(_origin.x + at.x, 0.0, _origin.z + at.y)
	where.y = _world.get_region().height_at(where.x, where.z) + above
	_player.global_position = where
	_player.velocity = Vector3.ZERO
	_player.rotation.y = atan2(-way.x, -way.y)
	for _i: int in DROP_FRAMES:
		await physics_frame
	await _walk(title, expected)


func _check_home(expected: Array[AudioStream]) -> void:
	var interiors: InteriorController = _world.get_interiors()
	for node: Node in _world.find_children("*", "InteriorDoor", true, false):
		if interiors.enter(node as InteriorDoor):
			break
	_steps.check("se entra en una casa", interiors.is_inside())
	for _i: int in DROP_FRAMES:
		await physics_frame
	await _walk("casa", expected)


func _walk(title: String, expected: Array[AudioStream]) -> void:
	_clear()
	Input.action_press("move_forward")
	for _i: int in WALK_FRAMES:
		await physics_frame
	Input.action_release("move_forward")
	var heard: Array[AudioStream] = _heard()
	var names: Array[String] = []
	for stream: AudioStream in heard:
		names.append(stream.resource_path.get_file())
	print("FLOOR %s: %s" % [title, ", ".join(names)])
	var right: bool = not heard.is_empty()
	for stream: AudioStream in heard:
		right = right and stream in expected
	_steps.check(title, right)


func _clear() -> void:
	for child: Node in AudioManagerService.instance().get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stream = null


func _heard() -> Array[AudioStream]:
	var result: Array[AudioStream] = []
	for child: Node in AudioManagerService.instance().get_children():
		var speaker: AudioStreamPlayer = child as AudioStreamPlayer
		if speaker != null and speaker.stream != null:
			result.append(speaker.stream)
	return result
