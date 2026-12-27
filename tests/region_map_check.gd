extends SceneTree
## El mapa del jugador: se abre con M, solo nombra lo descubierto, dice dónde estás
## y señala cada paso de todas las misiones. Cerrarlo devuelve el control.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 240
const HIDDEN_PLACE: StringName = &"poi_19"

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("region_map_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(1, 480)
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await _check_minimap(world)
	await _check_open(world)
	_check_discovery(world)
	_check_goals(world)
	_check_every_mission(world)
	WorldStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("MAPA")
	quit(0 if ok else 1)


func _check_open(world: RegionWorld) -> void:
	var ui: RegionUi = world.get_node("Interface") as RegionUi
	await _press(KEY_M)
	_steps.check("M lo abre", ui.map.is_open())
	_steps.check("el jugador se queda quieto", world.get_player().is_controls_locked())
	var sheet: MapSheet = ui.map.get_sheet()
	var at: Vector3 = world.get_player().global_position
	_steps.check("dice dónde estás", sheet.player_at.distance_to(Vector2(at.x, at.z)) < 1.0)
	var canvas: MapCanvas = ui.map.canvas
	var middle: Vector2 = canvas.size * 0.5
	_steps.check("contigo en el centro", canvas.to_paper(sheet.player_at).distance_to(middle) < 2.0)
	var front: Vector3 = at - world.get_player().global_basis.z * 40.0
	var ahead: Vector2 = canvas.to_paper(Vector2(front.x, front.z)) - middle
	_steps.check("y lo que miras, arriba", absf(ahead.x) < 1.0 and ahead.y < -45.0)
	var reach: float = canvas.get_reach()
	canvas.zoom(2.0)
	_steps.check("se acerca", canvas.get_reach() < reach)
	_steps.check("sin perderte", canvas.to_paper(sheet.player_at).distance_to(middle) < 2.0)
	var region: MapCanvas = ui.map.region
	var paper: Rect2 = Rect2(Vector2.ZERO, region.size).grow(1.0)
	_steps.check("la región cabe entera", paper.has_point(region.to_paper(sheet.bounds.position)))
	_steps.check("hasta el final", paper.has_point(region.to_paper(sheet.bounds.end)))
	await _press(KEY_ESCAPE)
	_steps.check("Esc lo cierra sin pausar", not ui.map.is_open() and not paused)
	_steps.check("y devuelve el control", not world.get_player().is_controls_locked())
	_steps.check("y el HUD", ui.hud.visible)
	ui.toggle_journal()
	await _press(KEY_M)
	_steps.check("el mapa sustituye al diario", ui.map.is_open() and not ui.is_journal_open())
	ui.toggle_journal()
	_steps.check("y el diario al mapa", ui.is_journal_open() and not ui.map.is_open())
	_steps.check("con el jugador quieto", world.get_player().is_controls_locked())
	ui.toggle_journal()


## El redondo: en su esquina, girado hacia donde se mira y con lo lejano en el borde.
func _check_minimap(world: RegionWorld) -> void:
	var ui: RegionUi = world.get_node("Interface") as RegionUi
	var disc: Minimap = ui.minimap.minimap
	var player: PlayerFPS = world.get_player()
	var middle: Vector2 = Vector2.ONE * Minimap.RADIUS
	_steps.check("está a la vista", disc.is_visible_in_tree())
	var spot: Rect2 = disc.get_global_rect()
	var screen: Vector2 = disc.get_viewport_rect().size
	_steps.check(
		"abajo a la izquierda", spot.end.x < screen.x * 0.5 and spot.position.y > screen.y * 0.5
	)
	for other: Control in [ui.hud.stamina_bar, ui.hud.subtitle_label]:
		_steps.check("sin tapar el HUD", not spot.intersects(other.get_global_rect()))
	for turn: float in [0.0, 1.3, -2.6]:
		player.rotation.y = turn
		await process_frame
		await process_frame
		var at: Vector3 = player.global_position
		_steps.check("tú en el centro", disc.to_disc(Vector2(at.x, at.z)).distance_to(middle) < 1.0)
		var ahead: Vector3 = at - player.global_basis.z * 40.0
		var shown: Vector2 = disc.to_disc(Vector2(ahead.x, ahead.z)) - middle
		_steps.check("delante es arriba", absf(shown.x) < 1.0 and shown.y < -45.0)
	var far: Vector2 = disc.mark_at(Vector2(-1000.0, 0.0))
	_steps.check("lo lejano queda en el borde", far.distance_to(middle) < Minimap.RADIUS)
	for toggle: Callable in [ui.toggle_map, ui.toggle_journal]:
		toggle.call()
		await process_frame
		_steps.check("se quita al abrir otra cosa", not disc.visible)
		toggle.call()
		await process_frame
		_steps.check("y vuelve", disc.visible)


func _check_discovery(world: RegionWorld) -> void:
	var place: PoiDefinition = world.get_discovery().get_definition(HIDDEN_PLACE)
	_steps.check("no nombra lo que no conoces", not _names(world).has(place.display_name))
	world.get_discovery().discover(HIDDEN_PLACE)
	_steps.check("lo nombra al descubrirlo", _names(world).has(place.display_name))
	_steps.check("tu casa tiene nombre", _names(world).has("Tu casa"))
	for route: Vector3 in (load(CampaignRoutes.ROUTE_PATHS[4]) as CampaignRoute).points.slice(1, 4):
		for line: MapSheet.Line in RegionMap.sheet_for(world).lines:
			var hidden: bool = not line.points.has(Vector2(route.x, route.z))
			_steps.check("la ruta oculta no sale", hidden)


func _check_goals(world: RegionWorld) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var sheet: MapSheet = RegionMap.sheet_for(world)
	_steps.check("cuatro encargos", sheet.goals.size() == 4)
	state.set_flag(&"m01_agua_pedido", 1)
	var asked: MapSheet.Goal = RegionMap.sheet_for(world).goals[1]
	var basin: Vector2 = Vector2(1200.0 - 118.0, 400.0 - 102.0)
	_steps.check("con el agua pedida señala la pila", asked.at.distance_to(basin) < 0.1)
	state.set_flag(&"m01_agua", 1)
	_steps.check("lo hecho desaparece", RegionMap.sheet_for(world).goals.size() == 3)


## Cada etapa de la campaña, jugada en orden, sabe a dónde mandar.
func _check_every_mission(world: RegionWorld) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var catalog: MissionCatalog = load(MissionController.CATALOG_PATH) as MissionCatalog
	for mission: MissionDefinition in catalog.missions:
		for stage: MissionStage in mission.stages:
			var sheet: MapSheet = RegionMap.sheet_for(world)
			var title: String = TranslationServer.translate(stage.title_key)
			_steps.check("%s: es la etapa" % stage.id, sheet.heading == title)
			_steps.check("%s: hay destino" % stage.id, not sheet.goals.is_empty())
			for goal: MapSheet.Goal in sheet.goals:
				var known: bool = goal.at.is_finite() and RegionMap.BOUNDS.has_point(goal.at)
				_steps.check("%s: %s" % [stage.id, goal.text.left(30)], known)
			for flag: StringName in stage.required_flags:
				state.set_flag(flag, 1)
	_steps.check("al terminar no manda a nada", RegionMap.sheet_for(world).goals.is_empty())


func _names(world: RegionWorld) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for place: MapSheet.Place in RegionMap.sheet_for(world).places:
		result.append(place.title)
	return result


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.device = InputEvent.DEVICE_ID_KEYBOARD
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame
