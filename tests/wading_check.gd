extends SceneTree
## Meterse en el río cuesta tiempo: dentro se anda a media velocidad, no se
## corre y el salto es corto; por las piedras se pasa como en tierra.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 120
const GAIT_FRAMES: int = 90
## Entre dos vados, lejos de los dos.
const FREE_X: float = -155.0

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null
var _player: PlayerFPS = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("wading_check")
	WorldStateService.instance().clear()
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await physics_frame
	_player = _world.get_player()
	var middle: Vector2 = CuscoRiver.axis_at(FREE_X)
	var bank: Vector2 = middle + CuscoRiver.heading(FREE_X).orthogonal() * 9.0
	var dry_walk: float = await _gait(bank, false)
	var dry_run: float = await _gait(bank, true)
	var dry_jump: float = await _jump(bank)
	var wet_walk: float = await _gait(middle, false)
	var wet_run: float = await _gait(middle, true)
	var wet_jump: float = await _jump(middle)
	print(
		(
			"WADING tierra %.2f/%.2f/%.2f agua %.2f/%.2f/%.2f"
			% [dry_walk, dry_run, dry_jump, wet_walk, wet_run, wet_jump]
		)
	)
	_steps.check("en tierra se corre", dry_run > dry_walk * 1.4)
	_steps.check("el agua frena", wet_walk < dry_walk * 0.65 and wet_walk > dry_walk * 0.35)
	_steps.check("en el agua no se corre", wet_run < wet_walk * 1.15)
	_steps.check("en el agua se salta menos", wet_jump < dry_jump * 0.6 and wet_jump > 0.1)
	await _check_water_line()
	await _check_splash(middle, bank)
	await _check_fords()
	await _check_way_out()
	await _check_room()
	var ok: bool = _steps.is_ok()
	_steps.report("WADING")
	_world.queue_free()
	await process_frame
	quit(0 if ok else 1)


## Velocidad estable al andar río abajo desde [param at].
func _gait(at: Vector2, running: bool) -> float:
	await _drop(at)
	Input.action_press("move_forward")
	if running:
		Input.action_press("run")
	for _i: int in GAIT_FRAMES:
		await physics_frame
	var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
	Input.action_release("move_forward")
	Input.action_release("run")
	return speed


## Lo que suben los pies en un salto.
func _jump(at: Vector2) -> float:
	await _drop(at)
	var floor_y: float = _player.global_position.y
	var top: float = floor_y
	Input.action_press("jump")
	for _i: int in 50:
		await physics_frame
		top = maxf(top, _player.global_position.y)
	Input.action_release("jump")
	return top - floor_y


## Deja al jugador en el suelo, quieto y mirando río abajo.
func _drop(at: Vector2) -> void:
	var ground: float = _world.get_region().height_at(_origin.x + at.x, _origin.z + at.y)
	var along: Vector2 = CuscoRiver.heading(at.x)
	_player.global_position = Vector3(_origin.x + at.x, ground + 0.6, _origin.z + at.y)
	_player.velocity = Vector3.ZERO
	_player.rotation.y = atan2(-along.x, -along.y)
	for _i: int in 45:
		await physics_frame


## La altura calculada es la del agua que se ve, y fuera del río no hay.
func _check_water_line() -> void:
	var region: CampaignRegion = _world.get_region()
	var arrays: Array = region.get_water_mesh().mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var worst: float = 0.0
	for index: int in range(2, vertices.size() - 2, 2):
		for share: float in [0.1, 0.5, 0.9]:
			var point: Vector3 = vertices[index].lerp(vertices[index + 1], share)
			worst = maxf(worst, absf(region.water_level_at(point.x, point.z) - point.y))
	print("WADING diferencia con el agua dibujada: %.3f" % worst)
	_steps.check("el agua está donde se ve", worst < 0.06)
	var axis: float = region.get_river_z(1000.0)
	_steps.check("fuera del río no hay agua", region.water_level_at(1000.0, axis + 7.0) == -INF)
	await physics_frame


func _check_splash(middle: Vector2, bank: Vector2) -> void:
	var splash: WaterSplash = (_world.get_node("RiverWading") as RiverWading).get_splash()
	await _gait(bank, false)
	await create_timer(WaterSplash.LIFE + 0.2).timeout
	_steps.check("en tierra no salpica", not splash.emitting)
	_steps.check("en tierra no suena a agua", not _player.wading.is_wet())
	await _gait(middle, false)
	var away: float = splash.global_position.distance_to(_player.global_position)
	_steps.check("en el agua salpica a los pies", away < 1.5)
	var stream: AudioStream = _player.next_footstep_stream(_player.wading.surface_over(&""))
	_steps.check("suena a agua", stream in RiverWading.SOUNDS)


## Por las piedras se cruza a paso normal, de orilla a orilla.
func _check_fords() -> void:
	for ford: Vector3 in CuscoRiver.fords():
		var across: Vector2 = CuscoRiver.heading(ford.x).orthogonal()
		await _drop(Vector2(ford.x, ford.y) - across * 8.0)
		_player.rotation.y = atan2(-across.x, -across.y)
		Input.action_press("move_forward")
		var wet: int = 0
		for _i: int in 270:
			await physics_frame
			wet += 1 if _player.wading.is_wet() else 0
		Input.action_release("move_forward")
		_steps.check("vado de x=%.0f en seco (%d)" % [ford.x, wet], wet == 0)


## Con el salto corto se sale del agua por la orilla y se sube a las piedras.
func _check_way_out() -> void:
	for side: float in [-1.0, 1.0]:
		var out: Vector2 = CuscoRiver.heading(FREE_X).orthogonal() * side
		await _drop(CuscoRiver.axis_at(FREE_X))
		_player.rotation.y = atan2(-out.x, -out.y)
		Input.action_press("move_forward")
		for _i: int in 300:
			await physics_frame
		Input.action_release("move_forward")
		_steps.check("se sale por la orilla %.0f" % side, not _player.wading.is_wet())
	for ford: Vector3 in CuscoRiver.fords().slice(1):
		await _drop(CuscoRiver.axis_at(ford.x - ford.z - 1.5))
		Input.action_press("move_forward")
		for _i: int in 60:
			await physics_frame
		Input.action_press("jump")
		for _i: int in 40:
			await physics_frame
		Input.action_release("jump")
		Input.action_release("move_forward")
		_steps.check("se sube al vado de x=%.0f" % ford.x, not _player.wading.is_wet())


## Una sala bajo tierra, aunque caiga debajo del río, está seca.
func _check_room() -> void:
	await _drop(CuscoRiver.axis_at(FREE_X))
	_player.wading.set_depth(0.0)
	var slab: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(6.0, 1.0, 6.0)
	shape.shape = box
	slab.add_child(shape)
	root.add_child(slab)
	slab.global_position = _player.global_position + Vector3.DOWN * 60.0
	_player.global_position = slab.global_position + Vector3.UP * 0.7
	for _i: int in 30:
		await physics_frame
	_steps.check("bajo tierra no hay río", _player.is_on_floor() and not _player.wading.is_wet())
	slab.queue_free()
