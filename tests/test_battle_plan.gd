extends RefCounted
## La batalla descrita en datos: momentos, grupos y fosos coherentes.

const PLAN: BattlePlan = CarmencaBattle.PLAN


func test_every_moment_is_complete() -> bool:
	var ok: bool = PLAN.moments.size() == 3
	for moment: BattleMoment in _all_moments():
		ok = ok and moment.id != &"" and not moment.groups.is_empty()
		ok = ok and moment.respawn != Vector2.ZERO and moment.facing != Vector2.ZERO
		for key: StringName in [moment.start_key, moment.end_key, moment.status_key]:
			ok = ok and TranslationServer.translate(key) != key
		# Un puesto sin línea, o al revés, dejaría a los vecinos sin sitio.
		ok = ok and (moment.hold_radius > 0.0) == (moment.line != Vector2.ZERO)
	return ok


func test_groups_fit_and_guard_a_place() -> bool:
	var ok: bool = true
	for moment: BattleMoment in _all_moments():
		for group: BattleGroup in moment.groups:
			ok = ok and group.count <= BattleHost.MAX_CHANCAS
			ok = ok and group.at != Vector2.ZERO and group.anchor != Vector2.ZERO
			# Quien ni espera ni tiene camino aparecería ya encima.
			ok = ok and (group.wake_radius > 0.0 or not group.route.is_empty())
	return ok


func test_defended_entries_exist() -> bool:
	var ok: bool = PLAN.moments[0].entry == &"oeste"
	for moment: BattleMoment in _all_moments():
		if moment.entry != &"":
			ok = ok and DefenseWorks.ENTRIES.find(moment.entry) != null
	return ok


## Cede la que no tenga foso; con las dos igual, la del noroeste.
func test_the_worst_prepared_entry_gives_way() -> bool:
	var moment: BattleMoment = PLAN.moments[1]
	var pits: Array[StringName] = []
	var has_pit: Callable = func(id: StringName) -> bool: return pits.has(id)
	var ok: bool = moment.weakest(has_pit).entry == &"noroeste"
	pits.assign([&"noroeste"])
	ok = ok and moment.weakest(has_pit).entry == &"noreste"
	pits.assign([&"noreste"])
	ok = ok and moment.weakest(has_pit).entry == &"noroeste"
	pits.assign([&"noroeste", &"noreste"])
	return ok and moment.weakest(has_pit).entry == &"noroeste"


## En el vado muere el agricultor, y no se ve.
func test_nobody_fights_at_the_ford() -> bool:
	return _all_moments().all(func(one: BattleMoment) -> bool: return one.entry != &"sur")


## Al ceder, los vecinos quedan más adentro, no más cerca del paso.
func test_the_line_falls_back_inwards() -> bool:
	var ok: bool = true
	for moment: BattleMoment in [PLAN.moments[1], PLAN.moments[1].twin]:
		var pit: Vector3 = DefenseWorks.ENTRIES.find(moment.entry).get_pit_position()
		var gate: Vector2 = Vector2(pit.x, pit.z)
		ok = ok and moment.fall_back.distance_to(gate) > moment.line.distance_to(gate) + 8.0
		ok = ok and TranslationServer.translate(moment.fall_back_key) != moment.fall_back_key
	return ok


## Abrir el foso del oeste no puede empezar la batalla.
func test_building_the_pit_does_not_start_the_battle() -> bool:
	var pit: Vector3 = DefenseWorks.ENTRIES.find(&"oeste").get_pit_position()
	for step: int in 16:
		var around: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(step) / 16.0)
		if PLAN.is_start(pit + around * 5.0):
			return false
	return PLAN.is_start(Vector3(1024.0, 0.0, 311.0))


func test_march_follows_the_road_and_leaves_it_for_a_rival() -> bool:
	var march: ChancaMarch = ChancaMarch.new(PackedVector2Array([Vector2(10, 0), Vector2(10, 10)]))
	var ok: bool = march.heading(Vector3.ZERO).is_equal_approx(Vector3.RIGHT)
	ok = ok and march.heading(Vector3(9.0, 0.0, 0.0)).z > 0.9 and not march.is_over()
	march.notice(ChancaMarch.ENGAGE_DISTANCE + 1.0)
	ok = ok and not march.is_over()
	march.notice(ChancaMarch.ENGAGE_DISTANCE - 1.0)
	return ok and march.is_over()


func test_waiting_group_wakes_when_someone_comes() -> bool:
	var march: ChancaMarch = ChancaMarch.new(PackedVector2Array(), 20.0)
	march.notice(21.0)
	var ok: bool = march.is_waiting() and march.heading(Vector3.ZERO).is_zero_approx()
	march.notice(19.0)
	return ok and not march.is_waiting() and march.is_over()


## El condenado va al foso aunque tenga a alguien delante.
func test_doomed_one_reaches_the_pit() -> bool:
	var march: ChancaMarch = ChancaMarch.new(PackedVector2Array([Vector2(30, 0)]))
	march.doom(Vector3(30.0, 0.0, 4.0))
	march.notice(2.0)
	var at: Vector3 = Vector3.ZERO
	for _step: int in 60:
		if march.has_fallen(at):
			return true
		at += march.heading(at)
	return false


func test_walk_goes_straight_unless_a_wall_forces_a_detour() -> bool:
	var open: BattleWalk = BattleWalk.new(Callable())
	var ok: bool = open.heading(Vector3.ZERO, Vector3(4, 0, 0), 0.1).is_equal_approx(Vector3.RIGHT)
	var around: Callable = func(from: Vector3, to: Vector3) -> PackedVector3Array:
		return PackedVector3Array([from, Vector3(0, 0, 10), Vector3(4, 0, 10), to])
	var walled: BattleWalk = BattleWalk.new(around)
	ok = ok and walled.heading(Vector3.ZERO, Vector3(4, 0, 0), 0.1).z > 0.9
	var direct: Callable = func(from: Vector3, to: Vector3) -> PackedVector3Array:
		return PackedVector3Array([from, to])
	var clear: BattleWalk = BattleWalk.new(direct)
	return ok and clear.heading(Vector3.ZERO, Vector3(4, 0, 0), 0.1).x > 0.9


## Los heridos y quien vuelve tras caer no pueden acabar dentro de una casa.
func test_refuges_and_returns_are_outdoors() -> bool:
	var houses: Array[PackedVector3Array] = CuscoBlockout.house_footprints(
		CampaignRegion.SECTORS[&"s1_cusco"], AlliedWarrior.BODY_RADIUS
	)
	var ok: bool = true
	for moment: BattleMoment in _all_moments():
		var spots: Array[Vector3] = [Vector3(moment.respawn.x, 0.0, moment.respawn.y)]
		if moment.refuge != Vector2.ZERO:
			var center: Vector3 = Vector3(moment.refuge.x, 0.0, moment.refuge.y)
			for slot: int in BattleLine.COUNT:
				spots.append(BattlePaths.refuge_spot(center, slot))
		for spot: Vector3 in spots:
			for house: PackedVector3Array in houses:
				var inside: bool = spot.x > house[0].x and spot.x < house[2].x
				inside = inside and spot.z > house[0].z and spot.z < house[2].z
				if inside:
					printerr("%s: %s cae dentro de una casa" % [moment.id, spot])
				ok = ok and not inside
	return ok


## La pausa va después de la bajada, con sus textos y sitio para trabajar.
func test_the_pause_is_complete() -> bool:
	var pause: BattlePause = PLAN.moments[0].pause
	var ok: bool = pause != null and PLAN.moments[1].pause == null
	var keys: Array[StringName] = [
		pause.start_key, pause.status_key, pause.wall_done_key, pause.take_key, pause.give_key
	]
	keys.append_array([pause.stones_done_key, pause.help_key, pause.help_done_key])
	keys.append_array(pause.course_keys)
	for key: StringName in keys:
		ok = ok and TranslationServer.translate(key) != key
	return ok and pause.choices == 2 and pause.wall_from.distance_to(pause.wall_to) < 6.5


func _all_moments() -> Array[BattleMoment]:
	var result: Array[BattleMoment] = []
	for moment: BattleMoment in PLAN.moments:
		result.append(moment)
		if moment.twin != null:
			result.append(moment.twin)
	return result
