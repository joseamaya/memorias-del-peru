extends SceneTree
## Acequia del Cusco: ningún vecino la cruza por el agua. Se piden las rutas
## entre todas las anclas de la ciudad; todas llegan y pasan por las losas.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const WAIT_FRAMES: int = 900
const SAMPLE: float = 0.2
## Medio ancho del agua.
const WATER_HALF: float = 0.45
const ARRIVAL: float = 2.5

var _origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("canal_check")
	WorldStateService.instance().clear()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	var routes: CampaignRoutes = world.get_node("Routes") as CampaignRoutes
	for _i: int in WAIT_FRAMES:
		await physics_frame
		if routes.get_link_count() > 0:
			break
	var anchors: Array[Vector2] = []
	anchors.assign((load(POPULATION) as PopulationDefinition).anchors.values())
	var gates: Array[Vector2] = CuscoCanal.crossings()
	var paths: int = 0
	var wet: int = 0
	var lost: int = 0
	var crossed: int = 0
	for from: Vector2 in anchors:
		for to: Vector2 in anchors:
			if from == to:
				continue
			paths += 1
			var path: PackedVector3Array = routes.get_navmesh_path(_at(world, from), _at(world, to))
			if path.is_empty() or _flat(path[path.size() - 1]).distance_to(to) > ARRIVAL:
				lost += 1
			elif _is_wet(path, gates):
				wet += 1
			if (from.y < 33.0) != (to.y < 33.0):
				crossed += 1
	print(
		(
			"CANAL rutas=%d cruzan=%d por_el_agua=%d sin_llegar=%d pasos=%d"
			% [paths, crossed, wet, lost, gates.size()]
		)
	)
	var ok: bool = crossed > 0 and wet == 0 and lost == 0
	print("CANAL_OK" if ok else "CANAL_FAIL")
	world.queue_free()
	await process_frame
	quit(0 if ok else 1)


func _is_wet(path: PackedVector3Array, gates: Array[Vector2]) -> bool:
	for index: int in range(1, path.size()):
		var steps: int = maxi(ceili(path[index - 1].distance_to(path[index]) / SAMPLE), 1)
		for step: int in steps + 1:
			var point: Vector3 = path[index - 1].lerp(path[index], float(step) / float(steps))
			if CuscoCanal.is_wet(_flat(point), WATER_HALF, gates):
				return true
	return false


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x - _origin.x, point.z - _origin.z)


func _at(world: RegionWorld, spot: Vector2) -> Vector3:
	var x: float = _origin.x + spot.x
	var z: float = _origin.z + spot.y
	return Vector3(x, world.get_region().height_at(x, z), z)
