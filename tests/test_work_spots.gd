extends RefCounted
## Puestos de oficio (F4 4.7): datos, sitio exacto, manos sobre la labor y acarreo.

const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const STEP: float = 0.1


func test_every_spot_is_used() -> bool:
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	var used: Dictionary[StringName, bool] = {}
	for npc: NpcDefinition in population.npcs:
		for entry: ScheduleEntry in npc.schedule:
			used[entry.spot_id] = true
	for spot: WorkSpot in population.spots:
		if not used.has(spot.id):
			return false
	return population.spots.size() >= 3 and population.get_problems().is_empty()


## Quien trabaja en la calle tiene su labor: nadie se agacha sin nada delante. En
## la plaza y el santuario no se trabaja la tierra.
func test_outdoor_work_has_a_spot() -> bool:
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	for npc: NpcDefinition in population.npcs:
		for entry: ScheduleEntry in npc.schedule:
			if entry.activity != &"work" or population.indoor_anchors.has(entry.anchor_id):
				continue
			if entry.spot_id == &"" or entry.anchor_id in [&"plaza", &"coricancha"]:
				return false
	return true


## En ninguna jornada, fase ni hora ocupan dos el mismo puesto.
func test_nobody_shares_a_spot() -> bool:
	var population: PopulationDefinition = load(POPULATION) as PopulationDefinition
	var moments: Array[Dictionary] = []
	for phase: int in 3:
		for turn: int in 3:
			moments.append({&"fase": phase, &"jornada": turn})
			for hurt: int in Aftermath.MAX_WOUNDED + 1:
				var after: Dictionary = {&"fase": 2, &"jornada": turn, &"heridos": hurt}
				after[&"despues"] = Aftermath.SAME_DAY if phase == 0 else Aftermath.LATER
				moments.append(after)
			for choice: int in range(1, FarmTurn.FALLOW + 1):
				moments.append(
					{&"fase": 2, &"jornada": turn, &"despues": Aftermath.LATER, &"turno": choice}
				)
			for eve: int in range(1, EveNight.BATTLE_DAY + 1):
				for post: int in EveNight.SLINGER_POSTS.size():
					moments.append(
						{&"fase": 2, &"jornada": turn, &"vispera": eve, &"honderos": post}
					)
			for place: int in ElderReproach.AWAY + 1:
				moments.append(
					{&"fase": 2, &"jornada": turn, &"despues": Aftermath.LATER, &"abuelo": place}
				)
	for moment: Dictionary in moments:
		var now: Dictionary[StringName, int] = {}
		now.assign(moment)
		for minute: int in range(0, 1440, 30):
			var taken: Dictionary[StringName, bool] = {}
			for npc: NpcDefinition in population.npcs:
				var entry: ScheduleEntry = npc.get_entry(minute, now)
				if entry == null or entry.spot_id == &"":
					continue
				if taken.has(entry.spot_id):
					return false
				taken[entry.spot_id] = true
	return true


func test_foreign_spot_is_a_problem() -> bool:
	var population: PopulationDefinition = PopulationDefinition.new()
	population.sector = &"prueba"
	population.anchors = {&"taller": Vector2.ZERO, &"plaza": Vector2(20.0, 0.0)}
	population.spots = [_spot()]
	population.npcs = [_npc(&"plaza")]
	var wrong: int = population.get_problems().size()
	population.npcs = [_npc(&"taller")]
	return wrong == 1 and population.get_problems().is_empty()


## Va al punto exacto, mira la labor y, al acabar, vuelve al anillo.
func test_goal_is_the_spot() -> bool:
	var director: NpcDirector = NpcDirector.new()
	director.autostart = false
	director.posts.spots = {&"telar": _spot()}
	var anchors: Dictionary[StringName, Vector3] = {&"taller": Vector3.ZERO}
	director.register([_npc(&"taller")], anchors)
	director.set_time(600)
	var at_work: Vector3 = director.get_goal(&"npc")
	var saved: Dictionary = director.get_snapshot()
	director.restore_snapshot(saved)
	director.set_time(601)
	var restored: Vector3 = director.get_goal(&"npc")
	director.set_time(1200)
	var after: Vector3 = director.get_goal(&"npc")
	director.free()
	var place: Vector3 = Vector3(5.0, NpcDirector.BODY_OFFSET, 1.0)
	return (
		at_work.is_equal_approx(place)
		and restored.is_equal_approx(place)
		and after.distance_to(place) > 1.0
	)


## Las muñecas siguen el recorrido: fuera del árbol, el motor no lo resolvía.
func test_hands_reach_the_work() -> bool:
	var look: NpcLook = (
		load("res://campaigns/01_pachacutec/data/looks/look_tejedora.tres") as NpcLook
	)
	var model: Node = look.model.instantiate()
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var library: AnimationLibrary = NpcClips.get_library(skeleton)
	var ok: bool = true
	for craft: StringName in NpcCraftClips.ALL:
		var clip: Animation = library.get_animation(craft)
		NpcClips.pose_at_start(skeleton, clip)
		var wrist: Vector3 = NpcCraftClips.PATHS[craft][0.0][0]
		for side: String in ["l", "r"]:
			var bone: int = skeleton.find_bone("hand_" + side)
			var hand: Vector3 = (
				NpcCraftClips.model_frame(skeleton)
				* NpcCraftClips.bone_frame(skeleton, bone).origin
			)
			var out: float = 1.0 if side == "r" else -1.0
			ok = ok and hand.distance_to(Vector3(wrist.x * out, wrist.y, -wrist.z)) < 0.05
	model.free()
	return ok


## Coge la carga, la lleva despacio, la deja y vuelve de vacío.
func test_haul_goes_and_comes_back() -> bool:
	var spot: WorkSpot = _spot()
	spot.hauls = true
	spot.haul_to = Vector2(11.0, 1.0)
	var actor: NpcSimActor = NpcSimActor.new()
	actor.setup(_npc(&"taller"), NpcMover.new())
	actor.position = Vector3(5.0, NpcDirector.BODY_OFFSET, 1.0)
	var free_speed: float = actor.mover.speed
	actor.set_spot(spot)
	var farthest: float = 0.0
	var loaded_out: bool = false
	var trips: int = 0
	var was_loaded: bool = false
	for _i: int in int(40.0 / STEP):
		actor.advance(STEP)
		farthest = maxf(farthest, actor.position.x)
		if actor.is_loaded() and absf(actor.position.x - 8.0) < 0.2:
			loaded_out = actor.mover.speed < free_speed
		if actor.is_loaded() and not was_loaded:
			trips += 1
		was_loaded = actor.is_loaded()
	actor.set_spot(null)
	var ok: bool = loaded_out and trips >= 2 and absf(farthest - 11.0) < NpcHaul.ARRIVED
	ok = ok and not actor.is_loaded() and is_equal_approx(actor.mover.speed, free_speed)
	actor.free()
	return ok


func _spot() -> WorkSpot:
	var spot: WorkSpot = WorkSpot.new()
	spot.id = &"telar"
	spot.anchor_id = &"taller"
	spot.at = Vector2(5.0, 1.0)
	spot.facing = Vector2(5.0, 3.0)
	return spot


func _npc(anchor: StringName) -> NpcDefinition:
	var work: ScheduleEntry = ScheduleEntry.new()
	work.start_minute = 360
	work.end_minute = 1020
	work.anchor_id = anchor
	work.activity = &"work"
	work.spot_id = &"telar"
	var npc: NpcDefinition = NpcDefinition.new()
	npc.id = &"npc"
	npc.home_anchor = &"taller"
	npc.work_anchor = &"taller"
	npc.schedule = [work]
	return npc
