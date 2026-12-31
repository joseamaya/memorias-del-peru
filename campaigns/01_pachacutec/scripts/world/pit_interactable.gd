class_name PitInteractable
extends ChangeInteractable
## Foso de la defensa: se cava la víspera, tras el discurso y mientras quede luz.
## Después de Carmenca, uno hundido se puede volver a tapar de día.
##
## Sin luz se sigue pudiendo mirar: dice por qué no se cava, en vez de callar.

signal refused
signal repaired

const NO_LIGHT_KEY: StringName = &"PCH_M04_FOSO_SIN_LUZ"
const REPAIR_KEY: StringName = &"PCH_S02_FOSO_TAPAR"
const DAWN_MINUTE: int = 6 * 60


func is_available() -> bool:
	return _is_sunk() or (super() and EveNight.is_afternoon())


func interact(interactor: Node3D) -> void:
	if not _has_light():
		refused.emit()
		return
	if _is_sunk():
		WorldStateService.instance().set_change(change_id, DefenseWorks.REPAIRED)
		repaired.emit()
		return
	super(interactor)


func get_interaction_text() -> String:
	if not _has_light():
		return tr(String(NO_LIGHT_KEY))
	return tr(String(REPAIR_KEY)) if _is_sunk() else super()


## La víspera, la luz son los fosos que quedan por hacer; después, la hora.
func _has_light() -> bool:
	if not _is_sunk():
		return EveNight.has_light()
	var minute: int = WorldClockService.instance().get_minute_of_day()
	return minute >= DAWN_MINUTE and minute < EveNight.DUSK_MINUTE


func _is_sunk() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	return Aftermath.has_begun() and state.get_change(change_id) == DefenseWorks.SUNK
