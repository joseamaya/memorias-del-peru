class_name WorkSiteArt
extends Node3D
## Lo que cada oficio tiene delante: batanes, cestas, costales y leña.
##
## Sale de los puestos de `data/populations/s1_cusco.tres`, así que objeto y
## vecino no se separan. Reconstrucción (R): PCH-055 y PCH-058.

const VISIBLE_TO: float = 40.0
## En un acarreo, lo ya descargado queda este trecho más allá del destino.
const DROP_AHEAD: float = 0.8

var _ground: Callable = Callable()


## Deja en [param queue] una malla por ancla con los objetos de sus puestos.
static func dress(blockout: CuscoBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: WorkSiteArt = WorkSiteArt.new()
	art.name = "WorkSiteArt"
	art._ground = ground
	blockout.add_child(art)
	var population: PopulationDefinition = (
		load(CityPopulation.POPULATION_PATH) as PopulationDefinition
	)
	var anchors: Array[StringName] = []
	for spot: WorkSpot in population.spots:
		if spot.prop != null and not anchors.has(spot.anchor_id):
			anchors.append(spot.anchor_id)
	for anchor: StringName in anchors:
		queue.add(art._build_site.bind(anchor, population.spots))


func _build_site(anchor: StringName, spots: Array[WorkSpot]) -> void:
	var mine: Array[WorkSpot] = spots.filter(
		func(spot: WorkSpot) -> bool: return spot.anchor_id == anchor and spot.prop != null
	)
	var middle: Vector3 = _on_ground(mine[0].facing, 0.0, 1.0).origin
	var pile: MeshPile = MeshPile.new()
	for spot: WorkSpot in mine:
		var turn: float = float(absi(String(spot.id).hash()) % 360)
		_add(pile, spot.prop, _on_ground(spot.facing, turn, spot.prop_scale), middle)
		if spot.hauls:
			var drop: Vector2 = spot.haul_to + spot.at.direction_to(spot.haul_to) * DROP_AHEAD
			_add(pile, spot.prop, _on_ground(drop, turn + 120.0, spot.prop_scale), middle)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Site_%s" % anchor
	piece.set_meta(&"blockout_kind", "Enser")
	piece.mesh = pile.to_mesh()
	piece.position = middle
	piece.material_override = SurfaceMaterials.model_material()
	piece.visibility_range_end = VISIBLE_TO
	add_child(piece)


func _add(pile: MeshPile, scene: PackedScene, at: Transform3D, middle: Vector3) -> void:
	var model: Node = scene.instantiate()
	at.origin -= middle
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		pile.add(MeshPile.arrays_of(mesh.mesh), at * mesh.transform)
	model.free()


func _on_ground(spot: Vector2, turn: float, size: float) -> Transform3D:
	var height: float = _ground.call(spot.x, spot.y)
	var frame: Basis = Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size)
	return Transform3D(frame, Vector3(spot.x, height - 0.03, spot.y))
