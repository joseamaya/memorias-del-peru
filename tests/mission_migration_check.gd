extends SceneTree
## Partidas auténticas de 4.1 en el juego de ahora (F4 4.2.3): una por etapa de
## la antigua `m01` y otra tras la victoria. Cada una se retoma en su misión, con
## su diario, su fase y sus conversaciones, y se vuelve a guardar.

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
		"open": &"m04_carmenca",
	},
	"victoria":
	{
		"id": &"m04",
		"phase": &"guerra",
		"done": [&"m01_arrabal", &"m03_hermana", &"m03_partida", &"m04_carmenca"],
		"open": &"",
	},
}

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("mission_migration_check")
	for name: String in OldSaves.V1_NAMES:
		await _check_old_save(name)
	await _check_mission_added_later()
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("MIGRATION")
	quit(0 if ok else 1)


func _check_old_save(name: String) -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var manager: SaveManagerService = SaveManagerService.instance()
	_steps.check("%s: copiada" % name, OldSaves.install(name, CAMPAIGN, AUTO) == OK)
	_steps.check("%s: carga pedida" % name, manager.request_load(CAMPAIGN, AUTO))
	var world: RegionWorld = await _spawn()
	if world == null:
		return
	var expected: Dictionary = EXPECTED[name]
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
		&"m01": &"m01_curaca", &"m03": &"m03_curaca_casa", &"m04": &"m01_curaca_partida"
	}
	var talk: StringName = talks[id]
	_steps.check(
		"%s: conversación" % name, world.get_population().get_dialogue_id(&"npc_curaca") == talk
	)
	_steps.check(
		"%s: columna no se repite" % name, not world.get_session().get_mission().has_departure()
	)
	if name == "etapa_1":
		await _check_continues(world)
	_steps.check("%s: se vuelve a guardar" % name, world.get_session().save_auto())
	await _close(world)
	# Recién guardada ya es de la versión 2: no debe convertirse otra vez.
	var again: Dictionary = manager.load_slot(CAMPAIGN, AUTO)
	_steps.check("%s: versión 2" % name, JsonValue.to_int(again.get("version", 0)) == 2)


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
