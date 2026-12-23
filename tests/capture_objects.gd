extends Node
## Fotografía las cuatro salas y los objetos sueltos del Cusco, siempre desde los
## mismos sitios, para comparar el aspecto antes y después.
##
##   godot --path . --disable-vsync --resolution 1280x720 \
##       res://tests/scenes/capture_objects.tscn -- --out=/carpeta

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const OUT_ARG: String = "--out="
const CENTER: Vector2 = Vector2(1200.0, 400.0)
const SETTLE_FRAMES: int = 900
## De noche están en casa los que viven en ella.
const NIGHT: int = 1300
const NOON: int = 720
## De mañana, en casa se trabaja.
const MORNING: int = 540
## Sala (número de puerta), ojo y punto al que mira, en coordenadas de la sala.
const ROOMS: Dictionary[StringName, Array] = {
	&"sala_yauri_entrada": [0, Vector3(0.3, 1.6, 2.4), Vector3(-0.6, 0.8, -1.5)],
	&"sala_yauri_fogon": [0, Vector3(-1.6, 1.6, -2.0), Vector3(2.0, 0.4, 1.6)],
	&"sala_yauri_lecho": [0, Vector3(1.4, 1.6, -1.6), Vector3(-2.6, 0.4, 1.4)],
	&"sala_chanan": [1, Vector3(0.3, 1.6, 2.4), Vector3(0.2, 0.8, -1.5)],
	&"sala_taller": [2, Vector3(0.3, 1.6, 2.4), Vector3(-0.2, 0.8, -1.5)],
	&"sala_ayllu": [3, Vector3(0.3, 1.6, 2.4), Vector3(-0.6, 0.8, -1.5)],
}
const WORK_ROOMS: Dictionary[StringName, Array] = {
	&"labor_yauri": [0, Vector3(-2.6, 1.5, 1.6), Vector3(0.9, 0.4, -0.8)],
	&"labor_yauri_puerta": [0, Vector3(0.3, 1.6, 2.4), Vector3(0.6, 0.5, -1.2)],
}
## Ojo y punto al que mira, en coordenadas del sector, y altura de ese punto.
const OBJECTS: Dictionary[StringName, Array] = {
	&"foso_abierto": [Vector2(-125.6, -92.4), Vector2(-128.0, -96.0), 0.2],
	&"foso_cubierto": [Vector2(-127.0, -109.8), Vector2(-130.0, -106.0), 0.2],
	&"pila": [Vector2(-115.4, -100.0), Vector2(-118.0, -102.0), 0.3],
	&"carga_lana": [Vector2(61.6, -47.8), Vector2(60.0, -50.6), 0.4],
	&"carga_maiz": [Vector2(105.0, -91.4), Vector2(107.6, -89.4), 0.4],
	&"carga_lena": [Vector2(-52.4, -77.6), Vector2(-50.0, -80.0), 0.2],
	&"carga_piedra": [Vector2(-50.4, -89.8), Vector2(-48.0, -92.0), 0.2],
	&"carga_grano": [Vector2(-81.0, 53.4), Vector2(-79.0, 51.5), 0.2],
	&"manta": [Vector2(64.0, -37.4), Vector2(65.0, -40.0), 1.0],
	&"atado": [Vector2(-106.6, -122.6), Vector2(-109.0, -124.8), 0.2],
}
## Casa que se cierra: solo se ve si la hermana se marchó.
const CLOSED: Dictionary[StringName, Array] = {
	&"casa_cerrada": [Vector2(-109.6, -121.6), Vector2(-112.0, -125.4), 0.8],
	&"casa_cerrada_lado": [Vector2(-116.0, -122.8), Vector2(-112.0, -125.4), 0.7],
}
const COVERED: StringName = &"defensa_1"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("capture_objects")
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	var world: RegionWorld = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if world.get_population() != null and world.get_population().is_built():
			break
	for flag: StringName in [&"m01_queda", &"m01_fin", &"s01_manta_pedido", &"s01_manta"]:
		state.set_flag(flag, 1)
	WorldPhases.advance_to(WorldPhases.NOTICIA)
	state.set_change(COVERED, 1)
	for _i: int in 30:
		await get_tree().process_frame
	world.get_player().process_mode = Node.PROCESS_MODE_DISABLED
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	camera.far = 6000.0
	add_child(camera)
	# El mundo devuelve la cámara al jugador en cada fotograma.
	world.set_process(false)
	var folder: String = _output()
	DirAccess.make_dir_recursive_absolute(folder)
	await _shoot_rooms(world, camera, ROOMS, folder, NIGHT)
	await _shoot_rooms(world, camera, WORK_ROOMS, folder, MORNING)
	WorldClockService.instance().set_time(1, NOON)
	await _shoot_all(world, camera, OBJECTS, folder)
	state.set_flag(&"partida", 1)
	state.set_change(&"partida", 1)
	WorldPhases.advance_to(WorldPhases.GUERRA)
	await _shoot_all(world, camera, CLOSED, folder)
	print("OBJECTS_CAPTURE_OK ", folder)
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)


func _shoot_rooms(
	world: RegionWorld,
	camera: Camera3D,
	views: Dictionary[StringName, Array],
	folder: String,
	minute: int
) -> void:
	WorldClockService.instance().set_time(1, minute)
	for _i: int in 5:
		await get_tree().process_frame
	world.get_population().get_director().teleport_to_goal()
	var doors: Array[InteriorDoor] = _city(world).get_interior_doors()
	for view: StringName in views:
		var door: InteriorDoor = doors[views[view][0]]
		world.get_player().global_position = door.global_position + Vector3(0.0, 1.0, 2.4)
		var start: int = Time.get_ticks_usec()
		world.get_interiors().enter(door)
		var built: int = Time.get_ticks_usec()
		await get_tree().process_frame
		await get_tree().process_frame
		var shown: int = Time.get_ticks_usec()
		print(
			(
				"ROOM %s montar=%.1f ms ver=%.1f ms"
				% [view, (built - start) / 1e3, (shown - built) / 1e3]
			)
		)
		var room: Vector3 = world.get_interiors().get_room().global_position
		var eye: Vector3 = views[view][1]
		var to: Vector3 = views[view][2]
		await _shoot(world, camera, room + eye, room + to, "%s/%s.png" % [folder, view])
		var calls: int = _draw_calls()
		world.get_interiors().get_room().visible = false
		for _i: int in 4:
			await get_tree().process_frame
		print("ROOM %s draw_calls=%d sin_sala=%d" % [view, calls, _draw_calls()])
		world.get_interiors().exit()


func _shoot_all(
	world: RegionWorld, camera: Camera3D, views: Dictionary[StringName, Array], folder: String
) -> void:
	for view: StringName in views:
		var from: Vector2 = views[view][0]
		var to: Vector2 = views[view][1]
		var aim: float = views[view][2]
		world.get_player().global_position = _at(world, from, 0.2)
		await _shoot(
			world, camera, _at(world, from, 1.62), _at(world, to, aim), "%s/%s.png" % [folder, view]
		)


func _shoot(world: RegionWorld, camera: Camera3D, eye: Vector3, to: Vector3, path: String) -> void:
	for layer: Node in world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for label: Node in world.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	camera.global_position = eye
	camera.look_at(to)
	camera.make_current()
	for _i: int in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _city(world: RegionWorld) -> CuscoBlockout:
	return world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout


func _at(world: RegionWorld, spot: Vector2, lift: float) -> Vector3:
	var x: float = CENTER.x + spot.x
	var z: float = CENTER.y + spot.y
	return Vector3(x, world.get_region().height_at(x, z) + lift, z)


func _output() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			return argument.substr(OUT_ARG.length())
	return ProjectSettings.globalize_path("res://build/evidencia/objetos")


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
