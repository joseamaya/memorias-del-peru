extends Node
## Captura la vista del jugador en el mundo regional.
##
##   godot --path . --resolution 1280x720 res://tests/scenes/capture_player.tscn

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const WARMUP_FRAMES: int = 90
## La segunda toma se hace desde un punto fijo junto a la plaza del Cusco. Antes
## caminaba quince segundos desde la aparición; al mover la aparición al
## arrabal, esa caminata terminaba contra la pared de una casa.
const PLAZA_OFFSET: Vector3 = Vector3(-22.0, 0.0, 0.0)
## Mirando a +X, hacia el centro de la plaza.
const PLAZA_YAW: float = -PI / 2.0
const SETTLE_FRAMES: int = 60


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load(WORLD_SCENE) as PackedScene
	if packed == null:
		printerr("PLAYER_CAPTURE_FAIL scene")
		get_tree().quit(1)
		return
	var world: RegionWorld = packed.instantiate() as RegionWorld
	add_child(world)
	for _i: int in WARMUP_FRAMES:
		await get_tree().process_frame
	_report_position(world, "inicio")
	var ok: bool = await _save("res://build/evidencia/region_player.png")
	var plaza: Vector3 = _plaza_point(world)
	world.place_player(plaza, PLAZA_YAW)
	for _i: int in SETTLE_FRAMES:
		await get_tree().physics_frame
	_report_position(world, "plaza")
	ok = ok and await _save("res://build/evidencia/region_player_plaza.png")
	get_tree().quit(0 if ok else 1)


## Punto de la toma de la plaza, apoyado en el terreno.
func _plaza_point(world: RegionWorld) -> Vector3:
	var blockout: Node3D = world.get_streamer().get_loaded_node(&"s1_cusco")
	if blockout == null:
		printerr("PLAYER_CAPTURE sin sector S1 cargado; la toma queda en la aparición")
		return world.get_player().global_position
	var point: Vector3 = blockout.global_position + PLAZA_OFFSET
	var region: CampaignRegion = world.get_region()
	if region != null:
		point.y = region.height_at(point.x, point.z) + 0.2
	return point


func _report_position(world: RegionWorld, label: String) -> void:
	var player: PlayerFPS = world.get_player()
	var region: CampaignRegion = world.get_region()
	if player == null or region == null:
		print("PLAYER_POS ", label, " sin jugador o región")
		return
	var at: Vector3 = player.global_position
	var ground: float = region.height_at(at.x, at.z)
	print(
		"PLAYER_POS ",
		label,
		" x=",
		snappedf(at.x, 0.1),
		" y=",
		snappedf(at.y, 0.1),
		" z=",
		snappedf(at.z, 0.1),
		" ground=",
		snappedf(ground, 0.1),
		" gap=",
		snappedf(at.y - ground, 0.1),
		" floor=",
		player.is_on_floor()
	)


func _save(path: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var absolute: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var error: Error = image.save_png(absolute)
	if error == OK:
		print("PLAYER_CAPTURE_OK path=", absolute)
		return true
	printerr("PLAYER_CAPTURE_FAIL error=", error)
	return false
