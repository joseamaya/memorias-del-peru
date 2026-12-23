extends Node
## Fotografía los barrios desde la altura de los ojos, siempre desde los mismos
## sitios y a las mismas horas, para comparar el aspecto antes y después.
##
##   godot --path . --resolution 1280x720 \
##       res://tests/scenes/capture_ayllu.tscn -- --out=/carpeta --solo=so_,ne_ --hora=mediodia
##
## `--solo` y `--hora` son opcionales: sin ellos salen todas las vistas y horas.

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const DEFAULT_OUTPUT: String = "res://build/evidencia/ayllu"
const OUT_ARG: String = "--out="
const ONLY_ARG: String = "--solo="
const HOUR_ARG: String = "--hora="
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
	&"so_calle": [Vector2(-91.0, 38.0), Vector2(-91.5, 66.0), 1.2],
	&"so_patio": [Vector2(-128.0, 56.0), Vector2(-136.0, 72.0), 1.0],
	&"so_plazuela": [Vector2(-60.0, 90.0), Vector2(-60.0, 108.0), 1.2],
	&"so_desde_plaza": [Vector2(-20.0, 12.0), Vector2(-80.0, 75.0), 2.0],
	&"so_desde_arriba": [Vector2(-154.0, 124.0), Vector2(-100.0, 75.0), 1.0],
	&"ne_patio": [Vector2(60.0, -72.0), Vector2(58.0, -100.0), 1.2],
	&"ne_huerto": [Vector2(68.0, -92.0), Vector2(79.0, -82.0), 0.5],
	&"ne_fuera": [Vector2(98.0, -62.0), Vector2(70.0, -88.0), 1.4],
	&"ne_desde_plaza": [Vector2(20.0, -16.0), Vector2(60.0, -85.0), 2.0],
	&"este_calle": [Vector2(119.5, 36.0), Vector2(122.5, 70.0), 1.2],
	&"este_patio": [Vector2(127.5, 80.0), Vector2(140.0, 78.0), 1.0],
	&"este_huerto": [Vector2(132.5, 72.0), Vector2(131.0, 64.0), 0.4],
	&"ladera_fuera": [Vector2(108.0, -22.0), Vector2(112.0, -46.0), 1.2],
	&"ladera_desde_plaza": [Vector2(40.0, -18.0), Vector2(115.0, -44.0), 2.0],
	&"trueque_llegada": [Vector2(-50.0, 56.0), Vector2(-72.0, 61.0), 1.0],
	&"trueque_puesto": [Vector2(-66.0, 57.0), Vector2(-60.0, 60.5), 1.0],
	&"trueque_arriba": [Vector2(-90.0, 58.0), Vector2(-70.0, 60.0), 0.8],
	&"trueque_plaza": [Vector2(-24.0, 16.0), Vector2(-70.0, 60.0), 2.0],
	&"trueque_genero": [Vector2(-62.3, 60.6), Vector2(-59.3, 59.9), 0.6],
	&"almacen_costales": [Vector2(104.6, -96.0), Vector2(108.0, -97.4), 0.5],
	&"taller_patio": [Vector2(56.0, -34.0), Vector2(66.0, -50.0), 1.0],
	&"taller_telar": [Vector2(63.0, -44.0), Vector2(65.0, -40.0), 0.7],
	&"taller_casas": [Vector2(68.0, -44.0), Vector2(62.0, -55.0), 1.4],
	&"almacen_frente": [Vector2(102.0, -90.0), Vector2(113.0, -91.0), 1.0],
	&"almacen_calle": [Vector2(106.0, -112.0), Vector2(111.0, -92.0), 1.0],
	&"almacen_fuera": [Vector2(96.0, -66.0), Vector2(114.0, -90.0), 1.2],
	&"plaza_norte": [Vector2(-6.0, -32.0), Vector2(0.0, 40.0), 3.0],
	&"plaza_centro": [Vector2(4.0, 14.0), Vector2(0.0, 80.0), 4.0],
	&"plaza_borde": [Vector2(-31.0, 4.0), Vector2(10.0, 4.0), 0.5],
	&"acequia_largo": [Vector2(-16.0, 32.5), Vector2(20.0, 36.0), 0.0],
	&"acequia_paso": [Vector2(-4.0, 28.0), Vector2(0.0, 38.0), 0.3],
	&"santuario_escalera": [Vector2(5.0, 58.0), Vector2(0.0, 82.0), 5.0],
	&"santuario_lado": [Vector2(-34.0, 70.0), Vector2(-4.0, 84.0), 4.0],
	&"santuario_pie": [Vector2(1.5, 65.0), Vector2(0.0, 74.0), 1.6],
	&"santuario_arriba": [Vector2(9.0, 82.3), Vector2(0.0, 86.0), 6.2, 6.0],
	&"santuario_vista": [Vector2(1.0, 83.0), Vector2(0.0, 0.0), 2.0, 6.4],
	&"santuario_atras": [Vector2(26.0, 104.0), Vector2(0.0, 84.0), 2.0],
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
	for hour: StringName in _wanted(HOURS.keys(), HOUR_ARG):
		cycle.apply_minute(HOURS[hour] * 60.0)
		for view: StringName in _wanted(VIEWS.keys(), ONLY_ARG):
			var from: Vector2 = VIEWS[view][0]
			var to: Vector2 = VIEWS[view][1]
			var aim: float = VIEWS[view][2]
			# Sobre la terraza, la altura del ojo va dada desde el terreno.
			var lift: float = VIEWS[view][3] if VIEWS[view].size() > 3 else EYE
			var eye: Vector3 = _at(world, from, lift)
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


## Los nombres que empiezan por alguno de los pedidos en [param key].
func _wanted(names: Array, key: String) -> Array[StringName]:
	var result: Array[StringName] = []
	var starts: PackedStringArray = PackedStringArray([""])
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(key):
			starts = argument.substr(key.length()).split(",")
	for item: StringName in names:
		for start: String in starts:
			if String(item).begins_with(start):
				result.append(item)
				break
	return result
