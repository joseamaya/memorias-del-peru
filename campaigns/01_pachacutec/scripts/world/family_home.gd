class_name FamilyHome
extends Node
## La casa de Yauri: su nota en el diario y su familia dentro (F4 4.2.4 y 4.2.8).
##
## La madre y la hermana son vecinas como las demás —`data/npcs/`— con una puerta
## por ancla. Sus rutinas se solapan para que siempre haya alguien en casa. Tras
## La partida, el sitio de la hermana queda ocupado o recogido.

const MEMORY_ID: StringName = &"mem_yauri"
const MEMORY_TITLE: StringName = &"PCH_MEM_YAURI_TITULO"
const MEMORY_BODY: StringName = &"PCH_MEM_YAURI_CUERPO"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-043"
## Parientes que se van. Salen de la puerta hacia el camino del oeste.
const RELATIVES: int = 3
const RELATIVES_START: Vector2 = Vector2(-94.0, -112.0)
## Manta de la hermana, extendida o enrollada junto a la pared.
const MAT_SPOT: Vector3 = Vector3(2.8, 0.0, -2.2)
const MAT_OPEN: String = "pch_prop_mat_open"
const HOME_WORK: String = "res://campaigns/01_pachacutec/data/puestos/casa.tres"
const MAT_ROLLED: String = "pch_prop_mat_rolled"

var _world: RegionWorld = null
var _farewell_pending: bool = false


func setup(world: RegionWorld, population: CityPopulation) -> void:
	_world = world
	var journal: Journal = world.get_journal()
	if journal != null:
		journal.add_memory(MEMORY_ID, MEMORY_TITLE, MEMORY_BODY, BADGE, SOURCE)
	if population == null or world.get_interiors() == null:
		return
	var art: InteriorArt = InteriorArt.new()
	art.name = "InteriorArt"
	add_child(art)
	art.setup(world.get_interiors())
	var residents: InteriorResidents = InteriorResidents.new()
	residents.name = "Residents"
	add_child(residents)
	residents.work = (load(HOME_WORK) as WorkSpot).duplicate() as WorkSpot
	residents.work.finish = SurfaceMaterials.apply_to_model
	residents.setup(world.get_interiors(), population.get_director())
	world.get_interiors().entered.connect(_on_entered)
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)


## La columna de los parientes, mientras camina.
func get_farewell() -> DepartureColumn:
	return get_node_or_null(^"Farewell") as DepartureColumn


func _process(_delta: float) -> void:
	if not _farewell_pending or _world.get_dialogue().is_active():
		return
	if not _world.get_interiors().is_inside():
		_farewell_pending = false
		_start_farewell()


## Solo al decidirlo jugando: al cargar ya se han ido.
func _on_flag_changed(key: StringName, value: int) -> void:
	if key == WorldPhases.SISTER_FLAG and value != 0:
		_farewell_pending = true


func _on_entered(door: InteriorDoor, room: InteriorRoom) -> void:
	if not door.player_home:
		return
	var state: WorldStateService = WorldStateService.instance()
	var gone: bool = state.get_flag(WorldPhases.SISTER_FLAG) == WorldPhases.SISTER_GONE
	var mat: MeshInstance3D = PropModel.open(MAT_ROLLED if gone else MAT_OPEN)
	mat.name = "SisterMat"
	mat.position = MAT_SPOT
	room.add_child(mat)


func _start_farewell() -> void:
	var city: Node3D = _world.get_streamer().get_loaded_node(&"s1_cusco")
	if city == null:
		return
	var gone: bool = (
		WorldStateService.instance().get_flag(WorldPhases.SISTER_FLAG) == WorldPhases.SISTER_GONE
	)
	var region: CampaignRegion = _world.get_region()
	var start: Vector3 = city.to_global(Vector3(RELATIVES_START.x, 0.0, RELATIVES_START.y))
	start.y = region.height_at(start.x, start.z)
	var column: DepartureColumn = DepartureColumn.new()
	column.name = "Farewell"
	add_child(column)
	column.setup(start, Vector3.LEFT, region, RELATIVES + (1 if gone else 0), 0)
