class_name NpcBarks
extends Node3D
## Lo que dicen los vecinos al pasar: una frase cada vez, sobre quien habla.
##
## Hay un silencio entre frases, otro más largo por vecino, y ninguna se repite
## mientras queden otras por decir. No guarda nada: es ambiente.

signal spoken(id: StringName, line: StringName)

## Distancia a la que se oye a un vecino.
const HEAR_DISTANCE: float = 9.0
const SHOW_SECONDS: float = 3.5
const MIN_SILENCE: float = 9.0
const MAX_SILENCE: float = 16.0
## Pausa de un mismo vecino.
const SPEAKER_SILENCE: float = 40.0
## Espera antes de volver a buscar si no hay nadie cerca.
const RETRY_SECONDS: float = 1.0
const LABEL_HEIGHT: float = 1.25

var catalog: BarkCatalog = null
## Devuelve `true` cuando nadie debe hablar: diálogo, combate, interior.
var is_muted: Callable = Callable()

var _director: NpcDirector = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _label: Label3D = null
var _speaker: StringName = &""
var _reply: StringName = &""
var _reply_speaker: StringName = &""
var _showing: float = 0.0
var _silence: float = RETRY_SECONDS
var _time: float = 0.0
var _last_spoken: Dictionary[StringName, float] = {}
## Frases ya dichas de cada grupo desde la última vuelta.
var _used: Array[StringName] = []
var _last_line: StringName = &""


func setup(director: NpcDirector, bark_catalog: BarkCatalog) -> void:
	_director = director
	catalog = bark_catalog
	_label = Label3D.new()
	_label.name = "Line"
	_label.font_size = 56
	_label.outline_size = 22
	_label.outline_modulate = Color(0.08, 0.05, 0.03)
	_label.pixel_size = 0.0028
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.width = 900.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _director == null or catalog == null:
		return
	_time += delta
	if is_muted.is_valid() and is_muted.call() == true:
		_hide()
		return
	if _speaker != &"":
		_showing -= delta
		var actor: NpcSimActor = _actor(_speaker)
		if actor == null or _showing <= 0.0:
			_finish_line()
		else:
			_label.global_position = actor.global_position + Vector3.UP * LABEL_HEIGHT
		return
	_silence -= delta
	if _silence <= 0.0:
		_silence = RETRY_SECONDS
		_start_line()


func is_speaking() -> bool:
	return _speaker != &""


## Elige una frase que no sea la última ni, si quedan otras, una ya dicha.
func pick(lines: Array[StringName]) -> StringName:
	var fresh: Array[StringName] = []
	for line: StringName in lines:
		if not _used.has(line):
			fresh.append(line)
	if fresh.is_empty():
		for line: StringName in lines:
			_used.erase(line)
			if line != _last_line or lines.size() == 1:
				fresh.append(line)
	var chosen: StringName = fresh[_rng.randi_range(0, fresh.size() - 1)]
	_used.append(chosen)
	_last_line = chosen
	return chosen


func _start_line() -> void:
	var actor: NpcSimActor = _nearest_speaker()
	if actor == null:
		return
	var bark_set: BarkSet = catalog.find_set(actor.get_shown_activity(), _director.world_conditions)
	var line: StringName = pick(bark_set.lines)
	_reply = bark_set.get_reply(line)
	_reply_speaker = _director.posts.get_partner(actor.id)
	_say(actor.id, line)


## El vecino más cercano con algo que decir y que lleva un rato callado.
func _nearest_speaker() -> NpcSimActor:
	if _director.target == null:
		return null
	var ear: Vector3 = _director.target.global_position
	var best: NpcSimActor = null
	var best_distance: float = HEAR_DISTANCE
	for child: Node in _director.get_children():
		var actor: NpcSimActor = child as NpcSimActor
		if actor == null or actor.is_queued_for_deletion() or not actor.is_animated():
			continue
		var distance: float = actor.global_position.distance_to(ear)
		if distance > best_distance:
			continue
		if _time - _last_spoken.get(actor.id, -SPEAKER_SILENCE) < SPEAKER_SILENCE:
			continue
		if catalog.find_set(actor.get_shown_activity(), _director.world_conditions) == null:
			continue
		best = actor
		best_distance = distance
	return best


func _say(id: StringName, line: StringName) -> void:
	_speaker = id
	_showing = SHOW_SECONDS
	_last_spoken[id] = _time
	_label.text = tr(String(line))
	_label.global_position = _actor(id).global_position + Vector3.UP * LABEL_HEIGHT
	_label.visible = true
	spoken.emit(id, line)


func _finish_line() -> void:
	var line: StringName = _reply
	var id: StringName = _reply_speaker
	_hide()
	if line != &"" and _actor(id) != null:
		_say(id, line)


func _hide() -> void:
	_speaker = &""
	_reply = &""
	_reply_speaker = &""
	_label.visible = false
	_silence = _rng.randf_range(MIN_SILENCE, MAX_SILENCE)


## Por ID y no por nombre de nodo: quien se va y vuelve en el mismo fotograma
## cambia de nombre mientras el cuerpo anterior se libera.
func _actor(id: StringName) -> NpcSimActor:
	if id == &"":
		return null
	for child: Node in _director.get_children():
		var actor: NpcSimActor = child as NpcSimActor
		if actor != null and actor.id == id and not actor.is_queued_for_deletion():
			return actor
	return null
