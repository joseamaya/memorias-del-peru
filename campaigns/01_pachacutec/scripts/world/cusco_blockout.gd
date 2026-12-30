class_name CuscoBlockout
extends Node3D
## Blockout de S1 — Cusco preimperial.
##
## Plaza, recinto del Coricancha, ayllus, mercado, talleres, almacén y
## acequia urbana. Geometría gris de blockout, no arte ni reconstrucción.

const PLAZA_RADIUS: float = 28.0
const HOUSE_SIZE: Vector3 = Vector3(5.5, 2.5, 4.0)
## Arrabal de Chocos-chacona: barrio de la defensa, al oeste y junto al camino
## de entrada. Coordenadas locales al sector S1 (X: este-oeste, Z: norte-sur).
const ARRABAL_CENTER: Vector2 = Vector2(-112.0, -106.0)
const ARRABAL_PLAZA_RADIUS: float = 13.0
const ARRABAL_HOUSES: Array[Vector2] = [
	Vector2(-112.0, -128.0),
	Vector2(-136.0, -120.0),
	Vector2(-88.0, -120.0),
	Vector2(-138.0, -98.0),
	Vector2(-86.0, -98.0),
	Vector2(-152.0, -70.0),
	Vector2(-152.0, -44.0),
	Vector2(-72.0, -70.0),
	Vector2(-72.0, -44.0),
	Vector2(-118.0, -16.0),
]
## Las dos casas del taller, junto al almacén.
const WORKSHOP_HOUSES: Array[Vector2] = [Vector2(60.0, -55.0), Vector2(75.0, -55.0)]
## Pirca de borde del arrabal: grosor y altura sobre el terreno.
const ARRABAL_PIRCA_SIZE: Vector2 = Vector2(0.6, 1.2)
const ARRABAL_PIRCA_WEST_X: float = -164.0
const ARRABAL_PIRCA_NORTH_Z: float = -142.0
## Principio y fin de la pirca norte: a cada lado queda una entrada donde caben
## el foso y una persona a su lado.
const ARRABAL_PIRCA_NORTH_X: Vector2 = Vector2(-155.0, -66.0)
## Tramo caído de la pirca norte, detrás de la casa de Yauri (inicio y fin en X).
## Lo levanta el jugador: `data/pircas/s1_cusco.tres`.
const ARRABAL_PIRCA_BREACH: Vector2 = Vector2(-90.0, -86.4)
## Abertura del oeste: el camino principal (R1) cruza la pirca en z = −88,4
## camino de Carmenca. Sin ella, la salida al mirador y la vuelta de la batalla
## pasaban por encima del muro.
const ARRABAL_GATE: Vector2 = Vector2(-164.0, -88.4)
const ARRABAL_GATE_WIDTH: float = 8.0
## Tramo que estrecha la entrada del noreste, frente al final de la pirca norte.
const ARRABAL_PIRCA_EAST: Array[Vector2] = [Vector2(-57.0, -142.6), Vector2(-57.0, -122.0)]
const HOUSE_X: Array[float] = [-135.0, -105.0, -75.0, -45.0, 45.0, 75.0, 105.0, 135.0]
const HOUSE_Z: Array[float] = [-105.0, -75.0, -45.0, 45.0, 75.0, 105.0]

const STONE: Color = Color(0.66, 0.62, 0.54)
const WALL: Color = Color(0.76, 0.70, 0.58)
const ROOF: Color = Color(0.42, 0.34, 0.25)
const SOIL: Color = Color(0.38, 0.30, 0.20)
const WATER: Color = Color(0.30, 0.48, 0.58)
const WOOD: Color = Color(0.36, 0.28, 0.20)

var _region: CampaignRegion = null
var _poi_labels: Array[Label3D] = []
var _house_positions: PackedVector3Array = PackedVector3Array()
var _acequia_points: PackedVector3Array = PackedVector3Array()
var _house_count: int = 0
var _arrabal_count: int = 0
var _interior_doors: Array[InteriorDoor] = []
var _dressing: DressingQueue = null


func _ready() -> void:
	_region = get_tree().get_first_node_in_group(&"campaign_region") as CampaignRegion
	if _region == null:
		push_error("CuscoBlockout: falta el terreno regional.")
		return
	_build_plaza()
	_build_houses()
	_build_arrabal()
	_build_interior_doors()
	_build_coricancha()
	_build_workshop()
	_poi_labels.append_array(CuscoTrade.build(self, _ground))
	_build_acequia()
	_dressing = DressingQueue.new()
	_dressing.name = "Dressing"
	add_child(_dressing)
	ArrabalArt.dress(self, _ground, _dressing)
	PlazaArt.dress(self, _ground, _dressing)
	FordArt.dress(self, _ground, _dressing)
	SanctuaryArt.dress(self, _ground, _dressing)
	TradeArt.dress(self, _ground, _dressing)
	FarmArt.dress(self, _ground, _dressing)
	WorkSiteArt.dress(self, _ground, _dressing)
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		NeighborhoodArt.dress(self, layout, _ground, _dressing)
	# Las pircas del arrabal se visten después: no entran en el lote.
	var keep: Array[Node] = find_children("Pirca*", "Node3D", false, false)
	keep.append_array(_interior_doors)
	_dressing.add(BlockoutBatch.merge.bind(self, keep))
	_dressing.start()


func get_house_count() -> int:
	return _house_count


func get_interior_doors() -> Array[InteriorDoor]:
	return _interior_doors


func get_arrabal_center() -> Vector2:
	return ARRABAL_CENTER


func get_arrabal_house_count() -> int:
	return _arrabal_count


## Centro de la abertura oeste de la pirca del arrabal, en coordenadas locales.
func get_arrabal_gate() -> Vector2:
	return ARRABAL_GATE


## Huellas en planta de todas las casas del sector, en coordenadas de mundo.
##
## Es estática porque el navmesh se hornea antes de que el sector se cargue:
## la planta sale de las mismas constantes que usa `_build_houses`.
## [param margin] ensancha cada huella por los cuatro lados.
static func house_footprints(origin: Vector3, margin: float = 0.0) -> Array[PackedVector3Array]:
	var centers: Array[Vector2] = []
	for x: float in HOUSE_X:
		for z: float in HOUSE_Z:
			if not _skip_cell(x, z):
				centers.append(Vector2(x, z))
	centers.append_array(ARRABAL_HOUSES)
	centers.append_array(WORKSHOP_HOUSES)
	var half: Vector2 = Vector2(HOUSE_SIZE.x, HOUSE_SIZE.z) * 0.5 + Vector2(margin, margin)
	var result: Array[PackedVector3Array] = []
	for center: Vector2 in centers:
		var footprint: PackedVector3Array = PackedVector3Array()
		for corner: Vector2 in [
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y)
		]:
			footprint.append(origin + Vector3(center.x + corner.x, 0.0, center.y + corner.y))
		result.append(footprint)
	return result


func get_house_positions() -> PackedVector3Array:
	return _house_positions


func get_acequia_points() -> PackedVector3Array:
	return _acequia_points


func get_poi_count() -> int:
	return _poi_labels.size()


func get_mesh_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()


func get_collision_count() -> int:
	return find_children("*", "StaticBody3D", true, false).size()


## Pircas de borde: inicio, fin y aberturas en metros desde el inicio.
static func arrabal_pircas() -> Array[Array]:
	var west: Vector2 = Vector2(ARRABAL_PIRCA_WEST_X, ARRABAL_CENTER.y - 42.0)
	var gate: float = ARRABAL_GATE.y - west.y
	var gates: Array[Vector2] = [Vector2(gate, gate) + Vector2(-0.5, 0.5) * ARRABAL_GATE_WIDTH]
	var north: Vector2 = Vector2(ARRABAL_PIRCA_NORTH_X.x, ARRABAL_PIRCA_NORTH_Z)
	var breach: Array[Vector2] = [ARRABAL_PIRCA_BREACH - Vector2(north.x, north.x)]
	var none: Array[Vector2] = []
	return [
		[west, west + Vector2(0.0, 84.0), gates],
		[north, Vector2(ARRABAL_PIRCA_NORTH_X.y, north.y), breach],
		[ARRABAL_PIRCA_EAST[0], ARRABAL_PIRCA_EAST[1], none],
	]


## Huellas de las pircas en el mundo, para el navmesh. Las entradas quedan
## libres; el tramo caído no, porque el jugador puede levantarlo.
static func pirca_footprints(origin: Vector3, margin: float) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	var half: float = ARRABAL_PIRCA_SIZE.x * 0.5 + margin
	for line: Array in arrabal_pircas():
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var gaps: Array[Vector2] = line[2]
		var along: Vector2 = from.direction_to(to)
		var side: Vector2 = along.orthogonal() * half
		var starts: Array[float] = [-margin]
		var ends: Array[float] = []
		for gap: Vector2 in gaps:
			if gap.y - gap.x < ARRABAL_GATE_WIDTH:
				continue
			ends.append(gap.x + margin)
			starts.append(gap.y - margin)
		ends.append(from.distance_to(to) + margin)
		for index: int in starts.size():
			var footprint: PackedVector3Array = PackedVector3Array()
			var near: Vector2 = from + along * starts[index]
			var far: Vector2 = from + along * ends[index]
			for corner: Vector2 in [near - side, far - side, far + side, near + side]:
				footprint.append(origin + Vector3(corner.x, 0.0, corner.y))
			result.append(footprint)
	return result


## Siguen el terreno por tramos: como caja recta quedaban enterradas en un
## extremo y a casi 3 m (oeste) y 4,6 m (norte) en el otro.
func _build_arrabal_pirca() -> void:
	for line: Array in arrabal_pircas():
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var gaps: Array[Vector2] = line[2]
		TerrainWall.build(self, from, to, ARRABAL_PIRCA_SIZE, STONE, _ground, gaps)


func _build_plaza() -> void:
	BlockoutKit.add_terrain_disk(
		self, PLAZA_RADIUS, 0.15, STONE, _ground, 96, 12, Vector2.ZERO, "PlazaCusco"
	)
	_add_label("POI-17 · Plaza del Cusco", Vector3(0.0, _ground(0.0, 0.0) + 3.5, 0.0))


func _build_houses() -> void:
	for x: float in HOUSE_X:
		for z: float in HOUSE_Z:
			if _skip_house(x, z):
				continue
			_house(x, z, HOUSE_SIZE)
	_add_label("POI-21 · Casa de un ayllu", Vector3(75.0, _ground(75.0, 75.0) + 4.0, 75.0))


func _house(x: float, z: float, size: Vector3) -> void:
	var ground: float = _max_ground(x, z, size)
	var low: float = BlockoutKit.min_ground(_ground, x, z, Vector3(size.x + 0.4, 0.0, size.z + 0.4))
	var base_height: float = maxf(ground - low + 0.3, 0.5)
	BlockoutKit.add_box(
		self,
		Vector3(size.x + 0.4, base_height, size.z + 0.4),
		Vector3(x, ground - base_height * 0.5 + 0.15, z),
		STONE,
		false,
		Basis.IDENTITY,
		"Foundation"
	)
	BlockoutKit.add_box(
		self, size, Vector3(x, ground + size.y * 0.5, z), WALL, true, Basis.IDENTITY, "Casa"
	)
	BlockoutKit.add_box(
		self,
		Vector3(size.x + 0.8, 0.35, size.z + 0.7),
		Vector3(x, ground + size.y + 0.175, z),
		ROOF,
		false,
		Basis.IDENTITY,
		"Techo"
	)
	_house_positions.append(Vector3(x, ground, z))
	_house_count += 1


func _build_arrabal() -> void:
	BlockoutKit.add_terrain_disk(
		self, ARRABAL_PLAZA_RADIUS, 0.15, STONE, _ground, 64, 8, ARRABAL_CENTER, "PlazaArrabal"
	)
	var lane: PackedVector3Array = PackedVector3Array(
		[
			Vector3(ARRABAL_CENTER.x, 0.0, -58.0),
			Vector3(ARRABAL_CENTER.x, 0.0, -92.0),
		]
	)
	BlockoutKit.add_ribbon(self, lane, _ground, 4.0, SOIL, 0.10)
	for point: Vector2 in ARRABAL_HOUSES:
		_house(point.x, point.y, HOUSE_SIZE)
		_arrabal_count += 1
	_build_arrabal_pirca()
	_add_label(
		"POI-23 · Arrabal de Chocos-chacona",
		Vector3(
			ARRABAL_CENTER.x, _ground(ARRABAL_CENTER.x, ARRABAL_CENTER.y) + 3.5, ARRABAL_CENTER.y
		)
	)


func _build_interior_doors() -> void:
	var home: InteriorDoor = _add_interior_door(-88.0, -117.95, &"home", true)
	home.caption_key = &"PCH_HOME_DOOR"
	home.anchor_id = &"casa"
	_add_interior_door(-136.0, -117.95, &"authority")
	_add_interior_door(60.0, -52.95, &"workshop")
	var ayllu: InteriorDoor = _add_interior_door(75.0, 77.05, &"home")
	ayllu.caption_key = &"PCH_S01_CASA_AYLLU"
	ayllu.anchor_id = &"casa_ayllu"


func _add_interior_door(
	x: float, z: float, dressing: StringName, player_home: bool = false
) -> InteriorDoor:
	var door: InteriorDoor = InteriorDoor.new()
	door.dressing = dressing
	door.player_home = player_home
	door.position = Vector3(x, _ground(x, z), z)
	add_child(door)
	_interior_doors.append(door)
	return door


func _build_coricancha() -> void:
	_poi_labels.append(CuscoSanctuary.build(self, _ground))


func _build_workshop() -> void:
	for point: Vector2 in WORKSHOP_HOUSES:
		_house(point.x, point.y, HOUSE_SIZE)
	var ground: float = _ground(67.0, -40.0)
	_add_label("POI-20 · Taller textil", Vector3(67.0, ground + 4.0, -40.0))


func _build_acequia() -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for point: Vector2 in CuscoCanal.AXIS:
		points.append(Vector3(point.x, 0.0, point.y))
	_acequia_points = points
	var mesh: MeshInstance3D = BlockoutKit.add_ribbon(self, points, _ground, 2.4, WATER, 0.10)
	mesh.name = "AcequiaUrbana"
	mesh.material_override = SurfaceMaterials.water_material()


static func _skip_cell(x: float, z: float) -> bool:
	if Vector2(x, z).length() < 42.0:
		return true
	if x < -35.0 and z < 0.0:
		return true
	if x > -95.0 and x < -40.0 and z > 40.0 and z < 85.0:
		return true
	if x > 40.0 and x < 85.0 and z < -30.0 and z > -70.0:
		return true
	if x > 85.0 and z < -60.0:
		return true
	return false


func _skip_house(x: float, z: float) -> bool:
	return _skip_cell(x, z)


func _add_label(text: String, label_position: Vector3) -> void:
	_poi_labels.append(BlockoutKit.add_label(self, text, label_position))


func _ground(x: float, z: float) -> float:
	if _region == null:
		return global_position.y
	return _region.height_at(global_position.x + x, global_position.z + z)


func _max_ground(x: float, z: float, size: Vector3) -> float:
	var heights: Array[float] = [
		_ground(x, z),
		_ground(x - size.x * 0.5, z - size.z * 0.5),
		_ground(x + size.x * 0.5, z - size.z * 0.5),
		_ground(x - size.x * 0.5, z + size.z * 0.5),
		_ground(x + size.x * 0.5, z + size.z * 0.5),
	]
	var maximum: float = heights[0]
	for height: float in heights:
		maximum = maxf(maximum, height)
	return maximum
