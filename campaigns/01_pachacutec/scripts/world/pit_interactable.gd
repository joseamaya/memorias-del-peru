class_name PitInteractable
extends ChangeInteractable
## Foso de la defensa: se cava la víspera, tras el discurso y mientras quede luz.
##
## Sin luz se sigue pudiendo mirar: dice por qué no se cava, en vez de callar.

signal refused

const NO_LIGHT_KEY: StringName = &"PCH_M04_FOSO_SIN_LUZ"


func is_available() -> bool:
	return super() and EveNight.is_afternoon()


func interact(interactor: Node3D) -> void:
	if not EveNight.has_light():
		refused.emit()
		return
	super(interactor)


func get_interaction_text() -> String:
	return super() if EveNight.has_light() else tr(String(NO_LIGHT_KEY))
