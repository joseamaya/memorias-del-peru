extends RefCounted
## El agua frena según lo que cubre, y en seco no cambia nada.


func test_dry_feet_change_nothing() -> bool:
	var wading: PlayerWading = PlayerWading.new()
	var ok: bool = true
	for depth: float in [-400.0, -0.2, 0.0, PlayerWading.SHALLOW]:
		wading.set_depth(depth)
		ok = ok and not wading.is_wet()
		ok = ok and is_equal_approx(wading.speed_factor(), 1.0)
		ok = ok and is_equal_approx(wading.jump_factor(), 1.0)
		ok = ok and wading.surface_over(&"stone") == &"stone"
	return ok


func test_deep_water_slows_and_sounds() -> bool:
	var wading: PlayerWading = PlayerWading.new()
	wading.set_depth(0.12)
	var halfway: float = wading.speed_factor()
	wading.set_depth(0.4)
	var ok: bool = wading.is_wet() and wading.surface_over(&"stone") == PlayerWading.SURFACE
	ok = ok and is_equal_approx(wading.speed_factor(), PlayerWading.SPEED_FACTOR)
	ok = ok and is_equal_approx(wading.jump_factor(), PlayerWading.JUMP_FACTOR)
	return ok and halfway < 1.0 and halfway > PlayerWading.SPEED_FACTOR
