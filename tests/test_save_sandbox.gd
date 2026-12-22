extends RefCounted
## Comprueba la raíz de guardado propia de cada prueba (F4, tarea 4.1.1).

const CAMPAIGN: StringName = &"test_root_campaign"
const SLOT: StringName = &"slot_a"


func test_each_test_gets_its_own_root() -> bool:
	var previous: String = SaveManagerService.save_root()
	var first: String = SaveSandbox.use("raiz_a")
	var ok: bool = SaveManagerService.save_root() == first
	var second: String = SaveSandbox.use("raiz_b")
	ok = ok and first != second and SaveManagerService.save_root() == second
	ok = ok and first.begins_with(SaveSandbox.BASE + "/")
	ok = ok and second.begins_with(SaveSandbox.BASE + "/")
	_restore(previous, ["raiz_a", "raiz_b"])
	return ok


func test_roots_do_not_share_slots() -> bool:
	var previous: String = SaveManagerService.save_root()
	var manager: SaveManagerService = SaveManagerService.new()
	SaveSandbox.use("raiz_a")
	var ok: bool = manager.save_slot(CAMPAIGN, SLOT, {"value": 1})
	SaveSandbox.use("raiz_b")
	ok = ok and not manager.has_slot(CAMPAIGN, SLOT)
	ok = ok and manager.save_slot(CAMPAIGN, SLOT, {"value": 2})
	SaveManagerService.set_save_root(SaveSandbox.path_for("raiz_a"))
	ok = ok and _value(manager.load_slot(CAMPAIGN, SLOT)) == 1
	SaveManagerService.set_save_root(SaveSandbox.path_for("raiz_b"))
	ok = ok and _value(manager.load_slot(CAMPAIGN, SLOT)) == 2
	manager.free()
	_restore(previous, ["raiz_a", "raiz_b"])
	return ok


func test_use_clears_what_a_previous_run_left() -> bool:
	var previous: String = SaveManagerService.save_root()
	var manager: SaveManagerService = SaveManagerService.new()
	SaveSandbox.use("raiz_a")
	var ok: bool = manager.save_slot(CAMPAIGN, SLOT, {"value": 1})
	ok = ok and manager.has_slot(CAMPAIGN, SLOT)
	SaveSandbox.use("raiz_a")
	ok = ok and not manager.has_slot(CAMPAIGN, SLOT)
	ok = ok and not DirAccess.dir_exists_absolute(SaveSandbox.path_for("raiz_a"))
	manager.free()
	_restore(previous, ["raiz_a"])
	return ok


func test_name_never_leaves_the_base() -> bool:
	var ok: bool = SaveSandbox.path_for("../../saves") == SaveSandbox.BASE.path_join("saves")
	ok = ok and SaveSandbox.path_for("..").begins_with(SaveSandbox.BASE + "/")
	ok = ok and SaveSandbox.path_for("").begins_with(SaveSandbox.BASE + "/")
	ok = ok and SaveSandbox.path_for("a/b") == SaveSandbox.BASE.path_join("b")
	return ok


func _value(data: Dictionary) -> int:
	var value: Variant = data.get("value", -1)
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var real: float = value
		return roundi(real)
	return -1


func _restore(previous: String, names: Array[String]) -> void:
	for test_name: String in names:
		SaveSandbox.clear(test_name)
	SaveManagerService.set_save_root(previous)
