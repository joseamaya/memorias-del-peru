class_name SessionMarks
extends Node
## Anota la partida en el registro de sesión: misiones, decisiones, lugares y
## pausas, con su hora. De ahí sale la duración de cada misión sin cronómetro.
##
## Solo escribe si el juego se arrancó con `--session <código>`; lo resume
## `tools/session_duration.py`. Debe añadirse antes que [MissionController] para
## no perder el comienzo de la primera misión.

var _log: SessionLogService = null


func setup(world: RegionWorld) -> void:
	var service: SessionLogService = SessionLogService.instance()
	var state: WorldStateService = WorldStateService.instance()
	if service == null or not service.is_active() or state == null:
		return
	_log = service
	state.flag_changed.connect(_on_value.bind(&"flag"))
	state.world_change_changed.connect(_on_value.bind(&"change"))
	state.phase_changed.connect(_on_phase_changed)
	if world.get_discovery() != null:
		world.get_discovery().poi_discovered.connect(_on_poi_discovered)


func _notification(what: int) -> void:
	if _log == null:
		return
	if what == NOTIFICATION_PAUSED:
		_log.mark(&"pause")
	elif what == NOTIFICATION_UNPAUSED:
		_log.mark(&"resume")


func _on_value(key: StringName, value: int, event: StringName) -> void:
	_log.mark(event, "%s=%d" % [key, value])


func _on_phase_changed(phase: StringName) -> void:
	_log.mark(&"phase", String(phase))


func _on_poi_discovered(id: StringName) -> void:
	_log.mark(&"poi", String(id))
