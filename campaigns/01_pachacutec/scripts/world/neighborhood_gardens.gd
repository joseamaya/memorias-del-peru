class_name NeighborhoodGardens
extends Node3D
## Huertos de patio: surcos de tierra que siguen la ladera, con papa y quinua.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
const CROPS: Array[String] = ["pch_crop_potato.glb", "pch_crop_quinoa.glb"]
## Separación entre plantas de cada cultivo a lo largo del surco.
const SPACING: Array[float] = [0.55, 0.48]
const FURROW: float = 0.8
const RIDGE: float = 0.2
const STEP: float = 0.7
const VISIBLE_TO: float = 38.0
const SOIL_TINT: Color = Color(0.36, 0.28, 0.20)
const BEND: float = 0.05
## Matas que se pierden al secarse del todo.
const DRY_LOSS: float = 0.35

var _ground: Callable = Callable()
## Los surcos corren a lo largo de Z.
var _turned: bool = false
var _soil: SurfaceTool = SurfaceTool.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _patches: Array[MultiMeshInstance3D] = []
var _dryness: float = 0.0


## Deja en [param queue] un huerto por tarea y, al final, la tierra de todos.
func enqueue(layout: NeighborhoodLayout, ground: Callable, queue: DressingQueue) -> void:
	_ground = ground
	_turned = layout.furrows_along_z
	_soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rng.seed = 23
	for index: int in layout.gardens.size():
		queue.add(_add_garden.bind(_flip(layout.gardens[index]), index % CROPS.size()))
	queue.add(_add_beds)


## De 0, regado, a 1, seco. Vale también para lo que aún no se ha plantado.
func set_dryness(value: float) -> void:
	_dryness = clampf(value, 0.0, 1.0)
	for patch: MultiMeshInstance3D in _patches:
		_dry(patch)


func get_dryness() -> float:
	return _dryness


func _dry(patch: MultiMeshInstance3D) -> void:
	var material: ShaderMaterial = patch.material_override as ShaderMaterial
	material.set_shader_parameter("wither", _dryness)
	var total: int = patch.multimesh.instance_count
	patch.multimesh.visible_instance_count = roundi(total * (1.0 - DRY_LOSS * _dryness))


## Un grupo de matas por huerto: los que quedan a la espalda no se dibujan.
func _add_garden(garden: Rect2, crop: int) -> void:
	_till(_soil, garden)
	_plant(CROPS[crop], _sow(garden, SPACING[crop], _rng))


func _add_beds() -> void:
	_soil.generate_normals()
	var beds: MeshInstance3D = MeshInstance3D.new()
	beds.name = "Beds"
	beds.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	beds.mesh = _soil.commit()
	beds.material_override = SurfaceMaterials.layer_material(SurfaceMaterials.Layer.SOIL, SOIL_TINT)
	beds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beds)


## Surcos a lo largo del lado X del huerto: lomo, valle, lomo. El borde baja bajo el suelo.
func _till(soil: SurfaceTool, garden: Rect2) -> void:
	var rows: int = maxi(roundi(garden.size.y / FURROW), 1) * 2
	var columns: int = maxi(ceili(garden.size.x / STEP), 1)
	for row: int in rows:
		for column: int in columns:
			var corners: Array[Vector3] = []
			for offset: Vector2i in [
				Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)
			]:
				var at: Vector2i = Vector2i(column, row) + offset
				corners.append(_bed_point(garden, at, Vector2i(columns, rows)))
			for index: int in [0, 2, 1, 0, 3, 2] if _turned else [0, 1, 2, 0, 2, 3]:
				soil.add_vertex(corners[index])


func _bed_point(garden: Rect2, at: Vector2i, count: Vector2i) -> Vector3:
	var share: Vector2 = Vector2(at) / Vector2(count)
	var flat: Vector2 = garden.position + garden.size * share
	var lift: float = RIDGE if at.y % 2 == 1 else 0.03
	if at.x == 0 or at.x == count.x or at.y == 0 or at.y == count.y:
		lift = -0.08
	return _on_soil(flat, lift)


func _sow(garden: Rect2, spacing: float, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var furrows: int = maxi(roundi(garden.size.y / FURROW), 1)
	for furrow: int in furrows:
		var z: float = garden.position.y + garden.size.y * (float(furrow) + 0.5) / float(furrows)
		var x: float = garden.position.x + 0.5
		while x < garden.end.x - 0.4:
			var flat: Vector2 = Vector2(x, z + rng.randf_range(-0.06, 0.06))
			var at: Vector3 = _on_soil(flat, RIDGE - 0.04)
			var turn: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			result.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
			x += spacing * rng.randf_range(0.85, 1.2)
	return result


func _plant(file: String, spots: Array[Transform3D]) -> void:
	var model: Node = (load(MODEL_DIR + file) as PackedScene).instantiate()
	var source: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var crop: MultiMesh = MultiMesh.new()
	crop.transform_format = MultiMesh.TRANSFORM_3D
	crop.mesh = source.mesh
	crop.instance_count = spots.size()
	# Barajadas: al secarse se pierden matas sueltas y no el final del huerto.
	var order: RandomNumberGenerator = RandomNumberGenerator.new()
	order.seed = spots.size()
	for index: int in range(spots.size() - 1, 0, -1):
		var other: int = order.randi_range(0, index)
		var moved: Transform3D = spots[index]
		spots[index] = spots[other]
		spots[other] = moved
	for index: int in spots.size():
		crop.set_instance_transform(index, spots[index])
	model.free()
	var patch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	patch.multimesh = crop
	var material: ShaderMaterial = SurfaceMaterials.vegetation_material(BEND)
	material.set_shader_parameter("upward_normal", 0.6)
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = VISIBLE_TO
	add_child(patch)
	_patches.append(patch)
	if _dryness > 0.0:
		_dry(patch)


## Con los surcos girados se trabaja con X y Z cambiados y aquí se deshace.
func _on_soil(flat: Vector2, lift: float) -> Vector3:
	var at: Vector2 = Vector2(flat.y, flat.x) if _turned else flat
	return Vector3(at.x, _height(at) + lift, at.y)


func _flip(garden: Rect2) -> Rect2:
	if not _turned:
		return garden
	return Rect2(garden.position.y, garden.position.x, garden.size.y, garden.size.x)


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
