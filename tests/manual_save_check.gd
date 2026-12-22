extends SceneTree
## Comprueba el guardado manual desde la pausa (F4 4.1.6).
##
## Guarda en una ranura manual a media tarde y fuera de casa, comprueba que la
## pausa lo rechaza con aviso durante la batalla, y levanta el mundo otra vez
## desde la ranura manual y desde una partida con el formato anterior.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const SETTLE_FRAMES: int = 600
const POSITION_TOLERANCE: float = 1.5
const SAVE_DAY: int = 2
const SAVE_MINUTE: int = 900
const OLD_DAY: int = 1
const OLD_MINUTE: int = 600
## Un punto del arrabal y otro de la llacta, lejos de la casa del jugador.
const ARRABAL_POINT: Vector2 = Vector2(1085.0, 300.0)
const LLACTA_POINT: Vector2 = Vector2(320.0, 20.0)

var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("manual_save_check")
	var manager: SaveManagerService = SaveManagerService.instance()
	var clock: WorldClockService = WorldClockService.instance()
	var world_state: WorldStateService = WorldStateService.instance()
	var campaign_state: CampaignStateService = CampaignStateService.instance()
	world_state.clear()
	campaign_state.clear()
	clock.set_paused(true)
	clock.set_time(SAVE_DAY, float(SAVE_MINUTE))

	var world: RegionWorld = _spawn()
	_expect(await _wait_population(world), "la población no se construyó")
	var player: PlayerFPS = world.get_player()
	var session: CampaignSession = world.get_session()
	var menu: PauseMenu = world.get_player_hud().pause_panel
	var region: CampaignRegion = world.get_region()
	var spot: Vector3 = _ground(region, ARRABAL_POINT)
	world.place_player(spot, 0.7)
	await physics_frame
	world_state.set_flag(&"mision_principal", 2)
	campaign_state.set_data(&"inventario", ["honda", "porra"])

	# Ranuras no válidas: solo se guarda en las tres manuales.
	_expect(not session.save_manual(SaveManagerService.AUTO_SLOT), "guardó en la automática")
	_expect(not session.save_manual(&"manual_9"), "guardó en una ranura inexistente")

	# La pausa ofrece guardar y abre las tres ranuras manuales.
	menu.show_menu(true)
	_expect(menu.request_save(), "la pausa no abrió las ranuras")
	var list: SaveSlotList = menu.get_slot_list()
	_expect(list.visible, "la lista de ranuras no se ve")
	for slot: StringName in SaveSlots.MANUAL:
		_expect(list.get_slot_button(slot) != null, "falta el botón de %s" % slot)
	_expect(list.get_slot_button(SaveManagerService.AUTO_SLOT) == null, "ofrece la automática")
	_expect(list.press(&"manual_2"), "la ranura vacía no se guardó a la primera")
	_expect(menu.get_status_text() == tr("UI_SAVED"), "sin aviso de guardado")
	_expect(manager.has_slot(CAMPAIGN, &"manual_2"), "no existe manual_2")
	var info: Dictionary = SaveSlots.summary(CAMPAIGN, &"manual_2")
	var info_day: int = info.get("day", 0)
	var info_minute: int = info.get("minute", 0)
	_expect(info_day == SAVE_DAY, "día del resumen")
	_expect(info_minute == SAVE_MINUTE, "hora del resumen")
	var place: String = info.get("place", "")
	_expect(not place.is_empty(), "el resumen no tiene lugar")

	# Pisar una ranura ocupada pide una segunda pulsación.
	_expect(menu.request_save(), "la pausa no volvió a abrir las ranuras")
	_expect(not list.press(&"manual_2"), "pisó la ranura sin confirmar")
	_expect(list.get_slot_button(&"manual_2").text == tr("UI_SLOT_OVERWRITE"), "sin confirmación")
	_expect(list.press(&"manual_2"), "la segunda pulsación no guardó")

	# Dentro de una casa se guarda la puerta, no el bolsillo bajo el terreno.
	var blockout: CuscoBlockout = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
	var door: InteriorDoor = _home_door(blockout)
	if door != null:
		player.global_position = door.global_position + Vector3(0.0, 1.0, 2.4)
		await physics_frame
		var outside: Vector3 = player.global_position
		_expect(world.get_interiors().enter(door), "no se pudo entrar en la casa")
		_expect(session.save_manual(&"manual_1"), "no guardó dentro de la casa")
		var inside: Vector3 = _saved_position(manager, &"manual_1")
		_expect(inside.distance_to(outside) <= 0.1, "guardó el interior y no la puerta")
		world.get_interiors().exit()
	else:
		_expect(false, "sin puerta de la casa del jugador")

	# En batalla la pausa lo rechaza y lo dice.
	session.get_battle().force_start()
	_expect(session.get_battle().is_active(), "la batalla no arrancó")
	menu.show_menu(true)
	_expect(not menu.request_save(), "la pausa abrió las ranuras en batalla")
	_expect(not list.visible, "la lista se ve en batalla")
	_expect(menu.get_status_text() == tr("UI_SAVE_BLOCKED_COMBAT"), "sin aviso de combate")
	_expect(not session.save_manual(&"manual_3"), "guardó en batalla")
	_expect(not manager.has_slot(CAMPAIGN, &"manual_3"), "existe manual_3")
	menu.show_menu(false)

	# Partida con el formato anterior: sin `place`, en la ranura automática.
	var old_spot: Vector3 = _ground(region, LLACTA_POINT)
	_write_old_save(manager, old_spot)
	world.queue_free()
	await process_frame

	# Cierre del juego y carga de la ranura manual.
	world_state.clear()
	campaign_state.clear()
	clock.set_time(5, 100.0)
	_expect(manager.request_load(CAMPAIGN, &"manual_2"), "no se pudo pedir manual_2")
	var world2: RegionWorld = _spawn()
	_expect(await _wait_population(world2), "la población 2 no se construyó")
	var session2: CampaignSession = world2.get_session()
	_expect(session2.is_restored(), "manual_2 no se restauró")
	_expect(clock.get_day() == SAVE_DAY, "día tras cargar")
	_expect(clock.get_minute_of_day() == SAVE_MINUTE, "hora tras cargar")
	_expect(world_state.get_flag(&"mision_principal") == 2, "bandera tras cargar")
	_expect(campaign_state.get_data(&"inventario") is Array, "inventario tras cargar")
	var gap: float = world2.get_player().global_position.distance_to(spot)
	_expect(gap <= POSITION_TOLERANCE, "posición tras cargar (%.2f m)" % gap)
	# La pantalla de carga dice lugar, día y hora.
	var detail: String = session2.get_overlay().get_detail_text()
	_expect(detail.contains(place), "la pantalla de carga no dice el lugar")
	_expect(detail.contains(SleepOverlay.format_minute(SAVE_MINUTE)), "ni la hora")
	world2.queue_free()
	await process_frame

	# La partida antigua sigue cargando.
	world_state.clear()
	campaign_state.clear()
	clock.set_time(5, 100.0)
	var old_place: String = SaveSlots.summary(CAMPAIGN, SaveManagerService.AUTO_SLOT).get(
		"place", "x"
	)
	_expect(old_place.is_empty(), "la partida antigua tiene lugar")
	_expect(manager.request_load(CAMPAIGN, SaveManagerService.AUTO_SLOT), "no se pidió la antigua")
	var world3: RegionWorld = _spawn()
	_expect(await _wait_population(world3), "la población 3 no se construyó")
	_expect(world3.get_session().is_restored(), "la partida antigua no se restauró")
	_expect(clock.get_day() == OLD_DAY, "día de la partida antigua")
	_expect(clock.get_minute_of_day() == OLD_MINUTE, "hora de la partida antigua")
	_expect(world_state.get_flag(&"mision_principal") == 1, "bandera de la partida antigua")
	var old_gap: float = world3.get_player().global_position.distance_to(old_spot)
	_expect(old_gap <= POSITION_TOLERANCE, "posición de la partida antigua")

	print(
		"MANUAL_SAVE place=",
		place,
		" gap=",
		snappedf(gap, 0.01),
		" old_gap=",
		snappedf(old_gap, 0.01),
		" failures=",
		_failures.size()
	)
	world3.queue_free()
	world_state.clear()
	campaign_state.clear()
	clock.set_paused(false)
	clock.set_time(1, 480.0)
	SaveSandbox.clear("manual_save_check")
	await process_frame
	await process_frame
	if _failures.is_empty():
		print("MANUAL_SAVE_OK")
	else:
		for failure: String in _failures:
			printerr("MANUAL_SAVE_FAIL ", failure)
	quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


## Escribe lo que guardaba el juego antes de las ranuras manuales.
func _write_old_save(manager: SaveManagerService, spot: Vector3) -> void:
	var old_world: WorldStateService = WorldStateService.new()
	old_world.set_flag(&"mision_principal", 1)
	var old_clock: WorldClockService = WorldClockService.new()
	old_clock.set_time(OLD_DAY, float(OLD_MINUTE))
	var payload: Dictionary = {
		"position": [spot.x, spot.y, spot.z],
		"yaw": 0.0,
		"campaign": {},
		"npcs": {},
	}
	var written: bool = manager.save_world(
		CAMPAIGN, SaveManagerService.AUTO_SLOT, old_world, old_clock, payload
	)
	_expect(written, "no se escribió la partida antigua")
	old_world.free()
	old_clock.free()


func _saved_position(manager: SaveManagerService, slot: StringName) -> Vector3:
	var data: Dictionary = manager.load_slot(CAMPAIGN, slot)
	var player_value: Variant = data.get("player", {})
	if not (player_value is Dictionary):
		return Vector3.INF
	var player: Dictionary = player_value
	var value: Variant = player.get("position", [])
	if not (value is Array):
		return Vector3.INF
	var points: Array = value
	if points.size() != 3:
		return Vector3.INF
	var x: float = points[0]
	var y: float = points[1]
	var z: float = points[2]
	return Vector3(x, y, z)


func _ground(region: CampaignRegion, point: Vector2) -> Vector3:
	return Vector3(point.x, region.height_at(point.x, point.y) + 0.2, point.y)


func _spawn() -> RegionWorld:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var world: RegionWorld = packed.instantiate() as RegionWorld
	root.add_child(world)
	return world


func _wait_population(world: RegionWorld) -> bool:
	if world == null:
		return false
	for _i: int in SETTLE_FRAMES:
		await process_frame
		var population: CityPopulation = world.get_population()
		if population != null and population.is_built():
			return true
	return false


func _home_door(blockout: CuscoBlockout) -> InteriorDoor:
	if blockout == null:
		return null
	for door: InteriorDoor in blockout.get_interior_doors():
		if door.player_home:
			return door
	return null
