class_name MissionSaveMigration
extends RefCounted
## Convierte las partidas guardadas cuando cambia el reparto de misiones.
##
## Versión 2 (F4 4.2.3): `m01` tenía tres etapas —arrabal, partida y Carmenca— y
## ahora son tres misiones: `m01`, `m03` y `m04`. `m02` se añadirá entre medias;
## quien ya la pasó la tendrá por hecha.


## Lleva [param data] a la versión [param to_version]. Lo llama
## [SaveManagerService] una vez por versión, en orden.
static func migrate(data: Dictionary, to_version: int) -> Dictionary:
	if to_version != 2:
		return data
	var world: Variant = data.get("world", null)
	if not (world is Dictionary):
		return data
	var flags_value: Variant = _as_dict(world).get("flags", null)
	if flags_value is Dictionary:
		_split_first_mission(_as_dict(flags_value))
	return data


static func _split_first_mission(flags: Dictionary) -> void:
	var stage: int = JsonValue.to_int(flags.get("m01_etapa", 0))
	if stage < 2:
		return
	flags["m01_etapa"] = 1
	flags["m01_fin"] = 1
	flags["m03_etapa"] = 1
	if stage < 3:
		return
	flags["m03_fin"] = 1
	flags["m04_etapa"] = 1
	if JsonValue.to_int(flags.get("m01_victoria", 0)) != 0:
		flags["m04_fin"] = 1


# El origen es JSON; la comprobación `is Dictionary` se hace antes de llamar.
static func _as_dict(value: Variant) -> Dictionary:
	@warning_ignore("unsafe_cast")
	return value as Dictionary
