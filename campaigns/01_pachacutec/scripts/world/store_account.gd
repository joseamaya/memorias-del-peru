class_name StoreAccount
extends Node
## «La cuenta del almacén» (S01): el principal quiere llevarse el maíz del ayllu.
##
## Se decide hablando con él o con Chanan. Aquí van el diario y lo que dice el
## agricultor, que comparte conversaciones con el turno del agua; los costales y
## la rutina del principal son datos de fase.

## El costal que se subió en M01: se va con los demás.
const MORNING_SACK: NodePath = ^"Spot_m01_maiz"
const FARMER: StringName = &"npc_agricultor"
const ASKED_FLAG: StringName = &"s01_deposito_pedido"
const SEEN_FLAG: StringName = &"s01_deposito_visto"
const HINT: StringName = &"s01_almacen_agricultor"
const QUEST: StringName = &"s01_deposito_encargo"
const TITLE: StringName = &"PCH_S01_ALMACEN_TITULO"
const BODY: StringName = &"PCH_S01_ALMACEN_CUERPO"
const MEMORY: StringName = &"s01_deposito_mem"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-051"
const OUTCOMES: Dictionary[int, String] = {
	WorldPhases.STORE_EMPTY: "CALLAR",
	WorldPhases.STORE_HALF: "AVISAR",
	WorldPhases.STORE_FULL: "PLANTARSE",
}
## Lo que cuenta el agricultor cuando ya se fueron.
const TOLD_AFTER: Dictionary[int, StringName] = {
	WorldPhases.STORE_EMPTY: &"s01_almacen_agricultor_vacio",
	WorldPhases.STORE_HALF: &"s01_almacen_agricultor_mitad",
	WorldPhases.STORE_FULL: &"s01_almacen_agricultor_lleno",
}

var _world: RegionWorld = null
var _journal: Journal = null
var _population: CityPopulation = null


## Debe llamarse después de [SideActivities]: los dos cambian lo que dice el
## agricultor, y manda este.
func setup(world: RegionWorld, population: CityPopulation) -> void:
	_world = world
	_journal = world.get_journal()
	_population = population
	var state: WorldStateService = WorldStateService.instance()
	if state == null or _journal == null:
		return
	state.flag_changed.connect(_on_flag_changed)
	state.phase_changed.connect(_on_phase_changed)
	if population != null and not population.is_built():
		population.built.connect(_refresh)
	_refresh()


func _on_flag_changed(_key: StringName, value: int) -> void:
	if value != 0:
		_refresh()


func _on_phase_changed(_phase: StringName) -> void:
	_refresh()


func _refresh() -> void:
	var state: WorldStateService = WorldStateService.instance()
	var index: int = WorldPhases.index_of(state.get_phase())
	if index < WorldPhases.index_of(WorldPhases.NOTICIA):
		return
	var left: bool = WorldPhases.conditions_for(index, state)[WorldPhases.LEFT_KEY] == 1
	var asked: bool = state.has_flag(ASKED_FLAG) or state.has_flag(SEEN_FLAG)
	var outcome: int = state.get_flag(WorldPhases.STORE_FLAG)
	if left and asked and outcome == 0:
		# No decir nada hasta que se van es haber callado.
		state.set_flag(WorldPhases.STORE_FLAG, WorldPhases.STORE_EMPTY)
		return
	if asked:
		_journal.add_quest(QUEST, TITLE, BODY)
	if outcome != 0:
		_close(outcome)
	if _population != null:
		var told: StringName = TOLD_AFTER[maxi(outcome, WorldPhases.STORE_EMPTY)]
		_population.set_dialogue(FARMER, told if left else HINT)
	var spots: Node3D = _world.get_session().get_mission().get_spots()
	if spots != null and spots.has_node(MORNING_SACK):
		var sack: Node3D = spots.get_node(MORNING_SACK) as Node3D
		sack.visible = not left or outcome > WorldPhases.STORE_EMPTY


func _close(outcome: int) -> void:
	_journal.add_quest(QUEST, TITLE, BODY)
	_journal.complete_quest(QUEST)
	var title: StringName = StringName("PCH_S01_ALMACEN_MEM_%s_TITULO" % OUTCOMES[outcome])
	var body: StringName = StringName("PCH_S01_ALMACEN_MEM_%s_CUERPO" % OUTCOMES[outcome])
	_journal.add_memory(MEMORY, title, body, BADGE, SOURCE)
