class_name RiverWading
extends Node
## Dice al jugador cuánta agua del río le cubre los pies, y salpica al pisar.
## Por las piedras de los vados los pies van por encima: ahí no hace nada.

## Más hondo que esto no es el río: las salas de las casas están bajo tierra.
const MAX_DEPTH: float = 1.5
## Cuánto adelanta la salpicadura al cuerpo, en segundos de marcha.
const SPLASH_LEAD: float = 0.35
const SOUNDS: Array[AudioStream] = [
	preload("res://shared_assets/audio/pasos_agua_01.wav"),
	preload("res://shared_assets/audio/pasos_agua_02.wav"),
	preload("res://shared_assets/audio/pasos_agua_03.wav"),
]

@export var region: CampaignRegion

var _player: PlayerFPS = null
var _splash: WaterSplash = null
var _was_grounded: bool = true


func _physics_process(_delta: float) -> void:
	if _player == null:
		_find_player()
		return
	var grounded: bool = _player.is_on_floor()
	# En el aire se conserva: saltando no se cruza el río en seco.
	if grounded:
		var feet: Vector3 = _player.global_position
		var depth: float = region.water_level_at(feet.x, feet.z) - feet.y
		_player.wading.set_depth(depth if depth < MAX_DEPTH else 0.0)
		if not _was_grounded:
			_on_footstep()
	_was_grounded = grounded


func get_splash() -> WaterSplash:
	return _splash


func _find_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as PlayerFPS
	if _player == null:
		return
	var steps: FootstepSet = FootstepSet.new()
	steps.surface = PlayerWading.SURFACE
	steps.streams = SOUNDS
	_player.footstep_sets.append(steps)
	_player.footstep_taken.connect(_on_footstep)
	_splash = WaterSplash.new()
	add_child(_splash)


func _on_footstep() -> void:
	if not _player.wading.is_wet():
		return
	var at: Vector3 = _player.global_position
	at += Vector3(_player.velocity.x, 0.0, _player.velocity.z) * SPLASH_LEAD
	at.y = region.water_level_at(at.x, at.z)
	var east: float = region.water_level_at(at.x + 0.5, at.z)
	var south: float = region.water_level_at(at.x, at.z + 0.5)
	if minf(at.y, minf(east, south)) > -INF:
		var up: Vector3 = Vector3(at.y - east, 0.5, at.y - south).normalized()
		_splash.burst(at, up)
