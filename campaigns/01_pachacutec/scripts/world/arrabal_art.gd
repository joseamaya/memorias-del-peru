class_name ArrabalArt
extends Node3D
## Aspecto del arrabal: cubre la maqueta con casas de piedra y paja, pircas,
## plantas, enseres y humo.
##
## No cambia nada de lo que se juega: la colisión, las huellas del navmesh, las
## puertas y los puntos de interés siguen siendo los de [CuscoBlockout]. Aquí solo
## se ocultan las cajas y se ponen los modelos en su sitio.
## Reconstrucción (R): PCH-007, PCH-013, PCH-019 y PCH-020.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
const HOUSE_FILES: Array[String] = [
	"pch_house_arrabal_a.glb", "pch_house_arrabal_b.glb", "pch_house_arrabal_c.glb"
]
const HIDDEN_KINDS: Array[String] = ["Casa", "Techo", "Foundation"]
## Lo que la casa se levanta sobre el punto más alto de su suelo.
const HOUSE_LIFT: float = 0.12
## El zócalo asoma un poco alrededor del muro.
const PLINTH_MARGIN: float = 0.35
## Alto del techo sobre el alero.
const ROOF_RISE: float = 2.1
const PLINTH_TINT: Color = Color(0.40, 0.37, 0.32)
const JAR: String = "pch_prop_jar.glb"
const FIREWOOD: String = "pch_prop_firewood.glb"
const JAR_SCALE: float = 1.7
## Casas con el fogón encendido: humo que se filtra por la paja.
const SMOKE_HOUSES: Array[int] = [0, 2, 4, 7]

var _ground: Callable = Callable()
var _houses: Array[Vector2] = []


## Viste el arrabal de [param blockout]: oculta ya sus cajas y deja el resto en
## [param queue]. Se llama antes de fusionar la maqueta.
static func dress(blockout: CuscoBlockout, ground: Callable, queue: DressingQueue) -> ArrabalArt:
	var art: ArrabalArt = ArrabalArt.new()
	art.name = "ArrabalArt"
	art._ground = ground
	art._houses = CuscoBlockout.ARRABAL_HOUSES.duplicate()
	blockout.add_child(art)
	hide_boxes(blockout, art._houses)
	art._dress_ground(blockout)
	for task: Callable in [
		art._build_houses,
		art._build_plinths,
		art._build_shadows,
		art._build_props,
		art._build_smoke
	]:
		queue.add(task)
	var stones: DryStone = DryStone.new()
	stones.name = "Pircas"
	art.add_child(stones)
	queue.add(stones.cover.bind(blockout, ground))
	var nature: ArrabalNature = ArrabalNature.new()
	nature.name = "Nature"
	art.add_child(nature)
	nature.enqueue(ground, art._houses, queue)
	return art


func get_house_model_count() -> int:
	return find_children("House_*", "Node3D", false, false).size()


## Oculta las cajas de [param houses]; su colisión se conserva.
static func hide_boxes(blockout: CuscoBlockout, houses: Array[Vector2]) -> void:
	for node: Node in blockout.get_children():
		var piece: Node3D = node as Node3D
		if piece == null or not str(piece.get_meta(&"blockout_kind", "")) in HIDDEN_KINDS:
			continue
		if not Vector2(piece.position.x, piece.position.z) in houses:
			continue
		for mesh: Node in piece.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visible = false


func _build_houses() -> void:
	for index: int in _houses.size():
		var packed: PackedScene = load(MODEL_DIR + HOUSE_FILES[index % HOUSE_FILES.size()])
		var house: Node3D = packed.instantiate() as Node3D
		house.name = "House_%d" % index
		house.set_meta(&"blockout_kind", "Casa")
		# La colisión es la de la maqueta: la del modelo sobraría.
		for body: Node in house.find_children("*", "StaticBody3D", true, false):
			body.get_parent().remove_child(body)
			body.free()
		var at: Vector2 = _houses[index]
		house.position = Vector3(at.x, _high(at) + HOUSE_LIFT, at.y)
		# El modelo mira a −Z y las puertas de la maqueta, a +Z.
		house.rotation.y = PI
		SurfaceMaterials.apply_to_model(house)
		_no_shadow(house)
		add_child(house)


## Zócalos de piedra que salvan el desnivel, todos en una malla.
func _build_plinths() -> void:
	var surface: MeshPile = MeshPile.new()
	var box: BoxMesh = BoxMesh.new()
	for at: Vector2 in _houses:
		var top: float = _high(at) + HOUSE_LIFT + 0.02
		var size: Vector3 = CuscoBlockout.HOUSE_SIZE + Vector3.ONE * PLINTH_MARGIN
		var low: float = BlockoutKit.min_ground(_ground, at.x, at.y, size)
		var height: float = top - low + 0.3
		box.size = Vector3(size.x, height, size.z)
		surface.add(
			box.get_mesh_arrays(),
			Transform3D(Basis.IDENTITY, Vector3(at.x, top - height * 0.5, at.y))
		)
	var plinths: MeshInstance3D = MeshInstance3D.new()
	plinths.name = "Plinths"
	plinths.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	plinths.mesh = surface.to_mesh()
	plinths.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.ROCK, PLINTH_TINT
	)
	add_child(plinths)


## Siluetas que solo proyectan sombra: muro y techo a dos aguas de cada casa. Con
## los modelos, de unos 17 000 triángulos, cada pase de sombra los redibujaba.
func _build_shadows() -> void:
	var surface: MeshPile = MeshPile.new()
	var wall: BoxMesh = BoxMesh.new()
	wall.size = CuscoBlockout.HOUSE_SIZE
	var roof: PrismMesh = PrismMesh.new()
	# El prisma tiene el triángulo en XY: el fondo de la casa es su ancho.
	roof.size = Vector3(5.2, ROOF_RISE, 6.4)
	var along: Basis = Basis(Vector3.UP, PI * 0.5)
	for at: Vector2 in _houses:
		var base: Vector3 = Vector3(at.x, _high(at) + HOUSE_LIFT, at.y)
		surface.add(wall.get_mesh_arrays(), Transform3D(Basis.IDENTITY, base + Vector3.UP * 1.25))
		var center: Vector3 = base + Vector3.UP * (2.2 + ROOF_RISE * 0.5)
		surface.add(roof.get_mesh_arrays(), Transform3D(along, center))
	var shadows: MeshInstance3D = MeshInstance3D.new()
	shadows.name = "HouseShadows"
	shadows.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	shadows.mesh = surface.to_mesh()
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shadows)


static func _no_shadow(model: Node3D) -> void:
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dress_ground(blockout: CuscoBlockout) -> void:
	var origin: Vector3 = blockout.global_position
	for node: Node in blockout.get_children():
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece == null:
			continue
		match str(piece.get_meta(&"blockout_kind", "")):
			"PlazaArrabal":
				var center: Vector2 = CuscoBlockout.ARRABAL_CENTER + Vector2(origin.x, origin.z)
				piece.material_override = SurfaceMaterials.plaza_material(
					center, CuscoBlockout.ARRABAL_PLAZA_RADIUS
				)
			"Ribbon" when piece.name != &"AcequiaUrbana":
				piece.material_override = SurfaceMaterials.trail_material(4.0)


## Cántaros y leña junto a las puertas, fuera del paso.
func _build_props() -> void:
	for index: int in _houses.size():
		var front: Vector2 = _houses[index] + Vector2(0.0, CuscoBlockout.HOUSE_SIZE.z * 0.5 + 0.45)
		var side: float = 1.0 if index % 2 == 0 else -1.0
		_put(JAR, front + Vector2(side * 1.35, 0.0), 0.6 * float(index), JAR_SCALE)
		if index % 3 != 1:
			_put(JAR, front + Vector2(side * 1.8, 0.12), 1.9 * float(index), JAR_SCALE * 0.75)
		if index % 2 == 0:
			_put(FIREWOOD, front + Vector2(-side * 1.9, 0.05), 0.08 * float(index), 1.0)


func _put(file: String, at: Vector2, turn: float, size: float) -> void:
	var prop: Node3D = (load(MODEL_DIR + file) as PackedScene).instantiate() as Node3D
	prop.set_meta(&"blockout_kind", "Enser")
	prop.position = Vector3(at.x, _height(at.x, at.y) - 0.02, at.y)
	prop.rotation.y = turn
	prop.scale = Vector3.ONE * size
	SurfaceMaterials.apply_to_model(prop)
	_no_shadow(prop)
	for mesh: Node in prop.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visibility_range_end = 32.0
	add_child(prop)


func _build_smoke() -> void:
	for index: int in SMOKE_HOUSES:
		var at: Vector2 = _houses[index]
		var smoke: HearthSmoke = HearthSmoke.new()
		smoke.name = "Smoke_%d" % index
		smoke.position = Vector3(at.x + 0.8, _high(at) + 4.3, at.y)
		add_child(smoke)


## Punto más alto del suelo bajo la casa, en coordenadas del sector.
func _high(at: Vector2) -> float:
	var half: Vector2 = Vector2(CuscoBlockout.HOUSE_SIZE.x, CuscoBlockout.HOUSE_SIZE.z) * 0.5
	var high: float = _height(at.x, at.y)
	for corner: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
		high = maxf(high, _height(at.x + corner.x, at.y + corner.y))
	return high


func _height(x: float, z: float) -> float:
	var height: float = _ground.call(x, z)
	return height - global_position.y
