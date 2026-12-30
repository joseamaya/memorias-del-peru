class_name SideActivities
extends Node
## Actividades secundarias de la campaña 01: el turno del agua y la manta.
##
## No son un sistema nuevo: son dos cadenas de banderas con sus grafos y un
## punto en el mundo, como la misión. Este nodo escucha [WorldState], cambia la
## conversación de los NPC cuando toca, escribe el diario y coloca el telar.
## La consecuencia de cada decisión se lee en el diario y en lo que dicen los
## vecinos; la reputación queda como contador en `WorldState` hasta que el
## personaje tenga hoja propia.

const MOLENDERA_ID: StringName = &"npc_molendera"
const AGRICULTOR_ID: StringName = &"npc_agricultor"
const TEJEDORA_ID: StringName = &"npc_tejedora"

const AGUA_PEDIDO: StringName = &"m01_agua"
const AGUA_DECIDIDA: StringName = &"s01_agua"
const AGUA_GRAPH: StringName = &"s01_agua"
const AGUA_ECO: StringName = &"s01_agua_eco"
const AGUA_ECO_AGRICULTOR: StringName = &"s01_agua_eco_agricultor"

const LANA_PEDIDO: StringName = &"m01_lana"
const MANTA_PEDIDO: StringName = &"s01_manta_pedido"
const MANTA_HECHA: StringName = &"s01_manta"
const MANTA_GRAPH: StringName = &"s01_manta"
const MANTA_LISTA: StringName = &"s01_manta_lista"

## El pedido del maíz lo da el agricultor. Si el reparto del agua se decide
## antes de hablar con él, no se le puede cambiar a la conversación de eco o la
## etapa 1 se queda sin maíz para siempre.
const MAIZ_PEDIDO: StringName = &"m01_maiz_pedido"

## Las tres decisiones del agua y su entrada de diario.
const AGUA_DECISIONES: Array[Dictionary] = [
	{
		"flag": &"s01_agua_molienda",
		"memory": &"s01_agua_mem_molienda",
		"title": &"PCH_S01_AGUA_MEM_MOLIENDA_TITULO",
		"body": &"PCH_S01_AGUA_MEM_MOLIENDA_CUERPO",
	},
	{
		"flag": &"s01_agua_chacra",
		"memory": &"s01_agua_mem_chacra",
		"title": &"PCH_S01_AGUA_MEM_CHACRA_TITULO",
		"body": &"PCH_S01_AGUA_MEM_CHACRA_CUERPO",
	},
	{
		"flag": &"s01_agua_turnos",
		"memory": &"s01_agua_mem_turnos",
		"title": &"PCH_S01_AGUA_MEM_TURNOS_TITULO",
		"body": &"PCH_S01_AGUA_MEM_TURNOS_CUERPO",
	},
]

const AGUA_QUEST: StringName = &"s01_agua_encargo"
const MANTA_QUEST: StringName = &"s01_manta_encargo"
const AGUA_TITLE: StringName = &"PCH_S01_AGUA_TITULO"
const AGUA_BODY: StringName = &"PCH_S01_AGUA_CUERPO"
const MANTA_TITLE: StringName = &"PCH_S01_MANTA_TITULO"
const MANTA_BODY: StringName = &"PCH_S01_MANTA_CUERPO"
const MEMORY_BADGE: StringName = &"N"
const MEMORY_SOURCE: StringName = &"PCH-039"

## Telar del taller: el tendedero que dibuja [TradeArt].
const LOOM_LOCAL: Vector3 = Vector3(65.0, 0.0, -40.0)
const LOOM_SIZE: Vector3 = Vector3(5.6, 1.7, 0.9)
const MANTA_HEIGHT: float = 1.05

var _world: RegionWorld = null
var _population: CityPopulation = null
var _loom: Node3D = null
var _manta: MeshInstance3D = null


## Prepara las actividades. Debe llamarse con el mundo y la población creados.
func setup(world: RegionWorld, population: CityPopulation) -> void:
	_world = world
	_population = population
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state == null:
		return
	world_state.flag_changed.connect(_on_flag_changed)
	var streamer: SectorStreamer = world.get_streamer()
	if streamer != null:
		streamer.sector_loaded.connect(_on_sector_loaded)
	if population != null:
		if population.is_built():
			_place_loom()
			_restore()
		else:
			# Los diálogos viven en la tabla de la población: hasta que no está
			# construida, `set_dialogue` no encuentra a quién cambiar.
			population.built.connect(_on_population_built)
	else:
		_restore()


func get_loom_spot() -> FlagInteractable:
	if _loom == null:
		return null
	return _loom.get_node_or_null("Interact") as FlagInteractable


func has_manta_visible() -> bool:
	return _manta != null and _manta.visible


## Reconstruye conversaciones y diario desde las banderas guardadas.
func _restore() -> void:
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return
	if state.has_flag(AGUA_DECIDIDA):
		_resolve_agua()
	elif state.has_flag(AGUA_PEDIDO):
		_offer_agua()
	if state.has_flag(LANA_PEDIDO):
		if state.has_flag(MANTA_HECHA):
			_finish_manta()
		else:
			# Si se entregó la lana, la tejedora debe seguir ofreciendo la
			# manta aunque el jugador no la hubiera aceptado antes de cargar.
			_offer_manta()


func _on_flag_changed(key: StringName, value: int) -> void:
	if value == 0:
		return
	match key:
		AGUA_PEDIDO:
			_offer_agua()
		AGUA_DECIDIDA:
			_resolve_agua()
		CarmencaBattle.VICTORY_FLAG:
			var flags: WorldStateService = WorldStateService.instance()
			if flags.has_flag(AGUA_PEDIDO) and WorldPhases.water_choice(flags) == 0:
				_offer_agua()
		LANA_PEDIDO:
			_offer_manta()
		MANTA_HECHA:
			_finish_manta()
		MAIZ_PEDIDO:
			# El agricultor conserva su conversación normal hasta que ya dio el
			# pedido; solo entonces pasa al eco del reparto del agua.
			var state: WorldStateService = WorldStateService.instance()
			if state != null and state.has_flag(AGUA_DECIDIDA):
				_switch(AGRICULTOR_ID, AGUA_ECO_AGRICULTOR)


## La molendera plantea el reparto cuando ya tiene su agua. Tras Carmenca ya no hay
## con quién discutirlo: el encargo se cierra sin decisión.
func _offer_agua() -> void:
	var state: WorldStateService = WorldStateService.instance()
	if Aftermath.has_begun():
		_add_quest(AGUA_QUEST, AGUA_TITLE, AGUA_BODY)
		if _journal() != null:
			_journal().complete_quest(AGUA_QUEST)
		return
	if state != null and state.has_flag(AGUA_DECIDIDA):
		return
	_switch(MOLENDERA_ID, AGUA_GRAPH)
	_add_quest(AGUA_QUEST, AGUA_TITLE, AGUA_BODY)


## Se decidió el reparto: se cierra el encargo, se guarda la decisión y los dos
## vecinos cambian de conversación.
func _resolve_agua() -> void:
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return
	_add_quest(AGUA_QUEST, AGUA_TITLE, AGUA_BODY)
	var journal: Journal = _journal()
	if journal != null:
		journal.complete_quest(AGUA_QUEST)
		for decision: Dictionary in AGUA_DECISIONES:
			var flag: StringName = decision["flag"]
			if not state.has_flag(flag):
				continue
			var memory: StringName = decision["memory"]
			var title: StringName = decision["title"]
			var body: StringName = decision["body"]
			journal.add_memory(memory, title, body, MEMORY_BADGE, MEMORY_SOURCE)
	if not Aftermath.has_begun():
		_switch(MOLENDERA_ID, AGUA_ECO)
	# Si el agricultor todavía no había dado el pedido del maíz, se queda con su
	# conversación normal. El cambio al eco se hace cuando lo da.
	if state.has_flag(MAIZ_PEDIDO):
		_switch(AGRICULTOR_ID, AGUA_ECO_AGRICULTOR)


## La tejedora ofrece la manta cuando ya recibió la lana.
func _offer_manta() -> void:
	var state: WorldStateService = WorldStateService.instance()
	if state != null and state.has_flag(MANTA_HECHA):
		return
	_switch(TEJEDORA_ID, MANTA_GRAPH)
	_add_quest(MANTA_QUEST, MANTA_TITLE, MANTA_BODY)


## La manta está tejida: encargo cerrado, la tejedora lo sabe y se ve en el telar.
func _finish_manta() -> void:
	_add_quest(MANTA_QUEST, MANTA_TITLE, MANTA_BODY)
	var journal: Journal = _journal()
	if journal != null:
		journal.complete_quest(MANTA_QUEST)
	_switch(TEJEDORA_ID, MANTA_LISTA)
	if _manta != null:
		_manta.visible = true


func _switch(npc_id: StringName, dialogue_id: StringName) -> void:
	if _population != null:
		_population.set_dialogue(npc_id, dialogue_id)


func _add_quest(id: StringName, title: StringName, body: StringName) -> void:
	var journal: Journal = _journal()
	if journal != null:
		journal.add_quest(id, title, body)


func _journal() -> Journal:
	return _world.get_journal() if _world != null else null


func _on_population_built() -> void:
	_place_loom()
	_restore()


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == &"s1_cusco":
		_place_loom()


## Coloca el punto del telar en cuanto el sector de la ciudad está cargado.
func _place_loom() -> void:
	if _loom != null or _world == null:
		return
	var blockout: CuscoBlockout = (
		_world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
	)
	if blockout == null:
		return
	var region: CampaignRegion = _world.get_region()
	var point: Vector3 = blockout.to_global(LOOM_LOCAL)
	point.y = region.height_at(point.x, point.z)
	_loom = Node3D.new()
	_loom.name = "Loom"
	_loom.position = point
	add_child(_loom)
	_build_manta()
	var spot: FlagInteractable = FlagInteractable.new()
	spot.name = "Interact"
	spot.flag = MANTA_HECHA
	spot.requires_flag = MANTA_PEDIDO
	spot.text_key = &"PCH_S01_TEJER"
	spot.interact_size = LOOM_SIZE
	spot.highlight_target = _manta
	_loom.add_child(spot)


func _build_manta() -> void:
	_manta = PropModel.open("pch_prop_blanket")
	_manta.name = "Manta"
	_manta.position = Vector3(0.0, MANTA_HEIGHT, 0.14)
	_loom.add_child(_manta)
	var state: WorldStateService = WorldStateService.instance()
	_manta.visible = state != null and state.has_flag(MANTA_HECHA)
