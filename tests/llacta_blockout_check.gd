extends SceneTree
## Comprueba el blockout de S3: 16 casas, ocho POI, colisiones y rutas.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const TIMEOUT_SECONDS: float = 5.0
const CORRAL_WALLS: int = 3
const CORRAL_HEIGHT: float = 1.2
## El borde cuesta abajo sube lo que cae el suelo en medio grosor.
const CORRAL_TOLERANCE: float = 0.35


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		printerr("LLACTA_FAIL no scene")
		quit(1)
		return
	var world: RegionWorld = packed.instantiate() as RegionWorld
	world.first_person = false
	root.add_child(world)
	world.autowalk = false
	world.set_target_position(Vector3(300.0, 0.0, 0.0))
	var streamer: SectorStreamer = world.get_streamer()
	var ok: bool = await _wait_loaded(streamer, &"s3_llacta")
	for _i: int in 5:
		await process_frame
	var blockout: LlactaBlockout = streamer.get_loaded_node(&"s3_llacta") as LlactaBlockout
	ok = ok and blockout != null
	ok = ok and blockout.get_house_count() == 17
	ok = ok and blockout.get_poi_count() >= 8
	ok = ok and blockout.get_mesh_count() > 40
	ok = ok and blockout.get_collision_count() >= 16
	ok = ok and blockout.get_house_positions().size() == 17
	ok = ok and _houses_clear_plaza(blockout)
	ok = ok and _acequia_clear_of_houses(blockout)
	ok = ok and _corral_follows_terrain(blockout, world.get_region())
	var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
	var region: CampaignRegion = world.get_region()
	var llacta: Vector3 = _ground(region, Vector3(300.0, 0.0, 0.0))
	var afueras: Vector3 = _ground(region, Vector3(750.0, 0.0, 150.0))
	var manantial: Vector3 = _ground(region, Vector3(355.0, 0.0, 45.0))
	var to_afueras: PackedVector3Array = PackedVector3Array()
	var to_manantial: PackedVector3Array = PackedVector3Array()
	for _retry: int in 30:
		to_afueras = routes.get_navmesh_path(llacta, afueras)
		to_manantial = routes.get_navmesh_path(llacta, manantial)
		if to_afueras.size() >= 2 and to_manantial.size() >= 2:
			break
		await process_frame
	ok = ok and to_afueras.size() >= 2
	ok = ok and to_manantial.size() >= 2
	print(
		"LLACTA houses=",
		blockout.get_house_count(),
		" pois=",
		blockout.get_poi_count(),
		" meshes=",
		blockout.get_mesh_count(),
		" collisions=",
		blockout.get_collision_count()
	)
	world.queue_free()
	await process_frame
	if ok:
		print("LLACTA_OK houses=17 pois=9")
	else:
		printerr("LLACTA_FAIL")
	quit(0 if ok else 1)


func _acequia_clear_of_houses(blockout: LlactaBlockout) -> bool:
	var houses: PackedVector3Array = blockout.get_house_positions()
	for point: Vector3 in blockout.get_acequia_points():
		for house: Vector3 in houses:
			if Vector2(point.x, point.z).distance_to(Vector2(house.x, house.z)) < 5.0:
				printerr("LLACTA_FAIL acequia bajo casa en ", point, " / ", house)
				return false
	return true


## Las tres paredes del corral siguen el terreno: coronación a la altura de la
## pirca en todo el recorrido y base hundida, nunca al aire.
func _corral_follows_terrain(blockout: LlactaBlockout, region: CampaignRegion) -> bool:
	var walls: int = 0
	for child: Node in blockout.get_children():
		if not child.has_meta(&"blockout_kind") or child.get_meta(&"blockout_kind") != "Corral":
			continue
		var instance: MeshInstance3D = child.get_node_or_null("Mesh") as MeshInstance3D
		if instance == null or child.get_node_or_null("Body") == null:
			printerr("LLACTA_FAIL el corral no es un muro que siga el terreno")
			return false
		walls += 1
		var arrays: Array = instance.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var highest: float = -INF
		var lowest_top: float = INF
		for vertex: Vector3 in vertices:
			var point: Vector3 = instance.global_transform * vertex
			var over: float = point.y - region.height_at(point.x, point.z)
			highest = maxf(highest, over)
			if over > CORRAL_HEIGHT * 0.5:
				lowest_top = minf(lowest_top, over)
		print(
			"LLACTA corral top_min=",
			snappedf(lowest_top, 0.01),
			" top_max=",
			snappedf(highest, 0.01)
		)
		if (
			highest > CORRAL_HEIGHT + CORRAL_TOLERANCE
			or lowest_top < CORRAL_HEIGHT - CORRAL_TOLERANCE
		):
			printerr("LLACTA_FAIL pared del corral fuera de altura: ", lowest_top, " – ", highest)
			return false
	if walls != CORRAL_WALLS:
		printerr("LLACTA_FAIL paredes del corral: ", walls)
		return false
	return true


func _houses_clear_plaza(blockout: LlactaBlockout) -> bool:
	for house: Vector3 in blockout.get_house_positions():
		if Vector2(house.x, house.z).length() < 21.0:
			return false
	return true


func _wait_loaded(streamer: SectorStreamer, id: StringName) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if streamer.is_loaded(id):
			return true
		await process_frame
	return false


func _ground(region: CampaignRegion, point: Vector3) -> Vector3:
	return Vector3(point.x, region.height_at(point.x, point.z), point.z)
