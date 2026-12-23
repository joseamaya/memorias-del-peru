extends SceneTree
## Comprueba los tres interiores transitables: entrar desde la puerta, sala
## instanciada fuera del terreno y vuelta exacta a la puerta.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 240
const EXPECTED_DOORS: int = 4
const MIN_ROOM_MODELS: int = 1
const MIN_ROOM_MESHES: int = 8
const MAX_RETURN_DISTANCE: float = 2.0
## El lecho es un poyo bajo, no una cama con patas (PCH-041).
const MAX_SLEEP_HEIGHT: float = 0.6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		printerr("INTERIORS_FAIL no scene")
		quit(1)
		return
	var world: RegionWorld = packed.instantiate() as RegionWorld
	root.add_child(world)
	var streamer: SectorStreamer = world.get_streamer()
	var blockout: CuscoBlockout = null
	for _i: int in SETTLE_FRAMES:
		await process_frame
		blockout = streamer.get_loaded_node(&"s1_cusco") as CuscoBlockout
		if blockout != null:
			break
	var controller: InteriorController = world.get_interiors()
	var player: PlayerFPS = world.get_player()
	var ok: bool = blockout != null and controller != null and player != null
	if not ok:
		printerr("INTERIORS_FAIL sin Cusco, controlador o jugador")
		world.queue_free()
		await process_frame
		quit(1)
		return
	var doors: Array[InteriorDoor] = blockout.get_interior_doors()
	ok = ok and doors.size() == EXPECTED_DOORS
	# El modo de revisión oculta las etiquetas de POI, no las de interacción:
	# las puertas deben conservar sus leyendas visibles.
	for door: InteriorDoor in doors:
		for label: Node in door.find_children("*", "Label3D", false, false):
			ok = ok and (label as Label3D).is_visible_in_tree()
	var visited: Array[StringName] = []
	var room_meshes: int = 0
	var dressed: bool = true
	for door: InteriorDoor in doors:
		await physics_frame
		var before: Vector3 = door.global_position + Vector3(0.0, 1.0, 2.4)
		player.global_position = before
		ok = ok and controller.enter(door)
		var room: InteriorRoom = controller.get_room()
		ok = ok and controller.is_inside() and room != null
		ok = ok and room.get_mesh_count() >= MIN_ROOM_MESHES
		ok = ok and player.global_position.y < before.y - 100.0
		if room != null:
			visited.append(room.dressing)
			room_meshes = maxi(room_meshes, room.get_mesh_count())
			# Solo la casa del jugador tiene lecho utilizable para dormir.
			var spots: Array[Node] = room.find_children("*", "SleepSpotInteractable", true, false)
			var expected_spots: int = 1 if door.player_home else 0
			ok = ok and spots.size() == expected_spots
			if not spots.is_empty():
				var spot: SleepSpotInteractable = spots[0] as SleepSpotInteractable
				ok = ok and spot.get_collider_size().y <= MAX_SLEEP_HEIGHT
				ok = ok and not spot.get_interaction_text().begins_with("UI_")
				ok = ok and _is_model(spot.highlight_target as MeshInstance3D)
			dressed = dressed and _is_dressed(room)
		ok = ok and controller.exit()
		ok = ok and not controller.is_inside()
		ok = ok and player.global_position.distance_to(before) <= MAX_RETURN_DISTANCE
	# La puerta de la casa del jugador se distingue sin cambiar la acción.
	ok = ok and doors[0].player_home and doors[0].get_caption_text() != ""
	ok = ok and not doors[1].player_home and doors[1].get_caption_text().is_empty()
	ok = ok and not doors[2].player_home and doors[2].get_caption_text().is_empty()
	ok = ok and dressed
	ok = ok and visited.size() == EXPECTED_DOORS
	ok = ok and visited[0] == &"home" and visited[1] == &"authority"
	ok = ok and visited[2] == &"workshop" and visited[3] == &"home"
	print(
		"INTERIORS doors=",
		doors.size(),
		" visited=",
		visited,
		" room_meshes=",
		room_meshes,
		" dressed=",
		dressed
	)
	world.queue_free()
	await process_frame
	if ok:
		print("INTERIORS_OK")
	else:
		printerr("INTERIORS_FAIL")
	quit(0 if ok else 1)


## La sala se ve con sus modelos: ninguna caja de maqueta queda a la vista.
func _is_dressed(room: InteriorRoom) -> bool:
	var models: int = 0
	for node: Node in room.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null or not mesh.visible:
			continue
		if mesh.mesh is BoxMesh:
			return false
		if _is_model(mesh):
			models += 1
	return models >= MIN_ROOM_MODELS


func _is_model(mesh: MeshInstance3D) -> bool:
	return mesh != null and mesh.visible and mesh.mesh is ArrayMesh
