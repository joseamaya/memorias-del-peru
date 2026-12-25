class_name LlactaArt
extends Node3D
## Aspecto de la llacta del valle: casas de piedra y paja, plaza de tierra, corral
## de pirca, manantial, telares, quema de loza, huerto y fogón.
##
## Las casas, los materiales y la plaza son los del Cusco. No cambia lo jugable: la
## colisión, los puntos de interés y las huellas siguen siendo de [LlactaBlockout].
## Solo se añaden los troncos de unas queñuas.
## Reconstrucción (R): PCH-006, PCH-007, PCH-010, PCH-016, PCH-019 y PCH-021.

const LAYOUT: NeighborhoodLayout = preload(
	"res://campaigns/01_pachacutec/data/barrios/s3_llacta.tres"
)
## Piezas de la maqueta que quedan ocultas.
const HIDDEN: Array[String] = [
	"Casa", "Techo", "Foundation", "Telar", "TelarViga", "Huerto", "Cylinder", "Ribbon", "Agua"
]
## Calle que pasa por delante de las casas de fuera.
const LANE_RADIUS: float = 28.6
const LANE_STEPS: int = 30
## Ángulos por los que la calle baja a la plaza, además de los caminos.
const LANE_SPURS: Array[float] = [0.0, 95.0, 180.0, 265.0, 325.0]
const DOOR_YARD: float = 4.0
const SPRING: Vector2 = Vector2(55.0, 45.0)
const SPRING_RADIUS: float = 1.9
const KILN: Vector2 = Vector2(35.0, 58.0)
const HEARTH: Vector2 = Vector2(10.0, 16.0)
## Telares: x, z y giro en grados. La maqueta lo tenía dentro de una casa.
const LOOMS: Array[Vector3] = [Vector3(27.4, -21.0, 40.0), Vector3(29.4, -18.8, 52.0)]
const STONE_TONE: float = 0.72
const STONES_VISIBLE_TO: float = 90.0
const PROPS_VISIBLE_TO: float = 45.0
const ASH: Color = Color(0.13, 0.12, 0.11)

var _ground: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Oculta ya la maqueta de [param town] y deja el vestido en [param queue]. Se
## llama antes de fusionarla.
static func dress(town: LlactaBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: LlactaArt = LlactaArt.new()
	art.name = "LlactaArt"
	art._ground = ground
	art._rng.seed = 306
	town.add_child(art)
	_hide(town)
	var layout: NeighborhoodLayout = LAYOUT.duplicate() as NeighborhoodLayout
	layout.trails = lanes()
	layout.yards = _yards()
	var plaza: MeshInstance3D = town.get_node("Plaza") as MeshInstance3D
	var center: Vector2 = Vector2(town.global_position.x, town.global_position.z)
	plaza.material_override = SurfaceMaterials.plaza_material(center, LlactaBlockout.PLAZA_RADIUS)
	var channel: PackedVector2Array = PackedVector2Array()
	for point: Vector3 in town.get_acequia_points():
		channel.append(Vector2(point.x, point.z))
	# El agua sale del manantial, no de su centro.
	channel[0] = channel[0].move_toward(channel[1], SPRING_RADIUS)
	layout.clearings = _clearings(channel)
	NeighborhoodArt.dress(town, layout, ground, queue, houses())
	PlazaArt.dress_town(
		town, LlactaBlockout.PLAZA_RADIUS, _region_trails(center), channel, ground, queue
	)
	queue.add(art._cover_corral.bind(town.get_corral_walls()))
	for task: Callable in [art._build_spring, art._build_kiln, art._build_hearth, art._build_looms]:
		queue.add(task)


static func _hide(town: LlactaBlockout) -> void:
	for node: Node in town.get_children():
		if not str(node.get_meta(&"blockout_kind", "")) in HIDDEN:
			continue
		if node is MeshInstance3D:
			(node as MeshInstance3D).visible = false
		for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visible = false


## Sitio de cada casa: ángulo en grados y distancia a la plaza. La última es la de
## la familia.
static func _places() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for angle: float in LlactaBlockout.OUTER_ANGLES:
		result.append(Vector2(angle, LlactaBlockout.OUTER_RADIUS))
	for angle: float in LlactaBlockout.INNER_ANGLES:
		result.append(Vector2(angle, LlactaBlockout.INNER_RADIUS))
	result.append(Vector2(0.0, LlactaBlockout.OUTER_RADIUS + 2.0))
	return result


## Las casas miran a la plaza.
static func houses() -> Array[NeighborhoodArt.Building]:
	var result: Array[NeighborhoodArt.Building] = []
	var places: Array[Vector2] = _places()
	for index: int in places.size():
		var family: bool = index == places.size() - 1
		var house: NeighborhoodArt.Building = NeighborhoodArt.Building.new()
		house.file = ArrabalArt.HOUSE_FILES[(index * 2 + index / 5) % 3].get_basename()
		house.at = _polar(places[index].x, places[index].y)
		house.size = LlactaBlockout.CASA_RUMI_SIZE if family else LlactaBlockout.HOUSE_SIZE
		house.turn = -deg_to_rad(places[index].x) - PI * 0.5
		house.grow = house.size.x / CuscoBlockout.HOUSE_SIZE.x
		house.rise = NeighborhoodArt.HOUSE_ROOF * house.grow
		result.append(house)
	return result


## La calle, sus bajadas a la plaza y el paso de cada puerta.
static func lanes() -> Array[PackedVector2Array]:
	var lane: PackedVector2Array = PackedVector2Array()
	for step: int in LANE_STEPS + 1:
		var angle: float = 360.0 * float(step) / float(LANE_STEPS)
		lane.append(_polar(angle, _lane_radius(angle)))
	var result: Array[PackedVector2Array] = [lane]
	var edge: float = LlactaBlockout.PLAZA_RADIUS - 1.0
	for angle: float in LANE_SPURS:
		# Junto a una casa de dentro, la bajada la rodea.
		var clear: float = angle + (14.0 if angle in LlactaBlockout.INNER_ANGLES else 0.0)
		result.append(
			PackedVector2Array([_polar(clear, _lane_radius(clear)), _polar(clear - 4.0, edge)])
		)
	for place: Vector2 in _places():
		var door: Vector2 = _polar(place.x, _door_radius(place))
		var inner: bool = place.y < LANE_RADIUS
		var to: Vector2 = _polar(place.x + 3.0, edge if inner else _lane_radius(place.x + 3.0))
		result.append(PackedVector2Array([door, to]))
	return result


## La calle no es un círculo perfecto, pero no llega a tocar ninguna casa.
static func _lane_radius(angle: float) -> float:
	var turn: float = deg_to_rad(angle)
	return LANE_RADIUS + 0.7 * sin(turn * 3.0 + 0.8) + 0.4 * sin(turn * 7.0)


static func _yards() -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for place: Vector2 in _places():
		var at: Vector2 = _polar(place.x, _door_radius(place) - 0.6)
		result.append(Vector3(at.x, at.y, DOOR_YARD))
	var corral: Vector2 = LlactaBlockout.CORRAL_CENTER
	result.append(Vector3(corral.x, corral.y, LlactaBlockout.CORRAL_SIDE * 0.5))
	result.append(Vector3(HEARTH.x, HEARTH.y, 3.0))
	result.append(Vector3(KILN.x, KILN.y, 4.4))
	result.append(Vector3(LOOMS[0].x + 0.6, LOOMS[0].y + 1.4, 3.6))
	# Al lado y no debajo: la tierra asomaba sobre el agua.
	result.append(Vector3(SPRING.x - 4.6, SPRING.y + 0.6, 2.6))
	return result


## Plaza, manantial y acequia: ahí no crece paja.
static func _clearings(channel: PackedVector2Array) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array(
		[
			Vector3(0.0, 0.0, LlactaBlockout.PLAZA_RADIUS),
			Vector3(SPRING.x, SPRING.y, SPRING_RADIUS + 0.7)
		]
	)
	for index: int in range(channel.size() - 1):
		var steps: int = ceili(channel[index].distance_to(channel[index + 1]) / 2.0)
		for step: int in steps:
			var at: Vector2 = channel[index].lerp(channel[index + 1], float(step) / float(steps))
			if LAYOUT.area.has_point(at):
				result.append(Vector3(at.x, at.y, 1.5))
	return result


static func _door_radius(place: Vector2) -> float:
	return place.y - LlactaBlockout.HOUSE_SIZE.z * 0.5 - 0.3


static func _polar(angle_degrees: float, radius: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(angle_degrees)) * radius


static func _region_trails(center: Vector2) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = lanes().slice(1)
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var flat: PackedVector2Array = PackedVector2Array()
		for point: Vector3 in (load(path) as CampaignRoute).points:
			flat.append(Vector2(point.x, point.z) - center)
		result.append(flat)
	return result


## Piedras sueltas sobre los muros del corral, que ya siguen el terreno.
func _cover_corral(walls: Array[Node3D]) -> void:
	var sides: Array[PackedVector2Array] = LlactaBlockout.corral_sides()
	for index: int in walls.size():
		var side: PackedVector2Array = sides[index]
		DryStone.dress(walls[index], side[0], side[1], LlactaBlockout.CORRAL_WALL, _ground)


## Agua a nivel dentro de un cerco de piedras; el de ladera abajo es más alto.
func _build_spring() -> void:
	var level: float = -INF
	for step: int in 12:
		level = maxf(level, _on_ground(SPRING + _polar(step * 30.0, SPRING_RADIUS), 0.0).y)
	level += 0.04
	var flat: Callable = func(_x: float, _z: float) -> float: return level
	var water: ArrayMesh = ArrayMesh.new()
	water.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, BlockoutKit.disk_arrays(SPRING_RADIUS, 0.0, flat, 32, 2, SPRING)
	)
	var pool: MeshInstance3D = MeshInstance3D.new()
	pool.name = "SpringWater"
	pool.set_meta(&"blockout_kind", "Acequia")
	pool.mesh = water
	pool.material_override = SurfaceMaterials.water_material()
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	_ring("SpringStones", SPRING, SPRING_RADIUS + 0.2, level + 0.2)
	_put(ArrabalArt.JAR, SPRING + Vector2(-2.6, 1.0), 0.4, 1.7)
	_put(ArrabalArt.JAR, SPRING + Vector2(-2.3, 1.7), 2.1, 1.3)


## Loza cocida a cielo abierto: ceniza, leña y vasijas dentro de un cerco bajo.
func _build_kiln() -> void:
	_ash("KilnAsh", KILN, 1.7)
	_ring("KilnStones", KILN, 1.9, NAN)
	for index: int in 7:
		var at: Vector2 = KILN + _polar(float(index) * 51.0, 0.95 if index < 6 else 0.0)
		_put(ArrabalArt.JAR, at, float(index), 1.5 + 0.12 * float(index % 3))
	for turn: float in [0.0, 1.3, 2.4]:
		_put(ArrabalArt.FIREWOOD, KILN + Vector2(-3.0, 1.2 - turn), turn, 1.1)


func _build_hearth() -> void:
	_ash("HearthAsh", HEARTH, 1.2)
	_put("pch_prop_hearth.glb", HEARTH, 0.4, 1.5)
	_put("pch_prop_pot.glb", HEARTH + Vector2(1.3, 0.6), 0.0, 1.5)
	_put(ArrabalArt.FIREWOOD, HEARTH + Vector2(-1.7, -0.8), 0.7, 1.0)
	_put(ArrabalArt.JAR, HEARTH + Vector2(1.6, -0.5), 1.0, 1.7)
	var smoke: HearthSmoke = HearthSmoke.new()
	smoke.position = _on_ground(HEARTH, 0.6)
	add_child(smoke)


func _build_looms() -> void:
	for loom: Vector3 in LOOMS:
		_put("pch_loom.glb", Vector2(loom.x, loom.y), deg_to_rad(loom.z), 1.0)
	var side: Vector2 = Vector2(LOOMS[0].x, LOOMS[0].y)
	_put("pch_prop_wool.glb", side + Vector2(-0.9, 0.9), 0.5, 1.0)
	_put("pch_prop_basket.glb", side + Vector2(0.9, 1.7), 0.0, 1.0)


## Cerco de piedras hincadas. Llegan todas a [param crown]; sin él, cada una
## levanta lo suyo sobre su suelo.
func _ring(title: String, center: Vector2, radius: float, crown: float) -> void:
	var origin: Vector3 = _on_ground(center, 0.0)
	var stones: Array[Transform3D] = []
	var angle: float = 0.0
	while angle < TAU - 0.08:
		var wide: float = _rng.randf_range(0.4, 0.75)
		var at: Vector2 = center + Vector2.from_angle(angle + wide * 0.5 / radius) * radius
		angle += wide * 0.94 / radius
		var foot: Vector3 = _on_ground(at, -0.18)
		var top: float = foot.y + 0.5 if is_nan(crown) else maxf(crown, foot.y + 0.4)
		top += _rng.randf_range(-0.05, 0.07)
		var turn: Basis = Basis(Vector3.UP, -(at - center).angle() + PI * 0.5)
		turn *= Basis.from_scale(Vector3(wide, top - foot.y, _rng.randf_range(0.36, 0.5)))
		foot.y = (foot.y + top) * 0.5
		stones.append(Transform3D(turn, foot - origin))
	var cover: MultiMeshInstance3D = DryStone.loose(stones, origin, _rng, STONE_TONE)
	cover.name = title
	cover.visibility_range_end = STONES_VISIBLE_TO
	add_child(cover)


func _ash(title: String, center: Vector2, radius: float) -> void:
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, BlockoutKit.disk_arrays(radius, 0.13, _ground, 20, 2, center)
	)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", "Ribbon")
	piece.mesh = mesh
	piece.material_override = SurfaceMaterials.layer_material(SurfaceMaterials.Layer.SOIL, ASH)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visibility_range_end = STONES_VISIBLE_TO
	add_child(piece)


func _put(file: String, at: Vector2, turn: float, size: float) -> void:
	var prop: MeshInstance3D = PropModel.open(file.get_basename())
	prop.set_meta(&"blockout_kind", "Enser")
	prop.position = _on_ground(at, -PropModel.SINK)
	prop.rotation.y = turn
	prop.scale = Vector3.ONE * size
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.visibility_range_end = PROPS_VISIBLE_TO
	add_child(prop, true)


func _on_ground(at: Vector2, lift: float) -> Vector3:
	var height: float = _ground.call(at.x, at.y)
	return Vector3(at.x, height + lift, at.y)
