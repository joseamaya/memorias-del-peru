extends RefCounted
## Ranuras de guardado: identificadores, resumen y partida más reciente.

const CAMPAIGN: StringName = &"prueba_ranuras"


func test_slot_ids_are_stable() -> bool:
	var all: Array[StringName] = SaveSlots.all()
	var ok: bool = all == [&"auto", &"manual_1", &"manual_2", &"manual_3"]
	ok = ok and SaveSlots.is_manual(&"manual_3") and not SaveSlots.is_manual(&"auto")
	ok = ok and SaveSlots.manual_number(&"manual_2") == 2
	ok = ok and SaveSlots.manual_number(&"auto") == 0
	return ok


func test_summary_reads_place_day_and_minute() -> bool:
	SaveSandbox.use("test_save_slots")
	var manager: SaveManagerService = SaveManagerService.instance()
	var ok: bool = SaveSlots.summary(CAMPAIGN, &"manual_1").is_empty()
	ok = ok and _write(manager, &"manual_1", 3, 450, "Casa de la familia")
	var info: Dictionary = SaveSlots.summary(CAMPAIGN, &"manual_1")
	var day: int = info.get("day", 0)
	var minute: int = info.get("minute", 0)
	var place: String = info.get("place", "")
	ok = ok and day == 3 and minute == 450 and place == "Casa de la familia"
	SaveSandbox.use("run_tests")
	return ok


## Una partida anterior a las ranuras manuales no guardaba el lugar.
func test_summary_accepts_a_save_without_place() -> bool:
	SaveSandbox.use("test_save_slots")
	var manager: SaveManagerService = SaveManagerService.instance()
	var payload: Dictionary = {"clock": {"day": 2, "minute": 480}, "player": {"yaw": 0.0}}
	var ok: bool = manager.save_slot(CAMPAIGN, &"auto", payload)
	var info: Dictionary = SaveSlots.summary(CAMPAIGN, &"auto")
	var day: int = info.get("day", 0)
	var place: String = info.get("place", "x")
	ok = ok and day == 2 and place.is_empty()
	SaveSandbox.use("run_tests")
	return ok


func test_latest_is_the_most_recently_written() -> bool:
	SaveSandbox.use("test_save_slots")
	var manager: SaveManagerService = SaveManagerService.instance()
	var ok: bool = SaveSlots.latest(CAMPAIGN) == &""
	ok = ok and _write(manager, &"auto", 1, 480, "")
	ok = ok and _write(manager, &"manual_3", 2, 600, "")
	# `saved_at` tiene resolución de segundos: se fija a mano para ordenar.
	ok = ok and _stamp(manager, &"auto", "2026-01-01T10:00:00")
	ok = ok and _stamp(manager, &"manual_3", "2026-01-02T10:00:00")
	ok = ok and SaveSlots.latest(CAMPAIGN) == &"manual_3"
	ok = ok and _stamp(manager, &"auto", "2026-01-03T10:00:00")
	ok = ok and SaveSlots.latest(CAMPAIGN) == &"auto"
	SaveSandbox.use("run_tests")
	return ok


func test_slot_list_describes_and_confirms_overwrite() -> bool:
	SaveSandbox.use("test_save_slots")
	var manager: SaveManagerService = SaveManagerService.instance()
	var ok: bool = _write(manager, &"manual_1", 3, 450, "Casa de la familia")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var list: SaveSlotList = SaveSlotList.new()
	tree.root.add_child(list)
	var chosen: Array[StringName] = []
	list.slot_chosen.connect(func(slot: StringName) -> void: chosen.append(slot))
	list.setup(CAMPAIGN, SaveSlotList.Mode.SAVE)
	var text: String = list.get_slot_button(&"manual_1").text
	ok = ok and text.contains("Casa de la familia") and text.contains("07:30")
	ok = ok and not text.contains("UI_")
	ok = ok and list.get_slot_button(&"auto") == null
	# Ocupada: dos pulsaciones. Vacía: una.
	ok = ok and not list.press(&"manual_1") and chosen.is_empty()
	ok = ok and list.press(&"manual_1") and chosen == [&"manual_1"]
	ok = ok and list.press(&"manual_2") and chosen.size() == 2
	# Al cargar se listan las cuatro y las vacías no se pueden pulsar.
	list.setup(CAMPAIGN, SaveSlotList.Mode.LOAD)
	ok = ok and list.get_slot_button(&"auto") != null
	ok = ok and list.get_slot_button(&"auto").disabled
	ok = ok and not list.get_slot_button(&"manual_1").disabled
	ok = ok and not list.press(&"auto") and list.press(&"manual_1")
	list.free()
	SaveSandbox.use("run_tests")
	return ok


func _write(
	manager: SaveManagerService, slot: StringName, day: int, minute: int, place: String
) -> bool:
	var payload: Dictionary = {"clock": {"day": day, "minute": minute}, "player": {"place": place}}
	return manager.save_slot(CAMPAIGN, slot, payload)


func _stamp(manager: SaveManagerService, slot: StringName, stamp: String) -> bool:
	var path: String = manager.slot_path(CAMPAIGN, slot)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	data["saved_at"] = stamp
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true
