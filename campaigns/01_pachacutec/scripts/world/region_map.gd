class_name RegionMap
extends RefCounted
## Rellena el mapa del jugador con lo que hay en la región y lo que él conoce.
##
## Los caminos, el río y las casas salen de los mismos datos que construyen el
## mundo. Un lugar solo tiene nombre cuando se ha descubierto, y las casas de un
## sector no se dibujan hasta conocer algo de él. Adónde ir lo dicen los datos de
## la misión: con un vecino, el sitio donde le toca estar a esta hora.

## Lo que cubre el papel, en metros del mundo (x, z).
const BOUNDS: Rect2 = Rect2(-1900.0, -700.0, 3400.0, 1900.0)
const PAPER_PATH: String = "res://campaigns/01_pachacutec/assets/ui/mapa_pendiente.png"
const RIVER_STEP: float = 20.0
const CITY: StringName = &"s1_cusco"
## Casa del protagonista, desde el centro del Cusco.
const HOME: Vector2 = Vector2(-88.0, -120.0)
const HOME_KEY: String = "PCH_MAPA_TU_CASA"
const WALL_WIDTH: float = 1.0
## Uno de los dos honderos: esperan juntos.
const SLINGER: StringName = &"npc_vecino_03"
## Trazados que no son barrios de la ciudad.
const OUTER_LAYOUTS: Array[String] = [
	"res://campaigns/01_pachacutec/data/barrios/s4_quebrada.tres",
	"res://campaigns/01_pachacutec/data/barrios/s5_paso.tres",
	NeighborhoodLayout.HAMLET_PATH,
	NeighborhoodLayout.FARM_PATH,
]


static func sheet_for(world: RegionWorld) -> MapSheet:
	var sheet: MapSheet = MapSheet.new()
	sheet.paper_path = PAPER_PATH
	sheet.bounds = BOUNDS
	_add_river(sheet)
	_add_routes(sheet)
	var known: Dictionary[StringName, bool] = {CITY: true}
	_add_places(sheet, world.get_discovery(), known)
	_add_buildings(sheet, known)
	refresh_goals(sheet, world)
	var player: PlayerFPS = world.get_player()
	if player != null:
		sheet.player_at = _flat(player.global_position)
		sheet.player_yaw = player.global_rotation.y
	return sheet


static func _add_river(sheet: MapSheet) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = CampaignRegion.RIVER_FROM_X
	while x <= CampaignRegion.RIVER_TO_X:
		points.append(Vector2(x, CampaignRegion.river_axis_z(x)))
		x += RIVER_STEP
	sheet.add_line(points, CampaignRegion.RIVER_WIDTH, MapSheet.Kind.WATER)
	var city: Vector2 = _flat(CampaignRegion.SECTORS[CITY])
	for ford: Vector3 in CuscoRiver.fords():
		var across: Vector2 = CuscoRiver.heading(ford.x).orthogonal() * CuscoRiver.LENGTH_HALF
		var at: Vector2 = Vector2(ford.x, ford.y) + city
		var ends: PackedVector2Array = PackedVector2Array([at - across, at + across])
		sheet.add_line(ends, ford.z * 2.0, MapSheet.Kind.FORD)


static func _add_routes(sheet: MapSheet) -> void:
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var route: CampaignRoute = load(path) as CampaignRoute
		if route == null or not route.on_map:
			continue
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector3 in route.points:
			points.append(_flat(point))
		var is_water: bool = route.surface == &"water"
		var kind: MapSheet.Kind = MapSheet.Kind.WATER if is_water else MapSheet.Kind.ROAD
		sheet.add_line(points, route.width, kind)


static func _add_places(
	sheet: MapSheet, discovery: DiscoveryService, known: Dictionary[StringName, bool]
) -> void:
	sheet.add_place(
		_flat(CampaignRegion.SECTORS[CITY]) + HOME, TranslationServer.translate(HOME_KEY), true
	)
	if discovery == null:
		return
	for place: PoiDefinition in discovery.get_discovered():
		known[place.sector] = true
		sheet.add_place(_flat(place.position), TranslationServer.translate(place.display_name))


static func _add_buildings(sheet: MapSheet, known: Dictionary[StringName, bool]) -> void:
	var city: Vector3 = CampaignRegion.SECTORS[CITY]
	for footprint: PackedVector3Array in CuscoBlockout.house_footprints(city):
		var plan: PackedVector2Array = PackedVector2Array()
		for corner: Vector3 in footprint:
			plan.append(_flat(corner))
		sheet.buildings.append(plan)
	var temple: PackedVector2Array = PackedVector2Array()
	for corner: Vector3 in CuscoSanctuary.footprint(city, 0.0):
		temple.append(_flat(corner))
	sheet.buildings.append(temple)
	for line: Array in CuscoBlockout.arrabal_pircas():
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var points: PackedVector2Array = PackedVector2Array([from + _flat(city), to + _flat(city)])
		sheet.add_line(points, WALL_WIDTH, MapSheet.Kind.WALL)
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		_add_layout(sheet, layout)
	for path: String in OUTER_LAYOUTS:
		var layout: NeighborhoodLayout = load(path) as NeighborhoodLayout
		if known.has(layout.sector):
			_add_layout(sheet, layout)
	if known.has(&"s3_llacta"):
		_add_llacta(sheet)


static func _add_layout(sheet: MapSheet, layout: NeighborhoodLayout) -> void:
	var origin: Vector2 = _flat(CampaignRegion.SECTORS[layout.sector])
	for wall: PackedVector2Array in layout.walls:
		sheet.add_line(_moved(wall, origin), WALL_WIDTH, MapSheet.Kind.WALL)
	for home: Vector3 in layout.homes:
		var at: Vector2 = Vector2(home.x, home.y) + origin
		sheet.buildings.append(_box(at, NeighborhoodLayout.HOME_SIZE, -deg_to_rad(home.z)))
	for hut: Vector3 in layout.huts:
		var at: Vector2 = Vector2(hut.x, hut.y) + origin
		sheet.buildings.append(_box(at, NeighborhoodLayout.HUT_SIZE, -deg_to_rad(hut.z)))


static func _add_llacta(sheet: MapSheet) -> void:
	var origin: Vector2 = _flat(CampaignRegion.SECTORS[&"s3_llacta"])
	for house: NeighborhoodArt.Building in LlactaArt.houses():
		sheet.buildings.append(_box(house.at + origin, house.size, -house.turn))


## Vuelve a mirar qué queda por hacer y dónde.
static func refresh_goals(sheet: MapSheet, world: RegionWorld) -> void:
	sheet.goals.clear()
	sheet.heading = ""
	var session: CampaignSession = world.get_session()
	if session == null or session.get_mission() == null:
		return
	var controller: MissionController = session.get_mission()
	var mission: MissionDefinition = controller.get_mission()
	if mission == null or controller.get_guide() == null:
		return
	var flags: Dictionary[StringName, int] = WorldStateService.instance().get_flags()
	if flags.get(mission.done_flag(), 0) != 0:
		return
	var stage: MissionStage = controller.get_guide().get_stage()
	if stage == null:
		return
	sheet.heading = TranslationServer.translate(stage.title_key)
	if EveNight.is_afternoon():
		_add_eve_goals(sheet, world)
		return
	if stage.tasks.is_empty():
		var at: Vector2 = _spot_of(world, stage.npc, stage.place)
		sheet.add_goal(at, TranslationServer.translate(stage.body_key))
	for task: MissionTask in stage.tasks:
		if task.is_done(flags):
			continue
		var npc: StringName = task.npc
		var place: Vector2 = task.place
		if task.asked_flag != &"" and flags.get(task.asked_flag, 0) != 0:
			npc = &""
			place = _errand_place(mission, task)
		var text: String = TranslationServer.translate(task.text_for(flags))
		sheet.add_goal(_spot_of(world, npc, place), text)


## La víspera: los fosos que aún se pueden cavar, con quién falta hablar y,
## siempre, dónde dormir.
static func _add_eve_goals(sheet: MapSheet, world: RegionWorld) -> void:
	var city: Vector2 = _flat(CampaignRegion.SECTORS[CITY])
	if EveNight.has_light():
		for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
			if not WorldStateService.instance().has_change(entry.work_id):
				sheet.add_goal(city + entry.pit, TranslationServer.translate(entry.goal_key))
	var state: WorldStateService = WorldStateService.instance()
	if not state.has_flag(EveNight.FARMER_FLAG):
		var farm: Vector2 = _spot_of(world, EveNight.FARMER, Vector2.ZERO)
		sheet.add_goal(farm, TranslationServer.translate("PCH_MAPA_AGRICULTOR"))
	if not state.has_flag(EveNight.SLINGERS_FLAG):
		var waiting: Vector2 = _spot_of(world, SLINGER, Vector2.ZERO)
		sheet.add_goal(waiting, TranslationServer.translate("PCH_MAPA_HONDEROS"))
	sheet.add_goal(city + HOME, TranslationServer.translate("PCH_M04_CASA"))


## Dónde está el punto que completa el paso.
static func _errand_place(mission: MissionDefinition, task: MissionTask) -> Vector2:
	for spot: MissionSpot in mission.spots:
		if spot.flag == task.done_flag:
			return spot.position
	return task.place


## En el mundo. Un vecino manda: se señala el sitio que le toca a esta hora, no
## por dónde anda. [constant Vector2.INF] si no se sabe.
static func _spot_of(world: RegionWorld, npc: StringName, place: Vector2) -> Vector2:
	if npc != &"":
		var population: CityPopulation = world.get_population()
		if population != null and population.is_built():
			var goal: Vector3 = population.get_director().get_goal(npc)
			if goal != Vector3.ZERO:
				return _flat(goal)
	if place == Vector2.ZERO:
		return Vector2.INF
	return _flat(CampaignRegion.SECTORS[CITY]) + place


static func _box(at: Vector2, size: Vector3, angle: float) -> PackedVector2Array:
	var half: Vector2 = Vector2(size.x, size.z) * 0.5
	var result: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
		result.append(at + corner.rotated(angle))
	return result


static func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * points


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
