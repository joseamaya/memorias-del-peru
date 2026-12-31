extends SceneTree
## Partidas auténticas de 4.1 en el juego de ahora (F4 4.2.3): una por etapa de
## la antigua `m01` y otra tras la victoria. Cada una se retoma en su misión, con
## su diario, su fase y sus conversaciones, y se vuelve a guardar. Las de la
## versión 2 (F4 4.3.7) se guardaron cuando `m04` era la batalla.
##
##   -- v1 | v2 | despues     juega solo uno de los casos

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
## Misión, fase, entradas cerradas y abierta que espera cada partida.
const EXPECTED: Dictionary[String, Dictionary] = {
	"etapa_1": {"id": &"m01", "phase": &"paz", "done": [], "open": &"m01_arrabal"},
	"etapa_2":
	{"id": &"m03", "phase": &"noticia", "done": [&"m01_arrabal"], "open": &"m03_hermana"},
	"etapa_3":
	{
		"id": &"m04",
		"phase": &"guerra",
		"done": [&"m01_arrabal", &"m03_hermana", &"m03_partida"],
		"open": &"m04_discurso",
	},
	"victoria":
	{
		"id": &"m05",
		"phase": &"guerra",
		"done": [&"m01_arrabal", &"m03_hermana", &"m03_partida", &"m05_carmenca", &"m05_vuelta"],
		"open": &"",
	},
}
## Fosos que conserva cada partida de la versión 2, y si aún queda luz para otro.
const V2_EXPECTED: Dictionary[String, Dictionary] = {
	"la_partida":
	{"id": &"m03", "phase": &"noticia", "done": [], "open": &"m03_hermana", "pits": 0},
	"carmenca_2_fosos":
	{"id": &"m04", "phase": &"guerra", "done": [], "open": &"m04_discurso", "pits": 2},
	"carmenca_4_fosos":
	{"id": &"m04", "phase": &"guerra", "done": [], "open": &"m04_discurso", "pits": 4},
	"victoria":
	{"id": &"m05", "phase": &"guerra", "done": [&"m05_carmenca"], "open": &"", "pits": 1},
}

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cases: PackedStringArray = OS.get_cmdline_user_args()
	SaveSandbox.use("mission_migration_check" + "_".join(cases))
	if cases.is_empty() or cases.has("v1"):
		for name: String in OldSaves.V1_NAMES:
			await _check_old_save(name)
	if cases.is_empty() or cases.has("v2"):
		for name: String in OldSaves.V2_NAMES:
			await _check_old_save(name, true)
	if cases.is_empty() or cases.has("despues"):
		await _check_mission_added_later()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("MIGRATION")
	quit(0 if ok else 1)


func _check_old_save(source: String, is_v2: bool = false) -> void:
	var name: String = "v2 %s" % source if is_v2 else source
	var dir: String = OldSaves.V2_DIR if is_v2 else OldSaves.V1_DIR
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	_steps.check("%s: copiada" % name, OldSaves.install(source, CAMPAIGN, AUTO, dir) == OK)
	_steps.check("%s: carga pedida" % name, manager.request_load(CAMPAIGN, AUTO))
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	var expected: Dictionary = V2_EXPECTED[source] if is_v2 else EXPECTED[source]
	var journal: Journal = world.get_journal()
	var id: StringName = expected["id"]
	var phase: StringName = expected["phase"]
	var open: StringName = expected["open"]
	var done: Array = expected["done"]
	_steps.check("%s: restaurada" % name, world.get_session().is_restored())
	_steps.check("%s: misión" % name, world.get_session().get_mission().get_mission_id() == id)
	_steps.check("%s: fase" % name, WorldStateService.instance().get_phase() == phase)
	for entry: StringName in done:
		_steps.check("%s: %s cerrada" % [name, entry], journal.is_done(entry))
	if open != &"":
		_steps.check(
			"%s: %s abierta" % [name, open], journal.has(open) and not journal.is_done(open)
		)
	var talks: Dictionary[StringName, StringName] = {
		&"m01": &"m01_curaca",
		&"m03": &"m03_curaca_casa",
		&"m04": &"m04_curaca_anuncio",
		&"m05": &"m05_cuenta",
	}
	var talk: StringName = talks[id]
	_steps.check(
		"%s: conversación" % name, world.get_population().get_dialogue_id(&"npc_curaca") == talk
	)
	_steps.check(
		"%s: columna no se repite" % name, not world.get_session().get_mission().has_departure()
	)
	if is_v2:
		var pits: int = expected["pits"]
		_steps.check("%s: fosos" % name, DefenseWorks.count_built() == pits)
	if id == &"m05":
		_steps.check("%s: sin víspera en el diario" % name, not journal.has(&"m04_vispera"))
		_steps.check("%s: sin el agricultor" % name, _is_farmer_gone(world))
		_steps.check(
			"%s: no hay otra batalla" % name, world.get_session().get_battle().is_finished()
		)
	if name == "etapa_1":
		await _check_continues(world)
	_steps.check("%s: se vuelve a guardar" % name, world.get_session().save_auto())
	await _close(world)
	# Recién guardada ya es de la versión actual: no debe convertirse otra vez.
	var again: Dictionary = manager.load_slot(CAMPAIGN, AUTO)
	var version: int = JsonValue.to_int(again.get("version", 0))
	_steps.check("%s: versión actual" % name, version == SaveManagerService.SCHEMA_VERSION)


func _is_farmer_gone(world: RegionWorld) -> bool:
	var director: NpcDirector = world.get_population().get_director()
	return director.get_lod(EveNight.FARMER) == NpcSimActor.Lod.DORMANT


## La partida que se quedó a medias de los encargos sigue hasta La partida.
func _check_continues(world: RegionWorld) -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.set_flag(&"m01_lana", 1)
	state.set_flag(&"m01_maiz", 1)
	state.set_flag(&"m01_pirca", 1)
	MissionSkip.finish_news()
	await process_frame
	var mission: MissionController = world.get_session().get_mission()
	_steps.check("etapa_1: sigue en La partida", mission.get_mission_id() == &"m03")
	_steps.check("etapa_1: sale la columna", mission.has_departure())


## Como hará M02: una misión que no existía al guardar y queda por detrás de la
## actual se da por hecha, sin entrada en el diario.
func _check_mission_added_later() -> void:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	CampaignStateService.instance().clear()
	state.set_flag(&"m03_etapa", 1)
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	var mission: MissionController = world.get_session().get_mission()
	_steps.check("misión nueva: no se retrocede", mission.get_mission_id() == &"m03")
	_steps.check("misión nueva: dada por hecha", state.has_flag(&"m01_fin"))
	_steps.check("misión nueva: sin diario", not world.get_journal().has(&"m01_arrabal"))
	await _close(world)


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			return world
	_steps.check("mundo listo", false)
	return null


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
