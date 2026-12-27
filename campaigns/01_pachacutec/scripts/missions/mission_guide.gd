class_name MissionGuide
extends Node
## Dice por dónde seguir: mantiene los pasos de la misión en el diario y avisa en
## pantalla cuando uno cambia.
##
## No señala nada en el mundo: las indicaciones son palabras. Los avisos esperan
## a que termine la conversación o el aviso anterior.

const NOTICE_SECONDS: float = 7.0
const NOTED_KEY: StringName = &"PCH_GUIA_ANOTADO"
const LEFT_KEY: StringName = &"PCH_GUIA_QUEDAN"
const LAST_KEY: StringName = &"PCH_GUIA_QUEDA_UNO"

var _world: RegionWorld = null
var _stage: MissionStage = null
var _entry: StringName = &""
var _notices: Array[String] = []


func setup(world: RegionWorld) -> void:
	_world = world
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)


## Pasa a contar los pasos de [param stage], cuya entrada del diario es [param entry].
func follow(stage: MissionStage, entry: StringName) -> void:
	_stage = stage
	_entry = entry
	_notices.clear()
	_write()


func get_stage() -> MissionStage:
	return _stage


## Avisos que aún no se han enseñado.
func get_pending() -> Array[String]:
	return _notices.duplicate()


func _process(_delta: float) -> void:
	if _notices.is_empty():
		return
	var hud: PlayerHud = _world.get_player_hud()
	if hud == null or hud.is_showing_hint() or _world.get_dialogue().is_active():
		return
	var text: String = _notices.pop_front()
	hud.show_hint(text, NOTICE_SECONDS)


func _on_flag_changed(key: StringName, value: int) -> void:
	if _stage == null or value == 0:
		return
	var flags: Dictionary[StringName, int] = WorldStateService.instance().get_flags()
	if key == _stage.brief_flag:
		_notices.append(tr(String(NOTED_KEY)))
	for task: MissionTask in _stage.tasks:
		if key == task.done_flag:
			_write()
			_announce_done(task, flags)
		elif key == task.asked_flag and not task.is_done(flags):
			_write()
			_notices.append(tr(String(task.asked_key)))


## Lo hecho y cuánto queda. Del último paso avisa ya la etapa siguiente.
func _announce_done(task: MissionTask, flags: Dictionary[StringName, int]) -> void:
	var left: int = 0
	for other: MissionTask in _stage.tasks:
		left += 0 if other.is_done(flags) else 1
	if left == 0:
		return
	var count: String = tr(String(LAST_KEY)) if left == 1 else tr(String(LEFT_KEY)) % left
	_notices.append("%s %s" % [tr(String(task.done_key)), count])


func _write() -> void:
	var journal: Journal = _world.get_journal()
	if journal == null or _stage == null:
		return
	var flags: Dictionary[StringName, int] = WorldStateService.instance().get_flags()
	var steps: Array[StringName] = []
	var finished: Array[StringName] = []
	for task: MissionTask in _stage.tasks:
		steps.append(task.text_for(flags))
		if task.is_done(flags):
			finished.append(task.done_key)
	journal.set_quest_steps(_entry, steps, finished)
	journal.current = _entry
