extends Node
## Mide una batalla en el arrabal con modelos (F4, 4.3.1): 8 chancas y 6 vecinos.
##
##   godot --path . --disable-vsync --resolution 1920x1080 \
##       res://tests/scenes/measure_arrabal_battle.tscn -- --profile=1
##
## La batalla de verdad aún usa cápsulas y está en el campamento. Aquí los mismos
## combatientes (física, persecución y golpes) pelean en el arrabal con modelo,
## animación, sombra y porra. Nadie cae: así la carga es la del peor momento.
## Compara cuatro casos: sin batalla, con ella, con los demás vecinos a cubierto y
## con las mallas de los combatientes simplificadas antes.

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const LOOKS: String = "res://campaigns/01_pachacutec/data/looks/look_%s.tres"
const CENTER: Vector2 = Vector2(1200.0, 400.0)
## Por dentro de la abertura del oeste, y la plaza entre las casas.
const SPOTS: Dictionary[StringName, Vector2] = {
	&"entrada": Vector2(-158.0, -88.4),
	&"casas": Vector2(-112.0, -106.0),
}
const CASES: Array[StringName] = [&"sin_batalla", &"batalla", &"a_cubierto", &"mallas_ligeras"]
const CHANCA_LOOKS: Array[String] = ["calle_a", "calle_c", "calle_e"]
const ALLY_LOOKS: Array[String] = [
	"vecino", "agricultor", "chanan", "calle_b", "calle_d", "muchacho"
]
const LIGHT_BIAS: float = 0.2
const CHANCAS: int = 8
const RING: float = 9.0
const TURNS: int = 8
const BUDGET: int = 350
## Solo durante la batalla; el límite general por sector sigue en 1,2 M.
const TRIANGLE_BUDGET: int = 1800000
const TARGETS: Dictionary[int, float] = {0: 30.0, 1: 60.0}
const SETTLE_FRAMES: int = 600
const WARMUP_FRAMES: int = 120
const SKIP_FRAMES: int = 6
const SAMPLE_FRAMES: int = 40

var _world: RegionWorld = null
var _figures: Dictionary[CharacterBody3D, NpcFigure] = {}
var _fighters: Array[CharacterBody3D] = []
var _encounter: EncounterDirector = null
var _missed: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("measure_arrabal_battle")
	Engine.max_fps = 0
	MeasureWindow.use_1080p(get_window())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	state.set_flag(&"m01_fin", 1)
	state.set_phase(WorldPhases.GUERRA)
	_world = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			break
	var player: PlayerFPS = _world.get_player()
	for child: Node in player.find_children("*", "", true, false) + [player]:
		child.set_process_input(false)
		child.set_process_unhandled_input(false)
	for spot: StringName in SPOTS:
		for case: StringName in CASES:
			await _measure(spot, case)
	print("ARRABAL_BATTLE_%s" % ("OVER" if _missed else "OK"))
	_clear()
	_world.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if _missed else 0)


func _measure(spot: StringName, case: StringName) -> void:
	_clear()
	var neighbours: NpcDirector = _world.get_population().get_director()
	var hidden: Array[StringName] = []
	if case == &"a_cubierto":
		for definition: NpcDefinition in neighbours.get_definitions():
			hidden.append(definition.id)
	neighbours.set_absent(hidden)
	var player: PlayerFPS = _world.get_player()
	player.global_position = _ground(CENTER + SPOTS[spot], 0.3)
	neighbours.teleport_to_goal()
	if case != &"sin_batalla":
		_spawn(CENTER + SPOTS[spot])
	if case == &"mallas_ligeras":
		for figure: NpcFigure in _figures.values():
			for mesh: Node in figure.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).lod_bias = LIGHT_BIAS
	for _i: int in WARMUP_FRAMES:
		await _step()
	if OS.get_cmdline_user_args().has("--capture"):
		get_viewport().get_texture().get_image().save_jpg("user://arrabal_%s_%s.jpg" % [spot, case])
	var frames: Array[float] = []
	var gpu: float = 0.0
	var draws: int = 0
	var triangles: int = 0
	var slowest: float = 0.0
	for turn: int in TURNS:
		player.rotation.y = TAU * float(turn) / float(TURNS)
		for _i: int in SKIP_FRAMES:
			await _step()
		var spent: float = 0.0
		for _i: int in SAMPLE_FRAMES:
			await _step()
			var ms: float = get_process_delta_time() * 1000.0
			frames.append(ms)
			spent += ms
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(
				get_viewport().get_viewport_rid()
			)
		slowest = maxf(slowest, spent / float(SAMPLE_FRAMES))
		draws = maxi(draws, _monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		triangles = maxi(triangles, _monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_report(spot, case, frames, [gpu / float(frames.size()), slowest], draws, triangles)


## Un fotograma con todos en pie: se curan para que la carga no baje.
func _step() -> void:
	_world.get_player_combat().revive()
	for body: CharacterBody3D in _fighters:
		var chanca: ChancaWarrior = body as ChancaWarrior
		if chanca != null:
			chanca.character.health = chanca.character.max_health
		var speed: float = Vector2(body.velocity.x, body.velocity.z).length()
		var gesture: StringName = NpcGestures.WALK if speed > 0.2 else &"work"
		_figures[body].play(gesture, 0.0, true, maxf(speed, 0.5))
	await get_tree().process_frame


func _spawn(center: Vector2) -> void:
	var player: PlayerFPS = _world.get_player()
	_encounter = EncounterDirector.new()
	_encounter.max_attackers = 2
	add_child(_encounter)
	for slot: int in CHANCAS:
		var chanca: ChancaWarrior = ChancaWarrior.new()
		_world.add_child(chanca)
		var at: Vector2 = center + Vector2.from_angle(TAU * float(slot) / CHANCAS) * RING
		chanca.setup(player, _world.get_player_combat(), _ground(at, 0.05))
		chanca.set_director(_encounter)
		_dress(chanca, CHANCA_LOOKS[slot % CHANCA_LOOKS.size()])
	for slot: int in ALLY_LOOKS.size():
		var ally: AlliedWarrior = AlliedWarrior.new()
		_world.add_child(ally)
		var at: Vector2 = center + Vector2.from_angle(TAU * float(slot) / 6.0) * 3.0
		ally.setup(player, _ground(at, 0.05), slot)
		_dress(ally, ALLY_LOOKS[slot])


## Cambia la cápsula por el modelo de un vecino con una porra en la mano.
func _dress(body: CharacterBody3D, look: String) -> void:
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
	var figure: NpcFigure = NpcFigure.new()
	body.add_child(figure)
	figure.setup(load(LOOKS % look) as NpcLook, 0.0)
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	(figure.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(hand)
	hand.bone_name = "hand_r"
	var club: MeshInstance3D = MeshInstance3D.new()
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = 0.05
	shape.bottom_radius = 0.02
	shape.height = 0.6
	club.mesh = shape
	club.material_override = BlockoutKit.material(Color(0.32, 0.22, 0.13))
	hand.add_child(club)
	_fighters.append(body)
	_figures[body] = figure


func _clear() -> void:
	for body: CharacterBody3D in _fighters:
		body.queue_free()
	_fighters.clear()
	_figures.clear()
	if _encounter != null:
		_encounter.queue_free()
		_encounter = null


func _ground(at: Vector2, lift: float) -> Vector3:
	return Vector3(at.x, _world.get_region().height_at(at.x, at.y) + lift, at.y)


## [param extra]: media de GPU y media de la dirección más lenta, en milisegundos.
func _report(
	spot: StringName,
	case: StringName,
	frames: Array[float],
	extra: Array[float],
	draws: int,
	triangles: int
) -> void:
	frames.sort()
	var total: float = 0.0
	for value: float in frames:
		total += value
	var p1: float = frames[mini(int(float(frames.size()) * 0.99), frames.size() - 1)]
	var fps: float = 1000.0 * float(frames.size()) / maxf(total, 0.001)
	var profile: int = 1
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--profile="):
			profile = argument.trim_prefix("--profile=").to_int()
	if case != &"sin_batalla":
		_missed = _missed or fps < TARGETS.get(profile, 60.0) or draws > BUDGET
		_missed = _missed or triangles > TRIANGLE_BUDGET
	var parts: Array = [spot, case, fps, 1000.0 / p1, 1000.0 / extra[1], extra[0], frames[-1]]
	print("ARRABAL_BATTLE %s %s avg=%.1f p1=%.1f peor_vista=%.1f gpu_ms=%.1f peor_ms=%.1f" % parts)
	var physics: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var npcs: int = _world.get_population().get_director().get_active_count()
	var video: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	print(
		(
			"  drawcalls=%d prim=%d video_mb=%.1f fisica_ms=%.1f combatientes=%d vecinos=%d"
			% [draws, triangles, video, physics, _fighters.size(), npcs]
		)
	)


func _monitor(id: Performance.Monitor) -> int:
	return int(Performance.get_monitor(id))
