class_name CampaignSession
extends ManualSaveHost
## Sesión de la campaña 01: descanso, guardado y carga.
##
## Es el punto donde se juntan los sistemas de Core (reloj, estado del mundo,
## guardado) con los datos de la campaña (posición del jugador, estado de las
## banderas y rutina de los NPC de la ciudad). No dibuja el mundo: solo decide
## qué se guarda y qué se restaura.
##
## Contrato del guardado: el payload del jugador lleva `position`, `yaw`,
## `place` (nombre del lugar del catálogo más cercano; falta en las partidas
## anteriores a las ranuras manuales),
## `campaign` (banderas y datos de [CampaignState], donde vivirán misión e
## inventario cuando existan) y `npcs` (instantánea de [NpcDirector], solo NPC
## con nombre). Las obras de la defensa viven en [WorldState] y se guardan con
## el resto del mundo.

const CAMPAIGN_ID: StringName = &"01_pachacutec"
const SAVE_SLOT: StringName = SaveManagerService.AUTO_SLOT

var _world: RegionWorld = null
var _player: PlayerFPS = null
var _population: CityPopulation = null
var _overlay: SleepOverlay = null
var _mission: MissionController = null
var _side: SideActivities = null
var _notes: DiscoveryNotes = null
var _defense: DefenseWorks = null
var _battle: CarmencaBattle = null
var _walls: WallRepairs = null
var _errands: DailyErrands = null
var _camp: CampWatch = null
var _phases: PhaseController = null
var _pending_npcs: Dictionary = {}
var _last_save_ok: bool = false
var _restored: bool = false


func setup(world: RegionWorld, player: PlayerFPS, population: CityPopulation) -> void:
	_world = world
	_player = player
	_population = population
	add_to_group(&"campaign_session")
	add_to_group(ManualSaveHost.GROUP)


## Prepara el aviso de pantalla y aplica la carga pendiente, si la hay.
func begin() -> void:
	_overlay = SleepOverlay.new()
	_overlay.name = "SleepOverlay"
	add_child(_overlay)
	if _population != null:
		_population.built.connect(_on_population_built)
	_restored = _restore()
	var marks: SessionMarks = SessionMarks.new()
	add_child(marks)
	marks.setup(_world)
	_build_phases()
	_build_mission()
	_build_wall_repairs()
	_build_camp_watch()
	_build_side_activities()
	_build_family_home()
	_errands = DailyErrands.new()
	add_child(_errands)
	_errands.setup(_world)
	_build_discovery_notes()
	_build_defense_works()
	_build_battle()
	_phases.arm_autosave()


## Duerme en la casa del jugador: sale del interior, avanza a la mañana
## siguiente, despierta a la ciudad y guarda la partida.
func rest_until_morning() -> bool:
	if _player == null or _world == null:
		return false
	# El interior es un bolsillo 400 m bajo el terreno y no sobrevive al
	# guardado: al despertar se sale a la puerta, así seguir jugando y cargar la
	# partida dejan al jugador en el mismo sitio.
	var interiors: InteriorController = _world.get_interiors()
	if interiors != null and interiors.is_inside():
		interiors.exit()
	var rest: Vector2i = RestCycle.apply(WorldClockService.instance())
	if rest == Vector2i.ZERO:
		return false
	_refresh_population()
	_last_save_ok = save_auto()
	if _overlay != null:
		_overlay.show_rest(rest.x, rest.y, _last_save_ok)
	_log(&"rest", "dia=%d" % rest.x)
	return true


## Guarda el estado completo en la ranura automática. Devuelve si se escribió.
func save_auto() -> bool:
	return _save_to(SAVE_SLOT)


func get_save_campaign() -> StringName:
	return CAMPAIGN_ID


## El guardado manual se rechaza en combate y en secuencias (diálogo abierto o
## aviso de descanso en pantalla): docs/11 §10.1.
func get_save_block_reason() -> StringName:
	if _battle != null and _battle.is_active():
		return &"UI_SAVE_BLOCKED_COMBAT"
	if _overlay != null and _overlay.is_active():
		return &"UI_SAVE_BLOCKED_SEQUENCE"
	var hud: PlayerHud = _world.get_player_hud() if _world != null else null
	if hud != null and hud.dialogue_panel != null and hud.dialogue_panel.is_open():
		return &"UI_SAVE_BLOCKED_SEQUENCE"
	return &""


## Guarda en una de las tres ranuras manuales. Devuelve si se escribió.
func save_manual(slot: StringName) -> bool:
	if not SaveSlots.is_manual(slot) or get_save_block_reason() != &"":
		return false
	var saved: bool = _save_to(slot)
	_log(&"manual_save", "ranura=%s ok=%s" % [slot, saved])
	return saved


func _save_to(slot: StringName) -> bool:
	var clock: WorldClockService = WorldClockService.instance()
	var manager: SaveManagerService = SaveManagerService.instance()
	var world_state: WorldStateService = WorldStateService.instance()
	var campaign_state: CampaignStateService = CampaignStateService.instance()
	if clock == null or manager == null or world_state == null or campaign_state == null:
		return false
	if _player == null:
		return false
	# El interior es un bolsillo bajo el terreno que no sobrevive al guardado:
	# dentro de una casa se guarda la puerta por la que se entró.
	var position: Vector3 = _player.global_position
	var yaw: float = _player.rotation.y
	var interiors: InteriorController = _world.get_interiors() if _world != null else null
	if interiors != null and interiors.is_inside():
		position = interiors.get_return_position()
		yaw = interiors.get_return_yaw()
	var payload: Dictionary = {
		"position": _pack_vector(position),
		"yaw": yaw,
		"place": _place_name(position),
		"campaign": campaign_state.to_dict(),
		"npcs": _npc_snapshot(),
	}
	_last_save_ok = manager.save_world(CAMPAIGN_ID, slot, world_state, clock, payload)
	return _last_save_ok


## Indica si la sesión arrancó desde una partida guardada.
func is_restored() -> bool:
	return _restored


## Resultado del último guardado.
func get_last_save_ok() -> bool:
	return _last_save_ok


## Aviso de pantalla, para las pruebas.
func get_overlay() -> SleepOverlay:
	return _overlay


func get_mission() -> MissionController:
	return _mission


func get_side_activities() -> SideActivities:
	return _side


func get_discovery_notes() -> DiscoveryNotes:
	return _notes


func get_defense_works() -> DefenseWorks:
	return _defense


func get_wall_repairs() -> WallRepairs:
	return _walls


func get_errands() -> DailyErrands:
	return _errands


func get_camp_watch() -> CampWatch:
	return _camp


func get_battle() -> CarmencaBattle:
	return _battle


func get_phases() -> PhaseController:
	return _phases


## Va antes que la misión: una partida antigua puede cambiar de fase al
## restaurarla, y el mundo tiene que enterarse.
func _build_phases() -> void:
	_phases = PhaseController.new()
	_phases.name = "Phases"
	add_child(_phases)
	_phases.setup(_world, _population, self)


func _build_battle() -> void:
	_battle = CarmencaBattle.new()
	_battle.name = "Battle"
	add_child(_battle)
	_battle.setup(_world, _defense)


func _build_defense_works() -> void:
	_defense = DefenseWorks.new()
	_defense.name = "DefenseWorks"
	add_child(_defense)
	_defense.setup(_world)


func _build_discovery_notes() -> void:
	_notes = DiscoveryNotes.new()
	_notes.name = "DiscoveryNotes"
	add_child(_notes)
	_notes.setup(_world)


func _build_wall_repairs() -> void:
	_walls = WallRepairs.new()
	_walls.name = "WallRepairs"
	add_child(_walls)
	_walls.setup(_world)
	var dispute: WallDispute = WallDispute.new()
	dispute.name = "WallDispute"
	add_child(dispute)
	dispute.setup(_world)


func _build_camp_watch() -> void:
	_camp = CampWatch.new()
	_camp.name = "CampWatch"
	add_child(_camp)
	_camp.setup(_world)


func _build_family_home() -> void:
	var home: FamilyHome = FamilyHome.new()
	home.name = "FamilyHome"
	add_child(home)
	home.setup(_world, _population)


func _build_side_activities() -> void:
	_side = SideActivities.new()
	_side.name = "SideActivities"
	add_child(_side)
	_side.setup(_world, _population)
	var store: StoreAccount = StoreAccount.new()
	store.name = "StoreAccount"
	add_child(store)
	store.setup(_world, _population)


func _build_mission() -> void:
	_mission = MissionController.new()
	_mission.name = "Mission"
	add_child(_mission)
	_mission.setup(_world, _population)


func get_save_slot() -> StringName:
	return SAVE_SLOT


func _restore() -> bool:
	var manager: SaveManagerService = SaveManagerService.instance()
	var clock: WorldClockService = WorldClockService.instance()
	var world_state: WorldStateService = WorldStateService.instance()
	var campaign_state: CampaignStateService = CampaignStateService.instance()
	if manager == null or clock == null or world_state == null or campaign_state == null:
		return false
	manager.register_migration(CAMPAIGN_ID, MissionSaveMigration.migrate)
	var pending: Dictionary[StringName, StringName] = manager.consume_pending_load()
	if not pending.has(CAMPAIGN_ID):
		return false
	var payload: Dictionary = manager.load_world(
		CAMPAIGN_ID, pending[CAMPAIGN_ID], world_state, clock
	)
	if payload.is_empty():
		return false
	_apply_player(payload)
	var campaign_value: Variant = payload.get("campaign", {})
	if campaign_value is Dictionary:
		campaign_state.from_dict(_as_dict(campaign_value))
	var npcs_value: Variant = payload.get("npcs", {})
	if npcs_value is Dictionary:
		_pending_npcs = _as_dict(npcs_value)
	# La población casi siempre se construye después de este punto. Llamar a
	# `_on_population_built()` aquí hacía que `restore_snapshot()` no aplicara
	# nada (el director aún no tiene definiciones) y borrara la instantánea.
	if _population != null and _population.is_built():
		_on_population_built()
	if _overlay != null:
		_overlay.show_loaded(
			clock.get_day(), clock.get_minute_of_day(), str(payload.get("place", ""))
		)
	_log(&"session_loaded", "dia=%d" % clock.get_day())
	return true


## Nombre del lugar del catálogo más cercano, para la lista de ranuras.
func _place_name(point: Vector3) -> String:
	var discovery: DiscoveryService = _world.get_discovery() if _world != null else null
	var nearest: PoiDefinition = discovery.get_nearest(point) if discovery != null else null
	return nearest.display_name if nearest != null else ""


func _apply_player(payload: Dictionary) -> void:
	var position_value: Variant = payload.get("position", null)
	if not (position_value is Array) or _world == null:
		return
	var points: Array = _as_array(position_value)
	if points.size() != 3:
		return
	var point: Vector3 = Vector3(_to_float(points[0]), _to_float(points[1]), _to_float(points[2]))
	var yaw: float = _to_float(payload.get("yaw", 0.0))
	# Una partida anterior a los barrios pudo quedar donde ahora hay un muro.
	_world.place_player(NeighborhoodLayout.step_out(point, _world.get_region()), yaw)


## Despierta a la ciudad: los NPC vuelven a su ancla de la nueva hora.
func _refresh_population() -> void:
	var director: NpcDirector = _director()
	if director == null:
		return
	_population.sync_clock(WorldClockService.instance())
	director.teleport_to_goal()
	director.update_lod()


func _on_population_built() -> void:
	if _pending_npcs.is_empty():
		return
	var director: NpcDirector = _director()
	if director == null:
		return
	if director.restore_snapshot(_pending_npcs):
		director.update_lod()
	_pending_npcs = {}


func _log(event: StringName, detail: String) -> void:
	var log_service: SessionLogService = SessionLogService.instance()
	if log_service != null:
		log_service.mark(event, detail)


func _npc_snapshot() -> Dictionary:
	if _population == null or not _population.is_built():
		return {}
	var director: NpcDirector = _director()
	if director == null:
		return {}
	return director.get_snapshot()


func _director() -> NpcDirector:
	if _population == null:
		return null
	return _population.get_director()


static func _pack_vector(point: Vector3) -> Array:
	return [point.x, point.y, point.z]


func _to_float(value: Variant) -> float:
	return str(value).to_float()


# El payload viene de JSON; las comprobaciones `is` se hacen antes de llamar.
# Se concentran aquí las dos únicas supresiones necesarias.
static func _as_dict(value: Variant) -> Dictionary:
	@warning_ignore("unsafe_cast")
	return value as Dictionary


static func _as_array(value: Variant) -> Array:
	@warning_ignore("unsafe_cast")
	return value as Array
