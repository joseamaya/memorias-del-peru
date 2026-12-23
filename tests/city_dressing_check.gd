extends SceneTree
## La ciudad se viste por partes al llegar de lejos y de golpe si el jugador ya
## está en ella; en los dos casos queda igual.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const FAR: Vector3 = Vector3(-1650.0, 0.0, 0.0)
const APPROACH: Vector3 = Vector3(500.0, 0.0, 110.0)
const CITY: Vector3 = Vector3(1200.0, 0.0, 400.0)
const WAIT_FRAMES: int = 1500
## En pantalla el peor fotograma medido es de 29 ms. Aquí el margen es amplio: el
## equipo de la CI es más lento y va cargado.
const MAX_FRAME_MS: float = 250.0

var _world: RegionWorld = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("city_dressing_check")
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	_world.first_person = false
	root.add_child(_world)
	_world.autowalk = false
	_world.set_target_position(FAR)
	var ok: bool = await _wait_city(false)
	_world.set_target_position(APPROACH)
	ok = ok and await _wait_city(true)
	var queue: DressingQueue = _queue()
	if ok and queue.is_finished():
		printerr("DRESSING_FAIL de lejos se monta de golpe")
		ok = false
	var frames: int = 0
	var worst: float = 0.0
	while ok and not queue.is_finished() and frames < WAIT_FRAMES:
		var start: int = Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, float(Time.get_ticks_usec() - start) / 1000.0)
		frames += 1
	if ok and (not queue.is_finished() or worst > MAX_FRAME_MS):
		printerr("DRESSING_FAIL fotogramas=", frames, " peor_ms=", snappedf(worst, 0.1))
		ok = false
	var spread: int = _piece_count()
	_world.set_target_position(FAR)
	ok = ok and await _wait_city(false)
	# A su altura real: con la cota 0 no se veía que la distancia la incluía.
	var ground: float = _world.get_region().height_at(CITY.x, CITY.z)
	_world.set_target_position(CITY + Vector3.UP * ground)
	ok = ok and await _wait_city(true)
	if ok and not _queue().is_finished():
		printerr("DRESSING_FAIL con el jugador en la ciudad queda a medio vestir")
		ok = false
	if ok and _piece_count() != spread:
		printerr("DRESSING_FAIL piezas distintas: ", spread, " y ", _piece_count())
		ok = false
	_world.queue_free()
	await process_frame
	if ok:
		print("DRESSING_OK fotogramas=", frames, " peor_ms=", snappedf(worst, 0.1), " n=", spread)
	quit(0 if ok else 1)


func _wait_city(loaded: bool) -> bool:
	for _i: int in WAIT_FRAMES:
		await process_frame
		if _world.get_streamer().is_loaded(&"s1_cusco") == loaded:
			return true
	printerr("DRESSING_FAIL la ciudad no llega a cargada=", loaded)
	return false


func _city() -> Node3D:
	return _world.get_streamer().get_loaded_node(&"s1_cusco")


func _queue() -> DressingQueue:
	return _city().get_node("Dressing") as DressingQueue


## Solo lo que viste la ciudad: vecinos y encargos dependen de la hora.
func _piece_count() -> int:
	var count: int = 0
	for child: Node in _city().get_children():
		if child is ArrabalArt or child is NeighborhoodArt or child.name.begins_with("Batch_"):
			count += child.find_children("*", "", true, false).size() + 1
	return count
