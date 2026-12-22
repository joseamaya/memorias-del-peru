extends RefCounted
## El panel de pausa debe ofrecer continuar, guardar, volver al título y salir.

const HUD_PATH: String = "res://core/ui/hud.tscn"


func test_pause_panel_has_menu() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var packed: PackedScene = load(HUD_PATH) as PackedScene
	if packed == null:
		return false
	var hud: PlayerHud = packed.instantiate() as PlayerHud
	if hud == null:
		return false
	tree.root.add_child(hud)
	var panel: Control = hud.pause_panel
	if panel == null:
		hud.free()
		return false
	var resume: Button = panel.get_node_or_null("PauseMenu/Resume") as Button
	var title: Button = panel.get_node_or_null("PauseMenu/Title") as Button
	var quit: Button = panel.get_node_or_null("PauseMenu/Quit") as Button
	var ok: bool = resume != null and title != null and quit != null
	ok = ok and not resume.text.begins_with("UI_")
	ok = ok and not title.text.begins_with("UI_")
	ok = ok and not quit.text.begins_with("UI_")
	hud.pause_panel.show_menu(true)
	ok = ok and panel.visible
	hud.pause_panel.show_menu(false)
	ok = ok and not panel.visible
	hud.free()
	return ok


## «Guardar» solo se ofrece si la escena sabe guardar, y avisa si no se puede.
func test_pause_save_follows_the_host() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load(HUD_PATH) as PackedScene
	var hud: PlayerHud = packed.instantiate() as PlayerHud
	tree.root.add_child(hud)
	var menu: PauseMenu = hud.pause_panel
	var save: Button = menu.get_node_or_null("PauseMenu/Save") as Button
	var ok: bool = save != null and not save.text.begins_with("UI_")
	menu.show_menu(true)
	ok = ok and not save.visible and not menu.request_save()
	var host: FakeHost = FakeHost.new()
	host.add_to_group(ManualSaveHost.GROUP)
	tree.root.add_child(host)
	menu.show_menu(true)
	ok = ok and save.visible
	host.reason = &"UI_SAVE_BLOCKED_COMBAT"
	ok = ok and not menu.request_save()
	ok = ok and menu.get_status_text() == menu.tr("UI_SAVE_BLOCKED_COMBAT")
	ok = ok and not menu.get_status_text().begins_with("UI_")
	host.reason = &""
	ok = ok and menu.request_save() and menu.get_slot_list().visible
	ok = ok and menu.get_slot_list().press(&"manual_1")
	ok = ok and host.saved == [&"manual_1"] and not menu.get_slot_list().visible
	ok = ok and menu.get_status_text() == menu.tr("UI_SAVED")
	host.free()
	hud.free()
	return ok


class FakeHost:
	extends ManualSaveHost
	var reason: StringName = &""
	var saved: Array[StringName] = []

	func get_save_campaign() -> StringName:
		return &"prueba_pausa"

	func get_save_block_reason() -> StringName:
		return reason

	func save_manual(slot: StringName) -> bool:
		saved.append(slot)
		return true
