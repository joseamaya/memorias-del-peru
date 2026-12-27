class_name NeighborhoodArt
extends Node3D
## Viste un barrio o la llacta a partir de su [NeighborhoodLayout]: las casas de la
## maqueta, y a su alrededor patios, cocinas, huertos y senderos.
##
## Casas y cocinas tienen dos modelos: el detallado, de unos 17 000 triángulos, se
## cambia por una silueta de un centenar a partir de [constant NEAR] metros. Desde
## fuera, las siluetas y los muros de todo el barrio son una sola pieza.
## Reconstrucción (R): PCH-007, PCH-013 y PCH-053.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
const KITCHENS: Array[String] = ["pch_kitchen", "pch_kitchen_b"]
const NEAR: float = 58.0
const LIFT: float = 0.12
const PLINTH_MARGIN: float = 0.35
const PLINTH_TINT: Color = Color(0.40, 0.37, 0.32)
const HOUSE_ROOF: float = 2.1
const HUT_ROOF: float = 1.5
const TRAIL_LIFT: float = 0.10
const YARD_LIFT: float = 0.08
## Más del doble del radio mayor: la U de un suelo pisado no pasa de 0,5.
const YARD_SPAN: float = 24.0
const YARD_FADE: float = 2.6
const PROPS_VISIBLE_TO: float = 32.0
const JAR_SCALE: float = 1.7


## Casa o cocina ya situada.
class Building:
	var file: String = ""
	var at: Vector2 = Vector2.ZERO
	var size: Vector3 = Vector3.ZERO
	## Giro en radianes; con 0 la puerta mira a +Z.
	var turn: float = 0.0
	var rise: float = 0.0
	## Escala del modelo, que está hecho a la medida de las casas del Cusco.
	var grow: float = 1.0


var _ground: Callable = Callable()
var _buildings: Array[Building] = []
var _far_houses: Array[MeshInstance3D] = []
## Enseres de todas las puertas en una malla. Solo en lugares pequeños: en un barrio
## se descartan mejor sueltos.
var _doorsteps: MeshPile = null


## Viste [param layout]: oculta ya sus cajas y deja el resto en [param queue]. Se
## llama antes de fusionar la maqueta. [param placed] trae las casas ya situadas
## cuando no son las del Cusco, que miran todas al mismo lado.
static func dress(
	blockout: Node3D,
	layout: NeighborhoodLayout,
	ground: Callable,
	queue: DressingQueue,
	placed: Array[Building] = []
) -> NeighborhoodArt:
	var art: NeighborhoodArt = NeighborhoodArt.new()
	art.name = "Barrio_%s" % layout.id
	art._ground = ground
	blockout.add_child(art)
	var houses: Array[Vector2] = []
	houses.assign(layout.houses)
	ArrabalArt.hide_boxes(blockout, houses)
	art._buildings = placed
	art._list_buildings(layout)
	if not layout.homes.is_empty():
		art._doorsteps = MeshPile.new()
	queue.add(art._build_hut_bodies.bind(layout.homes.size() + layout.huts.size()))
	for building: Building in art._buildings:
		queue.add(art._build_model.bind(building))
	for task: Callable in [
		art._build_plinths,
		art._build_shadows,
		art._build_trails.bind(layout.trails, layout.trail_width),
		art._build_yards.bind(layout.yards, layout.yard_detail),
		art._build_props,
		art._build_smoke.bind(layout.smoke),
	]:
		queue.add(task)
	var walls: NeighborhoodWalls = null
	if not layout.walls.is_empty():
		walls = NeighborhoodWalls.new()
		walls.name = "Walls"
		art.add_child(walls)
		walls.enqueue(layout, ground, queue)
	queue.add(art._build_distant.bind(layout, walls))
	var gardens: NeighborhoodGardens = NeighborhoodGardens.new()
	gardens.name = "Gardens"
	art.add_child(gardens)
	gardens.enqueue(layout, ground, queue)
	var nature: ArrabalNature = ArrabalNature.new()
	nature.name = "Nature"
	art.add_child(nature)
	nature.use_layout(layout)
	nature.enqueue(ground, houses, queue)
	return art


func _list_buildings(layout: NeighborhoodLayout) -> void:
	for index: int in layout.houses.size():
		var house: Building = Building.new()
		house.file = ArrabalArt.HOUSE_FILES[index % ArrabalArt.HOUSE_FILES.size()].get_basename()
		house.at = layout.houses[index]
		house.size = CuscoBlockout.HOUSE_SIZE
		house.rise = HOUSE_ROOF
		_buildings.append(house)
	for index: int in layout.homes.size():
		var spot: Vector3 = layout.homes[index]
		var home: Building = Building.new()
		home.file = ArrabalArt.HOUSE_FILES[index % ArrabalArt.HOUSE_FILES.size()].get_basename()
		home.at = Vector2(spot.x, spot.y)
		home.size = NeighborhoodLayout.HOME_SIZE
		home.turn = deg_to_rad(spot.z)
		home.grow = home.size.x / CuscoBlockout.HOUSE_SIZE.x
		home.rise = HOUSE_ROOF * home.grow
		_buildings.append(home)
	for index: int in layout.huts.size():
		var spot: Vector3 = layout.huts[index]
		var hut: Building = Building.new()
		hut.file = KITCHENS[index % KITCHENS.size()]
		hut.at = Vector2(spot.x, spot.y)
		hut.size = NeighborhoodLayout.HUT_SIZE
		hut.turn = deg_to_rad(spot.z)
		hut.rise = HUT_ROOF
		_buildings.append(hut)


func _build_model(building: Building) -> void:
	var near: Node3D = _model(building.file, building)
	var far: Node3D = _model(building.file + "_far", building)
	for mesh: MeshInstance3D in _meshes(near):
		mesh.visibility_range_end = NEAR
	for mesh: MeshInstance3D in _meshes(far):
		mesh.visibility_range_begin = NEAR
		_far_houses.append(mesh)


func _model(file: String, building: Building) -> Node3D:
	var model: Node3D = (load(MODEL_DIR + file + ".glb") as PackedScene).instantiate() as Node3D
	model.set_meta(&"blockout_kind", "Casa")
	# La colisión es la de la maqueta o la de `_build_hut_bodies`.
	for body: Node in model.find_children("*", "StaticBody3D", true, false):
		body.get_parent().remove_child(body)
		body.free()
	# El modelo mira a −Z y las puertas de la maqueta, a +Z.
	var turned: Basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * building.grow)
	model.transform = _placed(building, 0.0) * Transform3D(turned, Vector3.ZERO)
	SurfaceMaterials.apply_to_model(model)
	for mesh: MeshInstance3D in _meshes(model):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model, true)
	return model


## Una sola pieza con las siluetas y los muros. Aparece cuando ninguna casa puede
## estar ya a menos de [constant NEAR] metros, y entonces oculta las sueltas.
func _build_distant(layout: NeighborhoodLayout, walls: NeighborhoodWalls) -> void:
	var houses: MeshPile = MeshPile.new()
	for house: MeshInstance3D in _far_houses:
		var placed: Transform3D = global_transform.affine_inverse() * house.global_transform
		houses.add(MeshPile.arrays_of(house.mesh), placed)
	var distant: MeshInstance3D = _merged("Distant", houses)
	distant.set_surface_override_material(0, SurfaceMaterials.model_material())
	var pieces: Array[MeshInstance3D] = _far_houses.duplicate()
	if walls != null:
		(distant.mesh as ArrayMesh).add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES, walls.whole.to_arrays()
		)
		distant.set_surface_override_material(1, NeighborhoodWalls.far_wall_material())
		pieces.append_array(walls.far_pieces)
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant.visibility_range_begin = layout.area.size.length() * 0.5 + NEAR
	for piece: MeshInstance3D in pieces:
		piece.visibility_parent = piece.get_path_to(distant)


## Zócalos de piedra que salvan el desnivel, todos en una malla.
func _build_plinths() -> void:
	var surface: MeshPile = MeshPile.new()
	var box: BoxMesh = BoxMesh.new()
	for building: Building in _buildings:
		var size: Vector3 = building.size + Vector3.ONE * PLINTH_MARGIN
		var heights: Vector2 = _span(building, PLINTH_MARGIN)
		var height: float = heights.y + LIFT + 0.02 - heights.x + 0.3
		box.size = Vector3(size.x, height, size.z)
		surface.add(box.get_mesh_arrays(), _placed(building, 0.02 - height * 0.5))
	var plinths: MeshInstance3D = _merged("Plinths", surface)
	plinths.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.ROCK, PLINTH_TINT
	)
	if _doorsteps != null:
		# La sombra de la casa ya tapa la suya.
		plinths.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Siluetas que solo proyectan sombra, como en [ArrabalArt].
func _build_shadows() -> void:
	var surface: MeshPile = MeshPile.new()
	var wall: BoxMesh = BoxMesh.new()
	var roof: PrismMesh = PrismMesh.new()
	# El prisma tiene el triángulo en XY: el fondo de la casa es su ancho.
	var along: Transform3D = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	for building: Building in _buildings:
		wall.size = building.size
		roof.size = Vector3(building.size.z + 1.2, building.rise, building.size.x + 0.9)
		surface.add(wall.get_mesh_arrays(), _placed(building, building.size.y * 0.5))
		var eave: float = building.size.y - 0.3 + building.rise * 0.5
		surface.add(roof.get_mesh_arrays(), _placed(building, eave) * along)
	var shadows: MeshInstance3D = _merged("HouseShadows", surface)
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Las casas de la maqueta conservan su caja; las propias del trazado y las cocinas
## son nuevas y van al final de la lista.
func _build_hut_bodies(count: int) -> void:
	for building: Building in _buildings.slice(_buildings.size() - count):
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Kitchen"
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		var heights: Vector2 = _span(building, 0.0)
		var depth: float = heights.y - heights.x + 0.3
		# Llega al alero y baja hasta el suelo más bajo de la ladera.
		box.size = building.size + Vector3(0.0, depth + building.rise * 0.5, 0.0)
		shape.shape = box
		body.add_child(shape)
		body.transform = _placed(building, box.size.y * 0.5 - depth)
		add_child(body, true)
		_build_hidden_base(building, depth)


## Cimiento oculto, como el de las casas de la maqueta: el que se ve va fusionado
## con los demás y la auditoría de flotantes no lo mira.
func _build_hidden_base(building: Building, depth: float) -> void:
	var base: MeshInstance3D = MeshInstance3D.new()
	base.name = "KitchenBase"
	base.set_meta(&"blockout_kind", "Foundation")
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(building.size.x, depth, building.size.z)
	base.mesh = box
	base.visible = false
	base.transform = _placed(building, -depth * 0.5)
	add_child(base, true)


func _build_trails(paths: Array[PackedVector2Array], width: float) -> void:
	var surface: MeshPile = MeshPile.new()
	for trail: PackedVector2Array in paths:
		var points: PackedVector3Array = PackedVector3Array()
		for point: Vector2 in trail:
			points.append(Vector3(point.x, 0.0, point.y))
		surface.add(BlockoutKit.ribbon_arrays(points, _ground, width, TRAIL_LIFT))
	var trails: MeshInstance3D = _merged("Trails", surface)
	trails.material_override = SurfaceMaterials.trail_material(width)
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Suelos pisados en una malla. La distancia al borde va en U, como en las cintas.
func _build_yards(yards: PackedVector3Array, detail: Vector2i) -> void:
	var surface: MeshPile = MeshPile.new()
	for yard: Vector3 in yards:
		var center: Vector2 = Vector2(yard.x, yard.y)
		var arrays: Array = BlockoutKit.disk_arrays(
			yard.z, YARD_LIFT, _ground, detail.x, detail.y, center
		)
		var edges: PackedVector2Array = PackedVector2Array()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in vertices:
			var edge: float = yard.z - Vector2(vertex.x, vertex.z).distance_to(center)
			edges.append(Vector2(maxf(edge, 0.0) / YARD_SPAN, 0.0))
		arrays[Mesh.ARRAY_TEX_UV] = edges
		surface.add(arrays)
	var ground: MeshInstance3D = _merged("Yards", surface)
	var material: ShaderMaterial = SurfaceMaterials.trail_material(YARD_SPAN)
	material.set_shader_parameter("fade", YARD_FADE)
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Cántaros y leña junto a las puertas, fuera del paso.
func _build_props() -> void:
	for index: int in _buildings.size():
		var building: Building = _buildings[index]
		var side: float = 1.0 if index % 2 == 0 else -1.0
		var front: float = building.size.z * 0.5 + 0.45
		var turn: float = 0.7 * float(index)
		_put(building, ArrabalArt.JAR, Vector2(side * 1.35, front), turn, JAR_SCALE)
		if index % 3 != 1:
			_put(building, ArrabalArt.FIREWOOD, Vector2(-side * 1.9, front + 0.05), 0.0, 1.0)
	if _doorsteps == null:
		return
	var props: MeshInstance3D = _merged("Doorsteps", _doorsteps)
	props.material_override = SurfaceMaterials.model_material()
	props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.visibility_range_end = PROPS_VISIBLE_TO * 2.0


func _put(building: Building, file: String, offset: Vector2, turn: float, size: float) -> void:
	if _doorsteps != null:
		var spot: Vector2 = building.at + offset.rotated(-building.turn)
		var facing: Basis = Basis(Vector3.UP, building.turn + turn).scaled(Vector3.ONE * size)
		var source: MeshInstance3D = PropModel.open(file.get_basename())
		var place: Vector3 = Vector3(spot.x, _height(spot) - PropModel.SINK, spot.y)
		_doorsteps.add(MeshPile.arrays_of(source.mesh), Transform3D(facing, place))
		source.free()
		return
	var prop: Node3D = (load(MODEL_DIR + file) as PackedScene).instantiate() as Node3D
	prop.set_meta(&"blockout_kind", "Enser")
	var at: Vector2 = building.at + offset.rotated(-building.turn)
	prop.position = Vector3(at.x, _height(at) - 0.02, at.y)
	prop.rotation.y = building.turn + turn
	prop.scale = Vector3.ONE * size
	SurfaceMaterials.apply_to_model(prop)
	for mesh: MeshInstance3D in _meshes(prop):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end = PROPS_VISIBLE_TO
	add_child(prop, true)


func _build_smoke(indices: PackedInt32Array) -> void:
	for index: int in indices:
		var smoke: HearthSmoke = HearthSmoke.new()
		smoke.position = _placed(_buildings[index], 4.2).origin + Vector3(0.8, 0.0, 0.0)
		add_child(smoke, true)


func _merged(title: String, surface: MeshPile) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	piece.mesh = surface.to_mesh()
	add_child(piece)
	return piece


static func _meshes(model: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	result.assign(model.find_children("*", "MeshInstance3D", true, false))
	return result


## Sitio de una pieza de la construcción a [param lift] metros de su piso.
func _placed(building: Building, lift: float) -> Transform3D:
	var floor_height: float = _span(building, 0.0).y + LIFT
	return Transform3D(
		Basis(Vector3.UP, building.turn), Vector3(building.at.x, floor_height + lift, building.at.y)
	)


## Suelo más bajo y más alto bajo la planta.
func _span(building: Building, margin: float) -> Vector2:
	var half: Vector2 = Vector2(building.size.x + margin, building.size.z + margin) * 0.5
	var result: Vector2 = Vector2.ONE * _height(building.at)
	for corner: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
		var height: float = _height(building.at + corner.rotated(-building.turn))
		result = Vector2(minf(result.x, height), maxf(result.y, height))
	return result


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
