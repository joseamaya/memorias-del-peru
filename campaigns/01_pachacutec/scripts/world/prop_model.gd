class_name PropModel
extends RefCounted
## Objetos sueltos de la campaña: un modelo del generador en una sola malla.

const DIR: String = "res://campaigns/01_pachacutec/assets/models/"
## Lo que se hunde un objeto en el suelo para que no se le vea la base.
const SINK: float = 0.02


## La malla de [param scene] con el material de superficies. Los modelos de
## objetos tienen una sola malla, sin transformación.
static func create(scene: PackedScene) -> MeshInstance3D:
	var model: Node = scene.instantiate()
	var source: MeshInstance3D = (
		model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = source.mesh
	model.free()
	SurfaceMaterials.apply_to_model(piece)
	return piece


## Como [method create], a escala para caber en la planta de [param size].
static func fitted(scene: PackedScene, size: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = create(scene)
	var bounds: Vector3 = piece.mesh.get_aabb().size
	piece.scale = Vector3.ONE * minf(size.x / bounds.x, size.z / bounds.z)
	piece.position.y = -SINK
	return piece


static func open(file: String) -> MeshInstance3D:
	return create(load(DIR + file + ".glb") as PackedScene)
