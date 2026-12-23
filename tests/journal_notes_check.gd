extends SceneTree
## La «Memoria» de la fase 1 jugando (F4 4.2.11): cada lugar escribe su nota al
## llegar andando, la historia escribe la de su final y no la otra, y al cargar
## vuelven todas sin repetirse ni avisar de nuevo.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const MORNING: int = 540
const ERRANDS_OF_M01: Array[StringName] = [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]
## Decisión → nota que se escribe y nota del otro final.
const NEWS: Array[StringName] = [&"mem_aviso_chanan", &"mem_aviso_barrio"]
const SISTER: Array[StringName] = [&"mem_hermana_queda", &"mem_hermana_va"]

var _steps: CheckSteps = CheckSteps.new()
var _set: JournalNoteSet = load(DiscoveryNotes.NOTES_PATH) as JournalNoteSet


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("journal_notes_check")
	_clear()
	WorldClockService.instance().set_time(1, MORNING)
	var world: RegionWorld = await _spawn()
	if world != null:
		await _check_places(world)
		await _check_story(world)
		await _check_reload(world)
	_clear()
	var ok: bool = _steps.is_ok()
	_steps.report("NOTES")
	quit(0 if ok else 1)


func _check_places(world: RegionWorld) -> void:
	# Terminar M01 trae la noticia, como en una partida.
	for flag: StringName in ERRANDS_OF_M01:
		WorldStateService.instance().set_flag(flag, 1)
	await _settle()
	for note: JournalNote in _set.notes:
		if note.poi == &"":
			_steps.check("%s: aún no" % note.id, not world.get_journal().has(note.id))
			continue
		await _visit(world, note.poi)
		_steps.check("%s: al llegar" % note.id, world.get_journal().has(note.id))
		var hint: String = tr(String(note.hint_key))
		_steps.check("%s: aviso traducido" % note.id, hint != String(note.hint_key))
		_steps.check("%s: aviso" % note.id, world.get_player_hud().hint_label.text == hint)


## Las dos decisiones y el final de M02, escritos por las mismas banderas que
## ponen las conversaciones y las misiones.
func _check_story(world: RegionWorld) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var journal: Journal = world.get_journal()
	state.set_flag(WorldPhases.NEWS_FLAG, WorldPhases.NEWS_CURACA_ONLY)
	state.set_flag(WorldPhases.SISTER_FLAG, WorldPhases.SISTER_STAYS)
	var mission: MissionDefinition = (
		load("res://campaigns/01_pachacutec/data/missions/m02_lo_que_trae_el_camino.tres")
		as MissionDefinition
	)
	state.set_flag(mission.done_flag(), 1)
	await _settle()
	_check_decisions("jugando", journal)


func _check_decisions(when: String, journal: Journal) -> void:
	for pair: Array[StringName] in [NEWS, SISTER]:
		_steps.check("%s: %s" % [when, pair[0]], journal.has(pair[0]))
		_steps.check("%s: sin %s" % [when, pair[1]], not journal.has(pair[1]))
	_steps.check("%s: la marcha del inca" % when, journal.has(&"mem_partida"))


func _check_reload(world: RegionWorld) -> void:
	var before: Array[String] = _memories(world.get_journal())
	_steps.check("se guarda", world.get_session().save_auto())
	await _close(world)
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	SaveManagerService.instance().request_load(CAMPAIGN, AUTO)
	var again: RegionWorld = await _spawn()
	if again == null:
		return
	await _settle()
	var journal: Journal = again.get_journal()
	_check_decisions("al cargar", journal)
	var after: Array[String] = _memories(journal)
	_steps.check("al cargar, las mismas", after == before)
	if after != before:
		printerr("antes: ", before, "\ndespués: ", after)
	for note: JournalNote in _set.notes:
		if note.poi != &"":
			_steps.check("al cargar: %s" % note.id, journal.has(note.id))
	await _close(again)


## Notas del diario, ordenadas: cargar puede escribirlas en otro orden.
func _memories(journal: Journal) -> Array[String]:
	var ids: Array[String] = []
	for entry: JournalEntry in journal.get_entries(JournalEntry.Kind.MEMORY):
		ids.append(String(entry.id))
	ids.sort()
	return ids


func _visit(world: RegionWorld, poi: StringName) -> void:
	var point: Vector3 = world.get_discovery().get_definition(poi).position
	point.y = world.get_region().height_at(point.x, point.z) + 0.6
	world.get_player().global_position = point
	await _settle()


func _settle() -> void:
	for _i: int in 6:
		await process_frame


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			return world
	_steps.check("mundo listo", false)
	return null


func _clear() -> void:
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()


func _close(world: RegionWorld) -> void:
	world.queue_free()
	await process_frame
	await process_frame
