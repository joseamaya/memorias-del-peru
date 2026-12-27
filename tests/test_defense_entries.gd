extends RefCounted
## Las cuatro entradas del arrabal: cada foso cierra la suya, están separadas y no
## estorban a las casas, a la chacra ni a los sitios de los vecinos.

const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const WORK_IDS: Array[StringName] = [&"defensa_1", &"defensa_2", &"defensa_3", &"defensa_4"]
## Entre dos entradas hay que ir: no se defienden desde el mismo sitio.
const APART: float = 45.0
const BODY: float = 0.42


func test_saved_works_keep_their_entry() -> bool:
	var ids: Dictionary[StringName, bool] = {}
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		ids[entry.work_id] = true
	return ids.size() == WORK_IDS.size() and ids.has_all(WORK_IDS)


## Por el hueco que deja el foso no caben dos personas a la vez.
func test_each_pit_closes_its_entry() -> bool:
	var ok: bool = true
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		var along: Vector2 = entry.side_a.direction_to(entry.side_b)
		var reach: float = (entry.pit - entry.side_a).dot(along)
		var before: float = reach - DefenseWorks.MOUND_RADIUS
		var after: float = entry.get_width() - reach - DefenseWorks.MOUND_RADIUS
		if maxf(before, after) > BODY * 8.0 or absf((entry.pit - entry.side_a).cross(along)) > 5.0:
			printerr("Entrada %s: el foso deja pasar (%.1f, %.1f)" % [entry.id, before, after])
			ok = false
	return ok


func test_entries_are_apart() -> bool:
	var ok: bool = true
	for first: DefenseEntry in DefenseWorks.ENTRIES.entries:
		for second: DefenseEntry in DefenseWorks.ENTRIES.entries:
			ok = ok and (first == second or first.pit.distance_to(second.pit) > APART)
	return ok


func test_pits_are_out_of_the_way() -> bool:
	var ok: bool = true
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		ok = ok and not FarmArt.LAYOUT.is_built_on(entry.pit, DefenseWorks.MOUND_RADIUS)
		for house: Vector2 in CuscoBlockout.ARRABAL_HOUSES:
			var away: Vector2 = (entry.pit - house).abs()
			var half: Vector2 = (
				Vector2(CuscoBlockout.HOUSE_SIZE.x, CuscoBlockout.HOUSE_SIZE.z) * 0.5
			)
			var gap: Vector2 = (away - half).max(Vector2.ZERO)
			ok = ok and gap.length() > DefenseWorks.MOUND_RADIUS
		for anchor: StringName in population.anchors:
			ok = ok and not DefenseWorks.is_pit(population.anchors[anchor], 1.0)
		for tree: Vector2 in ArrabalNature.QUENUAS:
			ok = ok and not DefenseWorks.is_pit(tree, 0.5)
	return ok


## El camino a Carmenca pasa junto al foso del oeste, no por encima.
func test_the_road_stays_open() -> bool:
	var route: CampaignRoute = (
		load("res://campaigns/01_pachacutec/data/routes/r1_camino_principal.tres") as CampaignRoute
	)
	var center: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	for index: int in range(route.points.size() - 1):
		for step: int in 200:
			var at: Vector3 = route.points[index].lerp(route.points[index + 1], step / 200.0)
			if DefenseWorks.is_pit(Vector2(at.x - center.x, at.z - center.z), 0.6):
				return false
	return true


func test_the_field_is_dug_inside_its_wall() -> bool:
	var layout: NeighborhoodLayout = FarmArt.LAYOUT
	var fence: PackedVector2Array = layout.walls[0]
	var ok: bool = layout.gardens.size() == 2
	for garden: Rect2 in layout.gardens:
		for corner: Vector2 in [garden.position, garden.end]:
			ok = ok and Geometry2D.is_point_in_polygon(corner, fence)
	for segment: PackedVector2Array in layout.wall_segments():
		var middle: Vector2 = (segment[0] + segment[1]) * 0.5
		var free: Vector2 = layout.nearest_free(middle)
		ok = ok and not layout.is_built_on(free, 0.4, false)
	return ok
