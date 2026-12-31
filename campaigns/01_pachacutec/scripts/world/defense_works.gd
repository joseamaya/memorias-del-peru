class_name DefenseWorks
extends Node
## Obras de defensa del arrabal: fosos con piedra, ramas y púas de palma.
##
## Un foso en cada una de las cuatro entradas ([DefenseEntry]). Antes de construir
## se ve abierto; al construirlo se cubre con ramas y púas y el cambio queda en
## `WorldState.changes`, así que sobrevive al guardado. La batalla de Carmenca
## lee esos cambios: en una entrada con foso, los primeros caen dentro.
##
## PCH-039, clasificación H (tradición narrada) / R (puesta en escena).

signal dug
signal repaired
signal refused

const ENTRIES: DefenseEntrySet = preload(
	"res://campaigns/01_pachacutec/data/defensa/s1_entradas.tres"
)

const TEXT_KEY: StringName = &"PCH_S01_FOSO"
const PIT_SIZE: float = 3.2
## Hasta dónde llega la tierra sacada del foso.
const MOUND_RADIUS: float = 2.9
const OPEN_MODEL: String = "pch_pit_open"
const COVERED_MODEL: String = "pch_pit_covered"
const SUNK_MODEL: String = "pch_pit_sunk"
## Valor del cambio de un foso sobre el que ya se peleó: la tapa cedió.
const SUNK: int = 2
## Y el de uno hundido que se volvió a tapar.
const REPAIRED: int = 3


## Piezas de un punto construible.
class Site:
	var root: Node3D = null
	var open: Node3D = null
	var built: Node3D = null
	var sunk: Node3D = null
	var spot: ChangeInteractable = null


var _world: RegionWorld = null
var _sites: Dictionary[StringName, Site] = {}


## Prepara las obras. Debe llamarse con el mundo creado.
func setup(world: RegionWorld) -> void:
	_world = world
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state == null:
		return
	world_state.world_change_changed.connect(_on_change_changed)
	var streamer: SectorStreamer = world.get_streamer()
	if streamer != null:
		streamer.sector_loaded.connect(_on_sector_loaded)
	_place()


## Si [param point] (local de S1) cae en la tierra removida de un foso.
static func is_pit(point: Vector2, margin: float = 0.0) -> bool:
	for entry: DefenseEntry in ENTRIES.entries:
		if point.distance_to(entry.pit) < MOUND_RADIUS + margin:
			return true
	return false


func get_work_count() -> int:
	return _sites.size()


func get_built_count() -> int:
	return count_built()


static func count_built() -> int:
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return 0
	var count: int = 0
	for entry: DefenseEntry in ENTRIES.entries:
		if state.has_change(entry.work_id):
			count += 1
	return count


## Hunde los fosos hechos de las entradas [param fought].
static func sink(fought: Array[StringName]) -> void:
	var state: WorldStateService = WorldStateService.instance()
	for id: StringName in fought:
		var entry: DefenseEntry = ENTRIES.find(id)
		if entry != null and state.has_change(entry.work_id):
			state.set_change(entry.work_id, SUNK)


func get_spot(id: StringName) -> ChangeInteractable:
	var site: Site = _sites.get(id)
	return site.spot if site != null else null


func is_built(id: StringName) -> bool:
	var site: Site = _sites.get(id)
	return site != null and site.built != null and site.built.visible


func is_sunk(id: StringName) -> bool:
	var site: Site = _sites.get(id)
	return site != null and site.sunk != null and site.sunk.visible


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == &"s1_cusco":
		_place()


func _on_change_changed(id: StringName, value: int) -> void:
	if value == 0 or not _sites.has(id):
		return
	_show_built(id)


## Construye los cuatro puntos cuando el sector de la ciudad está cargado.
func _place() -> void:
	if _world == null or not _sites.is_empty():
		return
	var blockout: CuscoBlockout = (
		_world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
	)
	if blockout == null:
		return
	var region: CampaignRegion = _world.get_region()
	for entry: DefenseEntry in ENTRIES.entries:
		_add_site(entry, blockout, region)


func _add_site(entry: DefenseEntry, blockout: CuscoBlockout, region: CampaignRegion) -> void:
	var local: Vector2 = entry.pit
	var id: StringName = entry.work_id
	var center: Vector3 = blockout.to_global(Vector3(local.x, 0.0, local.y))
	var root: Node3D = Node3D.new()
	root.name = "Work_%s" % String(id)
	root.transform = _on_slope(center, region)
	add_child(root)
	var open: Node3D = _build(root, OPEN_MODEL, "Open")
	var built: Node3D = _build(root, COVERED_MODEL, "Built")
	built.visible = false
	var spot: PitInteractable = PitInteractable.new()
	spot.name = "Interact"
	spot.change_id = id
	spot.text_key = TEXT_KEY
	spot.interact_size = Vector3(PIT_SIZE, 0.9, PIT_SIZE)
	spot.highlight_target = open
	spot.built.connect(func(_id: StringName) -> void: dug.emit())
	spot.refused.connect(refused.emit)
	spot.repaired.connect(repaired.emit)
	root.add_child(spot)
	var site: Site = Site.new()
	site.root = root
	site.open = open
	site.built = built
	site.spot = spot
	_sites[id] = site
	var state: WorldStateService = WorldStateService.instance()
	if state != null and state.has_change(id):
		_show_built(id)


## El terreno no se cava: el hondo queda dentro de un borde de tierra removida.
func _build(root: Node3D, file: String, title: String) -> Node3D:
	var pit: MeshInstance3D = PropModel.open(file)
	pit.name = title
	root.add_child(pit)
	return pit


func _show_built(id: StringName) -> void:
	var site: Site = _sites.get(id)
	if site == null:
		return
	var is_broken: bool = WorldStateService.instance().get_change(id) == SUNK
	site.open.visible = false
	site.built.visible = not is_broken
	if is_broken and site.sunk == null:
		site.sunk = _build(site.root, SUNK_MODEL, "Sunk")
	if site.sunk != null:
		site.sunk.visible = is_broken
	site.spot.highlight_target = site.sunk if is_broken else site.built


## Sitio de la obra, inclinado como el terreno: en llano quedaría un pedestal.
func _on_slope(center: Vector3, region: CampaignRegion) -> Transform3D:
	var half: float = PIT_SIZE * 0.5
	var west: float = region.height_at(center.x - half, center.z)
	var east: float = region.height_at(center.x + half, center.z)
	var north: float = region.height_at(center.x, center.z - half)
	var south: float = region.height_at(center.x, center.z + half)
	var up: Vector3 = Vector3(west - east, PIT_SIZE, north - south).normalized()
	var side: Vector3 = Vector3.RIGHT.slide(up).normalized()
	var height: float = (west + east + north + south) * 0.25
	return Transform3D(Basis(side, up, side.cross(up)), Vector3(center.x, height, center.z))
