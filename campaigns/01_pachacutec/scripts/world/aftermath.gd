class_name Aftermath
extends Node
## Después de Carmenca (F4 4.3.8): el agricultor ya no está y el barrio lo cuenta.
##
## Lo que dice y hace cada vecino son datos que preguntan por
## [method Aftermath.moment]. Aquí van el día de la victoria, el paso de los días y
## la herramienta que quedó clavada en la chacra.

const DAY_FLAG: StringName = &"m05_dia"
const COUNT_FLAG: StringName = &"m05_cuenta"
const WOUNDED_FLAG: StringName = &"m05_heridos"
const MAX_WOUNDED: int = 4
## Días que los heridos pasan junto a las casas, contando el de la batalla.
const WOUNDED_DAYS: int = 3
## Cuánto se ha secado la chacra según los días pasados; el último, mientras no se riegue.
const DRYNESS: Array[float] = [0.0, 0.45, 0.45, 1.0]
const GARDENS: NodePath = ^"Chacra/Gardens"
## Cuánto hace de la batalla, para los datos.
const NOT_YET: int = 0
const SAME_DAY: int = 1
const LATER: int = 2
const MEMORY: StringName = &"m05_mem_coste"
const MEMORY_TITLE: StringName = &"PCH_M05_MEM_TITULO"
const MEMORY_BODY: StringName = &"PCH_M05_MEM_CUERPO"
const MEMORY_BADGE: StringName = &"N"
const MEMORY_SOURCE: StringName = &"PCH-039"

var _world: RegionWorld = null
var _session: CampaignSession = null
var _tool: FarmTool = null
var _day: int = 0


func setup(world: RegionWorld, session: CampaignSession) -> void:
	_world = world
	_session = session
	_day = WorldClockService.instance().get_day()
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)
	world.get_streamer().sector_loaded.connect(_on_sector_loaded)
	var turn: FarmTurn = FarmTurn.new()
	turn.name = "FarmTurn"
	add_child(turn)
	turn.setup(world.get_journal())
	var reproach: ElderReproach = ElderReproach.new()
	reproach.name = "ElderReproach"
	add_child(reproach)
	reproach.setup(world.get_journal())
	_refresh()


static func has_begun() -> bool:
	return WorldStateService.instance().has_flag(CarmencaBattle.VICTORY_FLAG)


static func moment(state: WorldStateService) -> int:
	if not state.has_flag(CarmencaBattle.VICTORY_FLAG):
		return NOT_YET
	return LATER if days_since(state) > 0 else SAME_DAY


## Días pasados desde la victoria; 0 el mismo día o si no consta.
static func days_since(state: WorldStateService) -> int:
	var won_on: int = state.get_flag(DAY_FLAG)
	return maxi(WorldClockService.instance().get_day() - won_on, 0) if won_on > 0 else 0


## Vecinos heridos que se ven hoy. Una partida ganada sin la cuenta tiene uno.
static func wounded(state: WorldStateService) -> int:
	if not state.has_flag(CarmencaBattle.VICTORY_FLAG) or days_since(state) >= WOUNDED_DAYS:
		return 0
	return clampi(state.get_flag(WOUNDED_FLAG), 1, MAX_WOUNDED)


## Lo que deja la batalla al ganarla: los fosos hundidos donde se peleó y los
## heridos. Uno siempre, uno por cada otra entrada sin foso y uno si la pausa acabó
## con alguien sin levantar.
static func leave_marks(fought: Array[StringName], left_wounded: bool) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var count: int = 2 if left_wounded else 1
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		if not fought.has(entry.id) and not state.has_change(entry.work_id):
			count += 1
	state.set_flag(WOUNDED_FLAG, mini(count, MAX_WOUNDED))
	DefenseWorks.sink(fought)


func get_tool() -> FarmTool:
	return _tool


## Al cambiar de día cambia lo que se cuenta y quién está dónde.
func _process(_delta: float) -> void:
	var day: int = WorldClockService.instance().get_day()
	if day == _day:
		return
	_day = day
	if has_begun():
		_session.get_phases().request_refresh()
		_dry_farm()


func _on_flag_changed(key: StringName, value: int) -> void:
	if value != 0 and (key == CarmencaBattle.VICTORY_FLAG or key == COUNT_FLAG):
		_refresh()
	elif value != 0 and key == FarmTurn.DAY_FLAG:
		_dry_farm()


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == RegionMap.CITY:
		_place_tool()
		_dry_farm()


## Una partida ganada antes de que existiera el día empieza a contar hoy.
func _refresh() -> void:
	if not has_begun():
		return
	var state: WorldStateService = WorldStateService.instance()
	if not state.has_flag(DAY_FLAG):
		state.set_flag(DAY_FLAG, WorldClockService.instance().get_day())
		_session.get_phases().request_refresh()
	if state.has_flag(COUNT_FLAG) and _world.get_journal() != null:
		_world.get_journal().add_memory(
			MEMORY, MEMORY_TITLE, MEMORY_BODY, MEMORY_BADGE, MEMORY_SOURCE
		)
	_place_tool()
	_dry_farm()


func _dry_farm() -> void:
	var city: Node3D = _world.get_streamer().get_loaded_node(RegionMap.CITY)
	if city == null or not has_begun():
		return
	var gardens: NeighborhoodGardens = city.get_node_or_null(GARDENS) as NeighborhoodGardens
	if gardens != null:
		gardens.set_dryness(FarmTurn.dryness(WorldStateService.instance()))


func _place_tool() -> void:
	if _tool != null or not has_begun():
		return
	if _world.get_streamer().get_loaded_node(RegionMap.CITY) == null:
		return
	_tool = FarmTool.new()
	_tool.name = "FarmTool"
	add_child(_tool)
	var point: Vector3 = CampaignRegion.SECTORS[RegionMap.CITY]
	point += Vector3(FarmTool.PLACE.x, 0.0, FarmTool.PLACE.y)
	point.y = _world.get_region().height_at(point.x, point.z)
	_tool.global_position = point
	_tool.looked_at.connect(_on_tool_looked_at)


## Responde a un gesto del jugador: no espera a los avisos atrasados.
func _on_tool_looked_at(line: StringName) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	hud.clear_subtitle()
	hud.show_subtitle(tr(String(line)), FarmTool.SECONDS)
