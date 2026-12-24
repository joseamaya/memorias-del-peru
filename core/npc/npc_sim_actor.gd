class_name NpcSimActor
extends Node3D
## Representación viva de un NPC dentro de un sector.
##
## El actor solo existe mientras el director lo considera activo. El LOD decide
## si se mueve y si reproduce animación. Con aspecto propio ([NpcLook]) usa su
## modelo; sin él, la figura de blockout ([NpcGestures]).

enum Lod {
	DORMANT,
	SIMULATED,
	ANIMATED,
}

var id: StringName = &""
var definition: NpcDefinition = null
var mover: NpcMover = null

var _lod: int = Lod.DORMANT
var _activity: StringName = NpcGestures.IDLE
var _look_at: Vector3 = Vector3.ZERO
var _walking: bool = false
var _body: Node3D = null
var _figure: NpcFigure = null
var _animation: AnimationPlayer = null
var _spot: WorkSpot = null
var _haul: NpcHaul = null
var _solid: NpcSolidBody = null
## Parado en su camino porque tiene al jugador delante.
var _waiting: bool = false


## Construye cuerpo y animación de marcador. El nodo queda dormido.
##
## Si la definición trae `dialogue_id`, añade un punto de conversación con su
## colisionador: solo los NPC con nombre y diálogo se pueden hablar.
func setup(npc_definition: NpcDefinition, npc_mover: NpcMover) -> void:
	definition = npc_definition
	mover = npc_mover
	if definition != null:
		id = definition.id
		name = String(id)
	_build_body()
	_solid = NpcSolidBody.new()
	add_child(_solid)
	_ensure_talk()
	set_lod(Lod.DORMANT)


func set_lod(level: int) -> void:
	if _lod == level:
		return
	_lod = level
	if _body != null:
		_body.visible = level != Lod.DORMANT
	_apply_gesture()


func get_lod() -> int:
	return _lod


func is_animated() -> bool:
	return _lod == Lod.ANIMATED


## Punto al que mira el jugador al hablar. El actor vive en el centro del
## cuerpo (0,9 m sobre el suelo), no en los pies: sin esto el encuadre apuntaba
## 0,75 m por encima de la cabeza.
func focus_point() -> Vector3:
	return global_position + Vector3.UP * 0.7


func advance(delta: float) -> void:
	if mover == null:
		return
	if _must_wait(delta):
		return
	if _haul != null:
		_advance_haul(delta)
	var before: Vector3 = position
	mover.advance(self, delta)
	var walking: bool = Vector2(position.x - before.x, position.z - before.z).length() > 0.001
	_face(position + (position - before) if walking else _look_at)
	if walking != _walking:
		_walking = walking
		_apply_gesture()


## Qué hace y hacia dónde mira, en el espacio de su padre.
func set_task(activity: StringName, look: Vector3) -> void:
	_look_at = look
	_ensure_talk()
	if not _walking and not _waiting:
		_face(look)
	if activity == _activity:
		return
	_activity = activity
	_apply_gesture()


## Puesto de oficio que ocupa, con las posiciones en el espacio de su padre.
func set_spot(spot: WorkSpot) -> void:
	if spot == _spot:
		return
	if _haul != null:
		_haul.release(mover)
	_spot = spot
	_haul = NpcHaul.new(spot, mover) if spot != null and spot.hauls and mover != null else null
	_apply_gesture()


## Lleva una carga en brazos.
func is_loaded() -> bool:
	return _haul != null and _haul.is_loaded()


## Actividad que se le ve hacer; vacía mientras camina.
func get_shown_activity() -> StringName:
	return &"" if _walking or _waiting else _activity


## Cede el paso al jugador que tiene delante: se para en el sitio.
func _must_wait(delta: float) -> bool:
	var heading: Vector3 = mover.get_heading(position)
	var waits: bool = heading != Vector3.ZERO and _solid.should_wait(heading, delta)
	if waits:
		_face(position + heading)
	if waits != _waiting:
		_waiting = waits
		_apply_gesture()
	return waits


func _advance_haul(delta: float) -> void:
	var loaded: bool = _haul.is_loaded()
	var bending: bool = _haul.is_bending()
	_haul.advance(position, mover, delta)
	if loaded != _haul.is_loaded() and _figure != null:
		_figure.hold(_spot if _haul.is_loaded() else null, NpcGestures.CARRY)
	if bending != _haul.is_bending():
		_apply_gesture()


func _build_body() -> void:
	if definition != null and definition.look != null:
		_figure = NpcFigure.new()
		_figure.name = "Body"
		add_child(_figure)
		_figure.setup(definition.look, NpcDirector.BODY_OFFSET)
		_body = _figure
		return
	var capsule: MeshInstance3D = MeshInstance3D.new()
	capsule.name = "Body"
	capsule.mesh = NpcGestures.get_body(_tier_color())
	add_child(capsule)
	_body = capsule
	var arms: MeshInstance3D = MeshInstance3D.new()
	arms.name = "Arms"
	arms.mesh = NpcGestures.get_arms()
	arms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms.position = Vector3(0.0, 0.25, -0.22)
	_body.add_child(arms)
	_animation = AnimationPlayer.new()
	_animation.name = "Animation"
	_animation.add_animation_library(&"", NpcGestures.get_library())
	add_child(_animation)


## Animado, el gesto se mueve; de lejos queda la postura, sin coste.
func _apply_gesture() -> void:
	if _figure != null:
		_apply_figure()
		return
	if _animation == null:
		return
	if _lod == Lod.DORMANT:
		_animation.stop()
		return
	var gesture: StringName = NpcGestures.gesture_for(_activity)
	if _waiting:
		gesture = NpcGestures.IDLE
	elif _walking:
		gesture = NpcGestures.WALK
	_animation.play(gesture)
	_animation.seek(_phase() * _animation.current_animation_length, true)
	if _lod == Lod.SIMULATED:
		_animation.pause()


func _apply_figure() -> void:
	if _lod == Lod.DORMANT:
		_figure.stop()
		return
	if _haul == null:
		var at_work: bool = _spot != null and not _walking and not _waiting
		_figure.hold(_spot if at_work else null, _spot.gesture if at_work else &"")
	var gesture: StringName = _figure_gesture()
	var speed: float = mover.speed if mover != null and not _waiting else 0.0
	var phase: float = 0.0 if _haul != null and _haul.is_bending() else _phase()
	_figure.play(gesture, phase, _lod == Lod.ANIMATED, speed)


func _figure_gesture() -> StringName:
	if _waiting:
		return NpcGestures.CARRY if is_loaded() else NpcGestures.IDLE
	if _walking:
		return NpcGestures.CARRY if is_loaded() else NpcGestures.WALK
	if _spot != null and _spot.gesture != &"":
		return _spot.gesture
	if _haul != null and not _haul.is_bending():
		return NpcGestures.IDLE
	return NpcGestures.gesture_for(_activity)


## Cada uno empieza en un punto distinto: dos vecinos no se mueven a la vez.
func _phase() -> float:
	return float(absi(String(id).hash()) % 100) / 100.0


func _face(point: Vector3) -> void:
	var way: Vector3 = point - position
	if Vector2(way.x, way.z).length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)


## Una misión puede dar conversación a un vecino que ya está en la calle.
func _ensure_talk() -> void:
	if definition != null and definition.dialogue_id != &"" and not has_node(^"Talk"):
		_build_talk()


func _build_talk() -> void:
	var talk: NpcInteractable = NpcInteractable.new()
	talk.name = "Talk"
	talk.setup(definition)
	talk.highlight_target = _body
	add_child(talk)


func _tier_color() -> Color:
	if definition == null:
		return Color(0.6, 0.6, 0.6)
	match definition.tier:
		NpcDefinition.Tier.NARRATIVE:
			return Color(0.85, 0.72, 0.40)
		NpcDefinition.Tier.AMBIENT:
			return Color(0.55, 0.58, 0.60)
		_:
			return Color(0.62, 0.45, 0.30)
