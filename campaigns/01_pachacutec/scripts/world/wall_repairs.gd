class_name WallRepairs
extends Node3D
## Pircas caídas de S1: el oficio de Yauri (F4 4.2.6).
##
## Qué muros hay y dónde es un dato (`data/pircas/`). Este nodo pinta las hiladas
## puestas y las piedras que faltan por colocar, y avisa a la misión al terminar.

const WALLS_PATH: String = "res://campaigns/01_pachacutec/data/pircas/s1_cusco.tres"
const SECTOR: StringName = &"s1_cusco"
const NOTICE_SECONDS: float = 5.0
const STONES_PER_COURSE: int = 7
const STONE_SIZE: Vector3 = Vector3(0.46, 0.3, 0.36)
## Las piedras sueltas quedan a este lado del muro, sin estorbar el paso.
const RUBBLE_OFFSET: float = 1.1


## Piezas de un muro ya colocado en el mundo.
class Site:
	var wall: WallRepair = null
	var root: Node3D = null
	var masonry: Node3D = null
	var rubble: MultiMeshInstance3D = null
	var point: WallRepairPoint = null


var _world: RegionWorld = null
var _sites: Dictionary[StringName, Site] = {}


## Debe llamarse después de restaurar la partida y las misiones.
func setup(world: RegionWorld) -> void:
	_world = world
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return
	state.world_change_changed.connect(_on_change_changed)
	world.get_streamer().sector_loaded.connect(_on_sector_loaded)
	_place()


func get_point(id: StringName) -> WallRepairPoint:
	var site: Site = _sites.get(id)
	return site.point if site != null else null


## Hiladas que se ven puestas.
func get_shown_courses(id: StringName) -> int:
	var site: Site = _sites.get(id)
	if site == null or site.masonry == null:
		return 0
	return JsonValue.to_int(site.masonry.get_meta(&"courses", 0))


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == SECTOR:
		_place()


func _place() -> void:
	var city: Node3D = _world.get_streamer().get_loaded_node(SECTOR) as Node3D
	if city == null or not _sites.is_empty():
		return
	var walls: WallRepairSet = load(WALLS_PATH) as WallRepairSet
	if walls == null:
		push_error("No se pudieron cargar las pircas: %s" % WALLS_PATH)
		return
	for wall: WallRepair in walls.walls:
		if wall != null and wall.is_valid():
			_add_site(wall, city)


func _add_site(wall: WallRepair, city: Node3D) -> void:
	var site: Site = Site.new()
	site.wall = wall
	site.root = Node3D.new()
	site.root.name = String(wall.id)
	add_child(site.root)
	var start: Vector3 = city.to_global(Vector3(wall.from.x, 0.0, wall.from.y))
	var end: Vector3 = city.to_global(Vector3(wall.to.x, 0.0, wall.to.y))
	site.root.set_meta(&"from", Vector2(start.x, start.z))
	site.root.set_meta(&"to", Vector2(end.x, end.z))
	site.point = WallRepairPoint.new()
	site.point.name = "Point"
	site.root.add_child(site.point)
	site.point.setup(wall)
	var center: Vector3 = (start + end) * 0.5
	center.y = _ground(center.x, center.z)
	site.point.position = center
	site.point.rotation.y = -Vector2(end.x - start.x, end.z - start.z).angle()
	site.rubble = _build_rubble(wall, start, end)
	site.root.add_child(site.rubble)
	site.point.highlight_target = site.rubble
	# Antes de apuntarlo: ponerlo al día no es terminarlo, y no se anuncia.
	_settle(site)
	_sites[wall.id] = site
	_show(site)


## Pone al día un muro al cargar: hecho en una partida anterior a la obra, o
## coronado sin que la bandera llegara a guardarse.
func _settle(site: Site) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var wall: WallRepair = site.wall
	if wall.implied_by != &"" and state.has_flag(wall.implied_by):
		state.set_change(wall.id, wall.get_course_count())
	if wall.done_flag != &"" and state.get_change(wall.id) >= wall.get_course_count():
		state.set_flag(wall.done_flag, wall.done_value)


func _on_change_changed(id: StringName, value: int) -> void:
	var site: Site = _sites.get(id)
	if site == null:
		return
	_show(site)
	if _sites.has(site.wall.rival):
		_show(_sites[site.wall.rival])
	if value < site.wall.get_course_count():
		return
	_notice(site.wall.done_key)
	if site.wall.done_flag != &"":
		WorldStateService.instance().set_flag(site.wall.done_flag, site.wall.done_value)


func _show(site: Site) -> void:
	var total: int = site.wall.get_course_count()
	var courses: int = clampi(WorldStateService.instance().get_change(site.wall.id), 0, total)
	if site.masonry != null:
		site.masonry.queue_free()
		site.masonry = null
	site.rubble.multimesh.visible_instance_count = (total - courses) * STONES_PER_COURSE
	# La piedra del trazo descartado se gasta en el otro.
	var discarded: bool = WorldStateService.instance().get_change(site.wall.rival) > 0
	site.rubble.visible = courses < total and not discarded
	if courses == 0:
		return
	var from: Vector2 = site.root.get_meta(&"from")
	var to: Vector2 = site.root.get_meta(&"to")
	var height: float = site.wall.size.y * float(courses) / float(total)
	site.masonry = TerrainWall.build(
		site.root, from, to, Vector2(site.wall.size.x, height), CuscoBlockout.STONE, _ground
	)
	DryStone.dress(site.masonry, from, to, Vector2(site.wall.size.x, height), _ground)
	site.masonry.set_meta(&"courses", courses)


## Piedras caídas al pie del muro, en una sola malla repetida. Las últimas de la
## lista son las primeras que se colocan.
func _build_rubble(wall: WallRepair, start: Vector3, end: Vector3) -> MultiMeshInstance3D:
	var stones: MultiMesh = MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.mesh = DryStone.stone_mesh()
	stones.instance_count = wall.get_course_count() * STONES_PER_COURSE
	var along: Vector3 = (end - start).normalized()
	var side: Vector3 = Vector3(-along.z, 0.0, along.x)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = String(wall.id).hash()
	for index: int in stones.instance_count:
		var at: Vector3 = start.lerp(end, rng.randf_range(0.08, 0.92))
		at += side * (RUBBLE_OFFSET + rng.randf_range(-0.55, 0.75))
		at.y = _ground(at.x, at.z) + STONE_SIZE.y * 0.3
		var turn: Basis = Basis.from_euler(
			Vector3(
				rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3)
			)
		)
		stones.set_instance_transform(index, Transform3D(turn * Basis.from_scale(STONE_SIZE), at))
	var rubble: MultiMeshInstance3D = MultiMeshInstance3D.new()
	rubble.name = "Rubble"
	rubble.multimesh = stones
	rubble.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.STONE, DryStone.TINTS[0]
	)
	return rubble


func _notice(key: StringName) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	if hud != null and key != &"":
		hud.show_hint(tr(String(key)), NOTICE_SECONDS)


func _ground(x: float, z: float) -> float:
	return _world.get_region().height_at(x, z)
