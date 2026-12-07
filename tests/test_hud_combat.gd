extends RefCounted
## Comprueba la viñeta de salud y la munición en el HUD.

const HUD: String = "res://core/ui/hud.tscn"


func test_hud_vignette_and_ammo() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var packed: PackedScene = load(HUD) as PackedScene
	if packed == null:
		return false
	var hud: PlayerHud = packed.instantiate() as PlayerHud
	if hud == null:
		return false
	tree.root.add_child(hud)
	hud.call("_set_vignette", 0.6)
	var ok: bool = is_equal_approx(hud.vignette_strength(), 0.6)
	hud.set_ammo(7, true)
	ok = ok and hud.is_ammo_visible()
	hud.set_ammo(7, false)
	ok = ok and not hud.is_ammo_visible()
	hud.free()
	return ok


func test_health_vignette_draws_under_hud_text() -> bool:
	# La viñeta de herido no debe teñir el texto: se dibuja antes que el estado,
	# los subtítulos, el aliento y los paneles de pausa y final.
	var packed: PackedScene = load(HUD) as PackedScene
	if packed == null:
		return false
	var hud: Control = packed.instantiate() as Control
	if hud == null:
		return false
	var vignette: int = hud.get_node("HealthVignette").get_index()
	var ok: bool = true
	for path: String in [
		"StatusLabel", "SubtitleLabel", "StaminaLabel", "HealthLabel", "PausePanel", "EndPanel"
	]:
		ok = ok and vignette < hud.get_node(path).get_index()
	hud.free()
	return ok
