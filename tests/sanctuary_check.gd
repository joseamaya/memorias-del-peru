extends SceneTree
## Santuario, plaza y acequia del Cusco (F4 4.7, Z3): la escalinata nace en el
## suelo y se sube andando hasta la puerta, la acequia lleva agua y cada camino
## que la cruza tiene su paso.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 90
const WAIT_FRAMES: int = 900
const CLIMB_FRAMES: int = 900
const START: Vector2 = Vector2(0.6, 64.0)
## Dentro de la terraza, pasada la entrada de la pirca.
const ARRIVAL_Z: float = 82.2
## Lo más que el agua puede quedar sobre el terreno.
const MAX_WATER: float = 0.5

var _ok: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("sanctuary_check")
	WorldStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await physics_frame
	var player: PlayerFPS = world.get_player()
	var region: CampaignRegion = world.get_region()
	var origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var city: CuscoBlockout = await _wait_city(world)
	_check("la ciudad se carga", city != null)
	if city == null:
		quit(1)
		return
	var ground: Callable = func(x: float, z: float) -> float:
		return region.height_at(origin.x + x, origin.z + z)
	_check_water(city, ground)
	_check_stair(ground)
	var from: Vector3 = Vector3(origin.x + START.x, 0.0, origin.z + START.y)
	from.y = region.height_at(from.x, from.z) + 0.3
	player.global_position = from
	player.velocity = Vector3.ZERO
	# Hacia el sur: el jugador mira a −Z.
	player.global_rotation.y = PI
	for _i: int in 30:
		await physics_frame
	var frames: int = 0
	Input.action_press("move_forward")
	while frames < CLIMB_FRAMES and player.global_position.z - origin.z < ARRIVAL_Z:
		await physics_frame
		frames += 1
	Input.action_release("move_forward")
	for _i: int in 20:
		await physics_frame
	var top: float = CuscoSanctuary.floor_height(ground)
	var end: Vector3 = player.global_position
	_check("sube andando y cruza la entrada", end.z - origin.z >= ARRIVAL_Z)
	_check("acaba de pie en la terraza", player.is_on_floor() and absf(end.y - top) < 0.3)
	print(
		"SANCTUARY frames=",
		frames,
		" subida_m=",
		snappedf(end.y - from.y, 0.1),
		" z=",
		snappedf(end.z - origin.z, 0.1)
	)
	world.queue_free()
	await process_frame
	if _ok:
		print("SANCTUARY_OK")
	quit(0 if _ok else 1)


func _wait_city(world: RegionWorld) -> CuscoBlockout:
	for _i: int in WAIT_FRAMES:
		await process_frame
		var city: CuscoBlockout = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
		if city != null and (city.get_node("Dressing") as DressingQueue).is_finished():
			return city
	return null


func _check_stair(ground: Callable) -> void:
	var foot: float = CuscoSanctuary.stair_foot(ground)
	for side: float in [-0.5, 0.0, 0.5]:
		var soil: float = ground.call(
			CuscoSanctuary.STAIR_WIDTH * side, CuscoSanctuary.STAIR_FOOT_Z
		)
		_check("el pie no cuelga (%.1f)" % side, foot <= soil + 0.02 and soil - foot < 0.8)
	var rise: float = CuscoSanctuary.floor_height(ground) - foot
	var run: float = CuscoSanctuary.stair_top_z() - CuscoSanctuary.STAIR_FOOT_Z
	_check("pendiente andable", rad_to_deg(atan2(rise, run)) < 40.0)


func _check_water(city: CuscoBlockout, ground: Callable) -> void:
	var plaza: PlazaArt = city.get_node("PlazaArt") as PlazaArt
	var water: MeshInstance3D = plaza.get_node("Water") as MeshInstance3D
	var shader: ShaderMaterial = water.material_override as ShaderMaterial
	_check(
		"la acequia lleva agua",
		shader != null and shader.shader.resource_path == SurfaceMaterials.WATER_SHADER_PATH
	)
	# A nivel, el lado de ladera abajo queda sobre el suelo: lo tapa el borde.
	var highest: float = -INF
	for vertex: Vector3 in water.mesh.get_faces():
		var soil: float = ground.call(vertex.x, vertex.z)
		highest = maxf(highest, vertex.y - soil)
	_check(
		"el agua no se separa del suelo (%.2f m)" % highest, highest > 0.0 and highest < MAX_WATER
	)
	var on_axis: bool = false
	for crossing: Vector2 in plaza.get_crossings():
		on_axis = on_axis or absf(crossing.x) < 0.5
	_check("hay paso frente al santuario", on_axis)
	print("SANCTUARY pasos=", plaza.get_crossings().size())


func _check(what: String, passed: bool) -> void:
	if not passed:
		printerr("SANCTUARY_FAIL ", what)
		_ok = false
