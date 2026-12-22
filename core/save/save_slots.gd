class_name SaveSlots
extends RefCounted
## Ranuras de guardado de una campaña: la automática y tres manuales.
##
## Los identificadores son estables y forman parte del contrato del guardado.
## El resumen de una ranura sale de la propia partida: día y minuto del reloj y,
## si la campaña lo guardó, el lugar. Una partida anterior a las ranuras
## manuales no tiene lugar y se lista igual.

const MANUAL: Array[StringName] = [&"manual_1", &"manual_2", &"manual_3"]


## Todas las ranuras, con la automática primero.
static func all() -> Array[StringName]:
	var result: Array[StringName] = [SaveManagerService.AUTO_SLOT]
	result.append_array(MANUAL)
	return result


static func is_manual(slot: StringName) -> bool:
	return MANUAL.has(slot)


## Número visible de una ranura manual (1–3), o 0 si no lo es.
static func manual_number(slot: StringName) -> int:
	return MANUAL.find(slot) + 1


## Resumen de una ranura: `day`, `minute`, `place` y `saved_at`. Devuelve `{}`
## si la ranura no existe o no se puede leer.
static func summary(campaign: StringName, slot: StringName) -> Dictionary:
	var manager: SaveManagerService = SaveManagerService.instance()
	if manager == null or not manager.has_slot(campaign, slot):
		return {}
	var data: Dictionary = manager.load_slot(campaign, slot)
	if data.is_empty():
		return {}
	var clock: Dictionary = _as_dict(data.get("clock", {}))
	var player: Dictionary = _as_dict(data.get("player", {}))
	return {
		"day": _to_int(clock.get("day", 1)),
		"minute": _to_int(clock.get("minute", 0)),
		"place": str(player.get("place", "")),
		"saved_at": str(data.get("saved_at", "")),
	}


## Ranura guardada más recientemente, o `&""` si no hay ninguna.
static func latest(campaign: StringName) -> StringName:
	var best: StringName = &""
	var best_stamp: String = ""
	for slot: StringName in all():
		var info: Dictionary = summary(campaign, slot)
		if info.is_empty():
			continue
		var stamp: String = str(info.get("saved_at", ""))
		# `saved_at` es una fecha ISO en UTC: el orden alfabético es el temporal.
		if best == &"" or stamp > best_stamp:
			best = slot
			best_stamp = stamp
	return best


static func _to_int(value: Variant) -> int:
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var number: float = value
		return int(number)
	return 0


static func _as_dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var result: Dictionary = value
		return result
	return {}
