extends Node
## Fotografía el barrio del sudeste desde la altura de los ojos, siempre desde los mismos
## sitios y a las mismas horas, para comparar el aspecto antes y después.
##
##   godot --path . --resolution 1280x720 \
##       res://tests/scenes/capture_ayllu.tscn -- --out=/carpeta

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const DEFAULT_OUTPUT: String = "res://build/evidencia/ayllu"
const OUT_ARG: String = "--out="
const CENTER: Vector2 = Vector2(1200.0, 400.0)
const EYE: float = 1.65
const SETTLE_FRAMES: int = 600
## Desde dónde y hacia dónde, en coordenadas locales de S1.
const VIEWS: Dictionary[StringName, Array] = {
	&"calle": [Vector2(90.0, 42.0), Vector2(90.0, 70.0), 1.2],
	&"plazuela": [Vector2(92.0, 98.0), Vector2(76.0, 74.0), 1.4],
	&"patio": [Vector2(80.5, 81.5), Vector2(69.0, 73.0), 0.8],
	&"huerto": [Vector2(88.0, 108.0), Vector2(80.0, 112.6), 0.5],
	&"cuesta": [Vector2(60.0, 44.0), Vector2(60.0, 80.0), 1.4],
	&"desde_plaza": [Vector2(20.0, 14.0), Vector2(75.0, 75.0), 2.0],
	&"desde_arriba": [Vector2(118.0, 122.0), Vector2(80.0, 80.0), 1.0],
}
const HOURS: Dictionary[StringName, float] = {&"manana": 7.5, &"mediodia": 12.0, &"tarde": 17.0}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("capture_ayllu")
	WorldStateService.instance().clear()
	var world: RegionWorld = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if world.get_population() != null and world.get_population().is_built():
			break
	world.get_player().process_mode = Node.PROCESS_MODE_DISABLED
	for layer: Node in world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for label: Node in world.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	var camera: Camera3D = Camera3D.new()
	camera.fov = 70.0
	camera.far = 6000.0
	add_child(camera)
	var folder: String = ProjectSettings.globalize_path(_output())
	DirAccess.make_dir_recursive_absolute(folder)
	var failed: bool = false
	var cycle: DayNightCycle = get_tree().get_first_node_in_group(&"day_night_cycle")
	cycle.set_process(false)
	# El mundo devuelve la cámara al jugador en cada fotograma.
	world.set_process(false)
	for hour: StringName in HOURS:
		cycle.apply_minute(HOURS[hour] * 60.0)
		for view: StringName in VIEWS:
			var from: Vector2 = VIEWS[view][0]
			var to: Vector2 = VIEWS[view][1]
			var aim: float = VIEWS[view][2]
			var eye: Vector3 = _at(world, from, EYE)
			world.get_player().global_position = _at(world, from, 0.2)
			camera.global_position = eye
			camera.look_at(_at(world, to, aim))
			camera.make_current()
			for _i: int in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var image: Image = get_viewport().get_texture().get_image()
			failed = image.save_png("%s/%s_%s.png" % [folder, view, hour]) != OK or failed
	print("AYLLU_CAPTURE_FAIL" if failed else "AYLLU_CAPTURE_OK %s" % folder)
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)


func _at(world: RegionWorld, spot: Vector2, lift: float) -> Vector3:
	var x: float = CENTER.x + spot.x
	var z: float = CENTER.y + spot.y
	return Vector3(x, world.get_region().height_at(x, z) + lift, z)


func _output() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			return argument.substr(OUT_ARG.length())
	return DEFAULT_OUTPUT
