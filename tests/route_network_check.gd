extends SceneTree
## Comprueba la red de rutas de F2.3: ocho rutas dibujadas, seis navmeshes de
## sector y rutas continuas entre la llacta, el Cusco y la frontera.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const TIMEOUT_SECONDS: float = 5.0
const LINKS: int = 5

const ARRIVE_TOLERANCE: float = 3.0
## Junto a las tiendas del campamento de Carmenca, fuera del antiguo límite de
## S2 (z = 300).
const CAMP_APPROACH: Vector3 = Vector3(787.0, 0.0, 322.0)
const CUSCO_ORIGIN: Vector3 = Vector3(1200.0, 0.0, 400.0)
const HOUSE_SAMPLE_STEP: float = 0.5
## Desvío admitido entre el navmesh y el suelo que se pisa. El horneado cada 6 m
## y las celdas de Recast dejan algo menos de 1 m en las laderas.
const NAVMESH_MAX_GAP: float = 1.2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		printerr("ROUTES_FAIL no scene")
		quit(1)
		return
	var world: RegionWorld = packed.instantiate() as RegionWorld
	world.first_person = false
	root.add_child(world)
	world.autowalk = false
	var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
	var region: CampaignRegion = world.get_region()
	var map: RID = world.get_world_3d().navigation_map
	var ok: bool = routes != null and region != null
	for _i: int in 10:
		await process_frame
	ok = ok and await _wait_map(map, 6)
	ok = ok and await _wait_links(routes)
	ok = ok and routes.get_route_count() == 8
	ok = ok and routes.get_mesh_count() == 8
	ok = ok and routes.get_region_count() == 6
	var main_route: CampaignRoute = routes.get_route(&"r1_camino_principal")
	var river_route: CampaignRoute = routes.get_route(&"r3_ruta_del_rio")
	var acequia: CampaignRoute = routes.get_route(&"r7_acequia_madre")
	ok = ok and main_route != null and main_route.surface == &"path"
	ok = ok and river_route != null and river_route.surface == &"path"
	ok = ok and acequia != null and acequia.surface == &"water"
	if main_route != null:
		ok = ok and _ends_at_cusco(main_route)
	if river_route != null:
		ok = ok and _ends_at_cusco(river_route)
	if acequia != null:
		ok = ok and not _ends_at_cusco(acequia)
	ok = ok and _check_ribbon_clearance(routes, region)
	ok = ok and _check_navmesh_height(routes, region)
	var llacta: Vector3 = _ground(region, Vector3(300.0, 0.0, 0.0))
	var cusco: Vector3 = _ground(region, Vector3(1200.0, 0.0, 400.0))
	var frontera: Vector3 = _ground(region, Vector3(-1650.0, 0.0, 0.0))
	var to_cusco: PackedVector3Array = PackedVector3Array()
	var to_frontera: PackedVector3Array = PackedVector3Array()
	for _retry: int in 30:
		to_cusco = routes.get_navmesh_path(llacta, cusco)
		to_frontera = routes.get_navmesh_path(llacta, frontera)
		if to_cusco.size() >= 2 and to_frontera.size() >= 2:
			break
		await process_frame
	ok = ok and to_cusco.size() >= 2 and _length(to_cusco) > 800.0
	ok = ok and to_frontera.size() >= 2 and _length(to_frontera) > 1800.0
	# Una ruta que no llega también tiene longitud: se exige que termine en el
	# destino. El enlace S5–S6 unía S6 consigo mismo y la frontera no se alcanzaba.
	ok = ok and _arrives(to_cusco, cusco, "llacta -> Cusco")
	ok = ok and _arrives(to_frontera, frontera, "llacta -> frontera")
	var to_far: PackedVector3Array = routes.get_navmesh_path(cusco, frontera)
	ok = ok and _arrives(to_far, frontera, "Cusco -> frontera")
	var afueras: Vector3 = _ground(region, Vector3(750.0, 0.0, 150.0))
	var camp: Vector3 = _ground(region, CAMP_APPROACH)
	var to_camp: PackedVector3Array = routes.get_navmesh_path(afueras, camp)
	ok = ok and _arrives(to_camp, camp, "afueras -> campamento")
	ok = ok and _avoids_houses(routes, region)
	print(
		"ROUTES routes=",
		routes.get_route_count(),
		" regions=",
		routes.get_region_count(),
		" bake_ms=",
		routes.get_bake_ms(),
		" path_cusco=",
		int(_length(to_cusco)),
		" path_frontera=",
		int(_length(to_frontera)),
		" path_far=",
		int(_length(to_far)),
		" path_camp=",
		int(_length(to_camp)),
		" polygons=",
		routes.get_polygon_total()
	)
	world.queue_free()
	await process_frame
	if ok:
		print("ROUTES_OK routes=8 regions=6")
	else:
		printerr("ROUTES_FAIL")
	quit(0 if ok else 1)


func _ends_at_cusco(route: CampaignRoute) -> bool:
	if route.points.is_empty():
		return false
	return route.points[route.points.size() - 1].distance_to(Vector3(1200.0, 0.0, 400.0)) < 10.0


## La cinta visual no puede flotar sobre el terreno. Se revisan los vértices
## de los ocho caminos, no solo el centro de la ruta: en una ladera transversal
## el borde cuesta abajo es el que delataba el fallo.
func _check_ribbon_clearance(routes: CampaignRoutes, region: CampaignRegion) -> bool:
	var terrain: Terrain3D = region.get_terrain()
	if terrain == null:
		return false
	var maximum: float = 0.0
	var count: int = 0
	for child: Node in routes.get_children():
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance == null or not mesh_instance.name.begins_with("Route_"):
			continue
		var array_mesh: ArrayMesh = mesh_instance.mesh as ArrayMesh
		if array_mesh == null or array_mesh.get_surface_count() == 0:
			return false
		var arrays: Array = array_mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in vertices:
			var world: Vector3 = mesh_instance.global_transform * vertex
			var terrain_y: float = terrain.data.get_surface_height(world)
			if is_nan(terrain_y):
				continue
			maximum = maxf(maximum, world.y - terrain_y)
			count += 1
	print("ROUTES ribbon_vertices=", count, " max_gap=", snappedf(maximum, 0.01))
	return count > 0 and maximum <= 0.30


## El navmesh se apoya en la superficie que se pisa. Horneado con el dato crudo
## de la heightmap quedaba hasta casi 3 m por encima o por debajo.
func _check_navmesh_height(routes: CampaignRoutes, region: CampaignRegion) -> bool:
	var terrain: Terrain3D = region.get_terrain()
	if terrain == null:
		return false
	var maximum: float = 0.0
	var count: int = 0
	for child: Node in routes.get_children():
		var sector: NavigationRegion3D = child as NavigationRegion3D
		if sector == null:
			continue
		for vertex: Vector3 in sector.navigation_mesh.get_vertices():
			var ground: float = terrain.data.get_surface_height(vertex)
			if is_nan(ground):
				continue
			maximum = maxf(maximum, absf(vertex.y - ground))
			count += 1
	print("ROUTES navmesh_vertices=", count, " max_gap=", snappedf(maximum, 0.01))
	if count == 0 or maximum > NAVMESH_MAX_GAP:
		printerr("ROUTES_FAIL el navmesh se separa del suelo")
		return false
	return true


func _wait_map(map: RID, regions: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if NavigationServer3D.map_is_active(map):
			if NavigationServer3D.map_get_regions(map).size() >= regions:
				return true
	return false


## Los enlaces se crean cuando todos los sectores están listos, y el mapa los
## incorpora unos fotogramas después.
func _wait_links(routes: CampaignRoutes) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if routes.get_link_count() == LINKS:
			for _i: int in 10:
				await physics_frame
			return true
	printerr("ROUTES_FAIL faltan enlaces: ", routes.get_link_count())
	return false


func _ground(region: CampaignRegion, point: Vector3) -> Vector3:
	return Vector3(point.x, region.height_at(point.x, point.z), point.z)


func _length(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, path.size()):
		total += path[index - 1].distance_to(path[index])
	return total


func _arrives(path: PackedVector3Array, target: Vector3, label: String) -> bool:
	if path.size() < 2:
		printerr("ROUTES_FAIL sin ruta ", label)
		return false
	var gap: float = path[path.size() - 1].distance_to(target)
	if gap > ARRIVE_TOLERANCE:
		printerr("ROUTES_FAIL ", label, " se queda a ", snappedf(gap, 0.1), " m")
		return false
	return true


## Cruza cada casa del Cusco de lado a lado: la ruta tiene que rodearla. Con el
## navmesh de solo terreno, la ruta era la recta que atraviesa la casa.
func _avoids_houses(routes: CampaignRoutes, region: CampaignRegion) -> bool:
	var checked: int = 0
	for footprint: PackedVector3Array in CuscoBlockout.house_footprints(CUSCO_ORIGIN):
		var center: Vector3 = (footprint[0] + footprint[2]) * 0.5
		var half: Vector3 = (footprint[2] - footprint[0]) * 0.5
		var rect: Rect2 = Rect2(
			Vector2(footprint[0].x, footprint[0].z), Vector2(half.x, half.z) * 2.0
		)
		var from: Vector3 = _ground(region, center + Vector3(-half.x - 4.0, 0.0, 0.0))
		var to: Vector3 = _ground(region, center + Vector3(half.x + 4.0, 0.0, 0.0))
		var path: PackedVector3Array = routes.get_navmesh_path(from, to)
		if not _arrives(path, to, "alrededor de una casa"):
			return false
		for index: int in range(1, path.size()):
			var a: Vector3 = path[index - 1]
			var b: Vector3 = path[index]
			var steps: int = maxi(ceili(a.distance_to(b) / HOUSE_SAMPLE_STEP), 1)
			for step: int in steps + 1:
				var point: Vector3 = a.lerp(b, float(step) / float(steps))
				if rect.has_point(Vector2(point.x, point.z)):
					printerr("ROUTES_FAIL la ruta cruza la casa en ", center)
					return false
		checked += 1
	print("ROUTES houses_avoided=", checked)
	return checked > 0
