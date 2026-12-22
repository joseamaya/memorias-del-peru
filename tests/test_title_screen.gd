extends RefCounted
## Comprueba la pantalla de título: textos traducidos, campaña válida y foco en
## Comenzar. El subtítulo no adelanta la noticia.

const SPOILERS: Array[String] = ["chanca", "heredero", "cusi yupanqui", "amenaza", "pachac"]


func test_title_screen() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var packed: PackedScene = load("res://core/ui/title_screen.tscn") as PackedScene
	if packed == null:
		return false
	var screen: TitleScreen = packed.instantiate() as TitleScreen
	if screen == null:
		return false
	tree.root.add_child(screen)
	var ok: bool = screen.get_campaign() != null
	ok = ok and screen.get_title_text() == "Memorias del Perú"
	var subtitle: String = screen.get_subtitle_text()
	ok = ok and not subtitle.is_empty() and not subtitle.begins_with("PCH_")
	for word: String in SPOILERS:
		ok = ok and not subtitle.to_lower().contains(word)
	var start: Button = screen.get_start_button()
	var cont: Button = screen.get_continue_button()
	var quit: Button = screen.get_quit_button()
	ok = ok and start != null and cont != null and quit != null
	ok = ok and start.text == tr("UI_START") and not start.text.begins_with("UI_")
	ok = ok and cont.text == tr("UI_CONTINUE") and not cont.text.begins_with("UI_")
	ok = ok and quit.text == tr("UI_QUIT") and not quit.text.begins_with("UI_")
	# Continuar y cargar solo se ofrecen si hay alguna partida de la campaña.
	var has_save: bool = SaveSlots.latest(screen.get_campaign().id) != &""
	ok = ok and cont.disabled != has_save
	var load_button: Button = screen.get_load_button()
	ok = ok and load_button != null and load_button.text == tr("UI_LOAD")
	ok = ok and not load_button.text.begins_with("UI_") and load_button.disabled != has_save
	# La lista de partidas sustituye a los botones y se puede volver.
	screen.show_slot_list(true)
	ok = ok and screen.get_slot_list().visible and not start.visible
	ok = ok and screen.get_slot_list().get_slot_button(&"manual_3") != null
	screen.show_slot_list(false)
	ok = ok and not screen.get_slot_list().visible and start.visible
	start.grab_focus()
	ok = ok and not start.disabled and start.has_focus()
	screen.free()
	return ok
