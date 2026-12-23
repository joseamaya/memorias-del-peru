class_name TradeArt
extends Node3D
## Aspecto de los puestos de trueque, el almacén del ayllu y los telares del taller.
## La colisión es la de [CuscoTrade]. Reconstrucción (R): PCH-010, PCH-027 y PCH-050.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
const STALL_FILES: Array[String] = ["pch_stall_a", "pch_stall_b", "pch_stall_c"]
const STALL_FAR: String = "pch_stall_far"
const STORE: String = "pch_store"
const STORE_FAR: String = "pch_store_far"
## Más lejos se ven siluetas. Los puestos son una sola pieza y cambian a la vez.
const STALLS_NEAR: float = 70.0
const STORE_NEAR: float = 58.0
const PROPS_VISIBLE_TO: float = 40.0
const PLINTH_TINT: Color = Color(0.40, 0.37, 0.32)
const PLINTH_MARGIN: float = 0.2
## El tendedero ocupa el sitio del telar de la misión: ahí cuelga la manta.
const RACK: Vector2 = Vector2(65.0, -40.0)
## Telares de cintura: x, z y giro en grados.
const LOOMS: Array[Vector3] = [Vector3(60.4, -39.4, 25.0), Vector3(70.4, -41.4, -20.0)]
## Donde muele la molendera: x, z y giro. Su puesto está en `s1_cusco.tres`.
const BATAN: Vector3 = Vector3(-65.2, 56.3, 0.0)
## Costales del acarreo: el montón y lo ya dejado a la puerta del cuarto.
const HAUL_SACKS: Array[Vector3] = [Vector3(102.9, -80.2, 20.0), Vector3(111.4, -81.9, 160.0)]
## Enseres sueltos: x, z y tamaño.
const JARS: Array[Vector3] = [
	Vector3(-67.4, 47.2, 1.7),
	Vector3(-61.9, 57.0, 1.5),
	Vector3(-72.6, 67.4, 1.8),
	Vector3(-87.0, 67.0, 1.6),
	Vector3(108.4, -93.6, 1.8),
	Vector3(108.5, -82.6, 1.6)
]

var _ground: Callable = Callable()
var _room_near: ArrayMesh = null
var _room_far: ArrayMesh = null


## Prepara el vestido de [param blockout] y deja el trabajo en [param queue].
static func dress(blockout: CuscoBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: TradeArt = TradeArt.new()
	art.name = "TradeArt"
	art._ground = ground
	blockout.add_child(art)
	queue.add(art._build_stalls)
	for z: float in CuscoTrade.STORE_ROWS:
		queue.add(art._build_store_row.bind(z))
	for task: Callable in [art._build_plinths, art._build_shadows, art._build_props]:
		queue.add(task)


func _build_stalls() -> void:
	var near: MeshPile = MeshPile.new()
	var far: MeshPile = MeshPile.new()
	for index: int in CuscoTrade.STALLS.size():
		var at: Transform3D = _stall_place(CuscoTrade.STALLS[index])
		_add_model(near, STALL_FILES[index % STALL_FILES.size()], at)
		_add_model(far, STALL_FAR, at)
	_add_pair("Stalls", near, far, STALLS_NEAR)


## Una fila son tres copias del mismo cuarto: la malla se guarda una sola vez.
func _build_store_row(z: float) -> void:
	if _room_near == null:
		_room_near = _room_mesh(STORE)
		_room_far = _room_mesh(STORE_FAR)
	var close: MultiMeshInstance3D = _repeat("Store", _room_near, z)
	close.visibility_range_end = STORE_NEAR
	var silhouette: MultiMeshInstance3D = _repeat("StoreFar", _room_far, z)
	silhouette.visibility_range_begin = STORE_NEAR


func _room_mesh(file: String) -> ArrayMesh:
	var pile: MeshPile = MeshPile.new()
	_add_model(pile, file, Transform3D.IDENTITY)
	return pile.to_mesh()


func _repeat(title: String, mesh: ArrayMesh, z: float) -> MultiMeshInstance3D:
	var rooms: MultiMesh = MultiMesh.new()
	rooms.transform_format = MultiMesh.TRANSFORM_3D
	rooms.mesh = mesh
	rooms.instance_count = CuscoTrade.STORE_ROOMS.size()
	var middle: Vector3 = _room_place(CuscoTrade.STORE_ROOMS[1], z).origin
	for index: int in CuscoTrade.STORE_ROOMS.size():
		# El modelo mira a −Z; las puertas, ladera arriba.
		var at: Transform3D = _room_place(CuscoTrade.STORE_ROOMS[index], z)
		at = at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		at.origin -= middle
		rooms.set_instance_transform(index, at)
	var row: MultiMeshInstance3D = MultiMeshInstance3D.new()
	row.name = title
	row.multimesh = rooms
	row.position = middle
	row.material_override = SurfaceMaterials.model_material()
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row, true)
	return row


## Tarimas de los puestos y zócalos del almacén, en una malla.
func _build_plinths() -> void:
	var pile: MeshPile = MeshPile.new()
	for stall: Vector3 in CuscoTrade.STALLS:
		_add_plinth(pile, stall, CuscoTrade.STALL_SIZE, _stall_place(stall))
	for z: float in CuscoTrade.STORE_ROWS:
		for x: float in CuscoTrade.STORE_ROOMS:
			var size: Vector2 = Vector2(CuscoTrade.ROOM.x, CuscoTrade.ROOM.z)
			_add_plinth(pile, Vector3(x, z, 0.0), size, _room_place(x, z))
	var plinths: MeshInstance3D = _piece("Plinths", pile)
	plinths.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.ROCK, PLINTH_TINT
	)


func _add_plinth(pile: MeshPile, spot: Vector3, size: Vector2, at: Transform3D) -> void:
	var depth: float = CuscoTrade.base_depth(_ground, spot, size)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(size.x + PLINTH_MARGIN, depth, size.y + PLINTH_MARGIN)
	pile.add(box.get_mesh_arrays(), at.translated_local(Vector3(0.0, 0.01 - depth * 0.5, 0.0)))


## Formas simples que solo proyectan sombra, como en [NeighborhoodArt].
func _build_shadows() -> void:
	var pile: MeshPile = MeshPile.new()
	for stall: Vector3 in CuscoTrade.STALLS:
		var at: Transform3D = _stall_place(stall)
		_add_roof(pile, at, Vector3(3.7, 0.85, 2.5), 2.05)
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				var foot: Vector3 = Vector3(
					side * CuscoTrade.POST_SPREAD.x, 1.0, end * CuscoTrade.POST_SPREAD.y
				)
				_add_box(pile, at, Vector3(0.12, 2.2, 0.12), foot)
	for z: float in CuscoTrade.STORE_ROWS:
		for x: float in CuscoTrade.STORE_ROOMS:
			var at: Transform3D = _room_place(x, z)
			_add_box(pile, at, Vector3(3.5, 1.75, 3.6), Vector3(0.0, 0.875, 0.0))
			_add_roof(pile, at, Vector3(4.3, 1.7, 4.7), 1.5)
	var shadows: MeshInstance3D = _piece("TradeShadows", pile)
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _add_box(pile: MeshPile, at: Transform3D, size: Vector3, center: Vector3) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	pile.add(box.get_mesh_arrays(), at.translated_local(center))


## Techo a dos aguas con la cumbrera a lo largo de X, desde [param eave].
func _add_roof(pile: MeshPile, at: Transform3D, size: Vector3, eave: float) -> void:
	var roof: PrismMesh = PrismMesh.new()
	roof.size = Vector3(size.z, size.y, size.x)
	var along: Transform3D = Transform3D(
		Basis(Vector3.UP, PI * 0.5), Vector3(0.0, eave + size.y * 0.5, 0.0)
	)
	pile.add(roof.get_mesh_arrays(), at * along)


func _build_props() -> void:
	_put("pch_prop_rack", Vector3(RACK.x, RACK.y, 0.0), 1.0)
	for loom: Vector3 in LOOMS:
		_put("pch_loom", loom, 1.0)
	_put("pch_prop_batan", BATAN, 1.0)
	_put("pch_prop_grain", BATAN + Vector3(0.62, 0.1, 40.0), 0.8)
	_put("pch_prop_pot", BATAN + Vector3(-0.6, 0.0, 0.0), 0.8)
	for sacks: Vector3 in HAUL_SACKS:
		_put("pch_prop_sacks", sacks, 1.0)
	for index: int in JARS.size():
		var jar: Vector3 = JARS[index]
		_put("pch_prop_jar", Vector3(jar.x, jar.y, 47.0 * float(index)), jar.z)


func _put(file: String, spot: Vector3, size: float) -> void:
	var prop: Node3D = _instance(file)
	prop.set_meta(&"blockout_kind", "Enser")
	for body: Node in prop.find_children("*", "StaticBody3D", true, false):
		body.get_parent().remove_child(body)
		body.free()
	var height: float = _ground.call(spot.x, spot.y)
	prop.position = Vector3(spot.x, height - 0.02, spot.y)
	prop.rotation_degrees.y = spot.z
	prop.scale = Vector3.ONE * size
	SurfaceMaterials.apply_to_model(prop)
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).visibility_range_end = PROPS_VISIBLE_TO
	add_child(prop, true)


func _add_model(pile: MeshPile, file: String, at: Transform3D) -> void:
	var model: Node3D = _instance(file)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		pile.add(MeshPile.arrays_of(mesh.mesh), at * mesh.transform)
	model.free()


func _add_pair(title: String, near: MeshPile, far: MeshPile, distance: float) -> void:
	var close: MeshInstance3D = _piece(title, near)
	close.visibility_range_end = distance
	var silhouette: MeshInstance3D = _piece(title + "Far", far)
	silhouette.visibility_range_begin = distance
	for mesh: MeshInstance3D in [close, silhouette]:
		mesh.material_override = SurfaceMaterials.model_material()
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _piece(title: String, pile: MeshPile) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	piece.mesh = pile.to_mesh()
	add_child(piece, true)
	return piece


func _stall_place(spot: Vector3) -> Transform3D:
	return CuscoTrade.placed(_ground, spot, CuscoTrade.STALL_SIZE)


func _room_place(x: float, z: float) -> Transform3D:
	var size: Vector2 = Vector2(CuscoTrade.ROOM.x, CuscoTrade.ROOM.z)
	return CuscoTrade.placed(_ground, Vector3(x, z, 0.0), size)


static func _instance(file: String) -> Node3D:
	return (load(MODEL_DIR + file + ".glb") as PackedScene).instantiate() as Node3D
