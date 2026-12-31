extends RefCounted
## Frases sueltas (F4 4.2.5): ninguna se repite seguida ni antes de decir las
## demás, y cada fase jugable tiene las suyas, traducidas.

const CATALOG_PATH: String = "res://campaigns/01_pachacutec/data/barks/s1_cusco.tres"
const PLAYED_PHASES: Array[StringName] = [WorldPhases.PAZ, WorldPhases.NOTICIA, WorldPhases.GUERRA]
const ROUNDS: int = 50


func test_line_never_repeats_in_a_row() -> bool:
	var barks: NpcBarks = NpcBarks.new()
	var lines: Array[StringName] = [&"a", &"b", &"c"]
	var last: StringName = &""
	var ok: bool = true
	for _round: int in ROUNDS:
		var seen: Array[StringName] = []
		for _i: int in lines.size():
			var line: StringName = barks.pick(lines)
			ok = ok and line != last and not seen.has(line)
			seen.append(line)
			last = line
	barks.free()
	return ok


func test_every_played_phase_has_lines() -> bool:
	var catalog: BarkCatalog = load(CATALOG_PATH) as BarkCatalog
	for phase: StringName in PLAYED_PHASES:
		for activity: StringName in [&"work", &"converse"]:
			var found: BarkSet = catalog.find_set(
				activity, {WorldPhases.CONDITION_KEY: WorldPhases.index_of(phase)}
			)
			if found == null or found.lines.size() < 3:
				printerr("FRASES faltan en ", phase, " para ", activity)
				return false
			if activity == NpcPosts.CONVERSE and found.replies.size() != found.lines.size():
				printerr("FRASES sin respuesta en ", phase)
				return false
	return true


## Cada jornada tiene frases propias; las del día anterior no vuelven al siguiente.
func test_every_day_turn_has_its_own_lines() -> bool:
	var catalog: BarkCatalog = load(CATALOG_PATH) as BarkCatalog
	for phase: StringName in PLAYED_PHASES:
		for activity: StringName in [&"work", &"converse"]:
			var heard: Array[StringName] = []
			for turn: int in WorldPhases.DAY_TURNS:
				var conditions: Dictionary[StringName, int] = {
					WorldPhases.CONDITION_KEY: WorldPhases.index_of(phase),
					WorldPhases.WALL_KEY: WorldPhases.WALL_WEST,
					WorldPhases.DAY_KEY: turn,
				}
				var found: BarkSet = catalog.find_set(activity, conditions)
				if found.lines.size() < 3:
					return false
				for line: StringName in found.lines:
					if heard.has(line):
						printerr("FRASES repetida entre jornadas: ", line)
						return false
					heard.append(line)
	return true


## Después de Carmenca nadie prepara la batalla: tres jornadas distintas.
func test_nobody_prepares_a_battle_already_won() -> bool:
	var catalog: BarkCatalog = load(CATALOG_PATH) as BarkCatalog
	for case: int in 2 * (FarmTurn.FALLOW + 1):
		var activity: StringName = &"work" if case % 2 == 0 else &"converse"
		var heard: Array[StringName] = []
		for turn: int in WorldPhases.DAY_TURNS:
			for after: int in [Aftermath.SAME_DAY, Aftermath.LATER]:
				var conditions: Dictionary[StringName, int] = {
					WorldPhases.CONDITION_KEY: WorldPhases.index_of(WorldPhases.GUERRA),
					WorldPhases.NEWS_KEY: WorldPhases.NEWS_EVERYONE,
					WorldPhases.DAY_KEY: turn,
					WorldPhases.AFTER_KEY: after,
					WorldPhases.TURN_KEY: floori(case * 0.5),
				}
				var found: BarkSet = catalog.find_set(activity, conditions)
				if (
					found.conditions.get(WorldPhases.AFTER_KEY, 0) != after
					or found.lines.size() < 3
				):
					return false
				if after == Aftermath.SAME_DAY:
					continue
				for line: StringName in found.lines:
					if heard.has(line):
						return false
					heard.append(line)
	return true


func test_lines_are_translated() -> bool:
	var catalog: BarkCatalog = load(CATALOG_PATH) as BarkCatalog
	for bark_set: BarkSet in catalog.sets:
		for key: StringName in bark_set.lines + bark_set.replies:
			if tr(String(key)) == String(key):
				printerr("FRASES sin traducir: ", key)
				return false
	return true
