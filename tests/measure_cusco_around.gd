extends Node
## Mide S1 como lo ve el jugador: en seis puntos, mirando en ocho direcciones.
##
##   godot --path . --disable-vsync --resolution 1920x1080 \
##       res://tests/scenes/measure_cusco_around.tscn -- --profile=1 --phase=noticia
##
## `measure_cusco` usa una sola cámara fija y no vio que el mercado y el almacén
## pasaban de 350 draw calls. Aquí manda el peor punto y la peor dirección.

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CENTER: Vector2 = Vector2(1200.0, 400.0)
const SPOTS: Dictionary[StringName, Vector2] = {
	&"plaza": Vector2(6.0, 6.0),
	&"santuario": Vector2(4.0, 60.0),
	&"mercado": Vector2(-64.0, 66.0),
	&"arrabal": Vector2(-106.0, -100.0),
	&"ayllus": Vector2(81.0, 81.0),
	&"plazuela": Vector2(90.0, 98.0),
	&"sudoeste": Vector2(-91.5, 60.0),
	&"nordeste": Vector2(60.0, -91.0),
	&"este": Vector2(120.6, 60.0),
	&"almacen": Vector2(121.0, -74.0),
	&"taller": Vector2(73.0, -49.0),
}
const TURNS: int = 8
const BUDGET: int = 350
const SETTLE_FRAMES: int = 600
const WARMUP_FRAMES: int = 60
## Fotogramas para que la vista nueva termine de cargar y después se midan.
const SKIP_FRAMES: int = 6
const SAMPLE_FRAMES: int = 30
const PHASE_ARG: String = "--phase="


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("measure_cusco_around")
	Engine.max_fps = 0
	MeasureWindow.use_1080p(get_window())
	var phase: StringName = _phase_from_args()
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	if phase != WorldPhases.PAZ:
		# Con M01 hecha también están los encargos del barrio a la vista.
		state.set_flag(&"m01_fin", 1)
		state.set_flag(&"m02_etapa", 1)
		state.set_phase(phase)
	var world: RegionWorld = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if world.get_population() != null and world.get_population().is_built():
			break
	var player: PlayerFPS = world.get_player()
	for child: Node in player.find_children("*", "", true, false) + [player]:
		child.set_process_input(false)
		child.set_process_unhandled_input(false)
	for _i: int in WARMUP_FRAMES:
		await get_tree().process_frame
	var frames: Array[float] = []
	var worst: int = 0
	var triangles: int = 0
	var line: String = ""
	for spot: StringName in SPOTS:
		_stand(world, player, SPOTS[spot])
		var top: int = 0
		var first: int = frames.size()
		for turn: int in TURNS:
			player.rotation.y = TAU * float(turn) / float(TURNS)
			for _i: int in SKIP_FRAMES:
				await get_tree().process_frame
			for _i: int in SAMPLE_FRAMES:
				await get_tree().process_frame
				frames.append(get_process_delta_time() * 1000.0)
			top = maxi(top, _monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			triangles = maxi(triangles, _monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var spent: float = 0.0
		for value: float in frames.slice(first):
			spent += value
		line += " %s=%d (%.1f ms)" % [spot, top, spent / float(frames.size() - first)]
		worst = maxi(worst, top)
	_report(phase, frames, worst, triangles, line)
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if worst <= BUDGET else 1)


func _stand(world: RegionWorld, player: PlayerFPS, spot: Vector2) -> void:
	var at: Vector3 = Vector3(CENTER.x + spot.x, 0.0, CENTER.y + spot.y)
	at.y = world.get_region().height_at(at.x, at.z) + 0.3
	player.global_position = at
	world.get_population().get_director().teleport_to_goal()


func _report(
	phase: StringName, frames: Array[float], worst: int, triangles: int, line: String
) -> void:
	frames.sort()
	var total: float = 0.0
	for value: float in frames:
		total += value
	var p1: float = frames[mini(int(float(frames.size()) * 0.99), frames.size() - 1)]
	var video: float = float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0
	var average: float = 1000.0 * float(frames.size()) / maxf(total, 0.001)
	print(
		(
			"CUSCO_AROUND fase=%s avg=%.1f p1=%.1f peor_ms=%.1f drawcalls=%d prim=%d video_mb=%.1f"
			% [phase, average, 1000.0 / p1, frames[-1], worst, triangles, video]
		)
	)
	print("  por punto:", line)
	print("CUSCO_AROUND_OK" if worst <= BUDGET else "CUSCO_AROUND_OVER presupuesto=%d" % BUDGET)


func _monitor(id: Performance.Monitor) -> int:
	return int(Performance.get_monitor(id))


func _phase_from_args() -> StringName:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(PHASE_ARG):
			return StringName(argument.substr(PHASE_ARG.length()))
	return WorldPhases.PAZ
