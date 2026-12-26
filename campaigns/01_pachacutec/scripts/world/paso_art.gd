class_name PasoArt
extends SlopeArt
## Aspecto del paso: peñas, nieve vieja, montones de piedra junto al camino,
## refugio, mirador y altar.
##
## El lugar es ficticio (GN). Muros, techo y paja son reconstrucción (R): PCH-007
## y PCH-013.

const LAYOUT: NeighborhoodLayout = preload(
	"res://campaigns/01_pachacutec/data/barrios/s5_paso.tres"
)
const SHELTER_FILE: String = "pch_shelter"
const SHELTER_ROOF: float = 1.4
## Afloramientos en lo más empinado: x, z y radio.
const OUTCROPS: Array[Vector3] = [
	Vector3(-122.0, -18.0, 7.0),
	Vector3(-112.0, 58.0, 9.0),
	Vector3(-62.0, -98.0, 8.0),
	Vector3(-14.0, -92.0, 9.0),
	Vector3(46.0, -72.0, 7.0),
	Vector3(52.0, -96.0, 9.0),
	Vector3(-96.0, 104.0, 7.0),
	Vector3(-48.0, -24.0, 5.0),
	Vector3(133.0, 48.0, 5.0),
	Vector3(-34.0, -116.0, 15.0),
	Vector3(78.0, -122.0, 12.0),
	Vector3(-140.0, 32.0, 13.0),
	Vector3(-118.0, -102.0, 13.0),
]
## Montones que marcan el camino.
const CAIRNS: Array[Vector2] = [
	Vector2(39.0, 15.0),
	Vector2(-40.0, -70.5),
	Vector2(-90.0, -42.0),
	Vector2(-146.0, -34.0),
	Vector2(-57.0, 21.5),
	Vector2(85.0, 37.5),
	Vector2(101.0, 9.0),
	Vector2(107.5, -50.0),
]
const BOULDERS: int = 150
## Aire entre el camino y el centro de una peña: por aquí pasa la embajada.
const WAY_CLEARANCE: float = 3.2
const SNOW_COUNT: int = 26

## Cantos de los montones y cascajo de las peñas: se dibujan juntos.
var _heaped: Array[Transform3D] = []


## Deja en [param queue] el vestido de [param pass_site].
static func dress(pass_site: PasoBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: PasoArt = PasoArt.new()
	art.name = "PasoArt"
	art._ground = ground
	art._rng.seed = 505
	pass_site.add_child(art)
	art._rocks.name = "Rocks"
	art._rocks.chunk = LAYOUT.area.size.x
	art._rocks.corner = LAYOUT.area.position
	art.add_child(art._rocks)
	var layout: NeighborhoodLayout = LAYOUT.duplicate() as NeighborhoodLayout
	layout.clearings = art._clearings()
	var shelter: Array[NeighborhoodArt.Building] = [_shelter()]
	var homes: NeighborhoodArt = NeighborhoodArt.dress(pass_site, layout, ground, queue, shelter)
	art._nature = homes.get_node("Nature") as ArrabalNature
	for task: Callable in [
		art._build_outcrops,
		art._build_altar,
		art._build_mirador,
		art._build_cairns,
		art._furnish_shelter.bind(pass_site),
		art._scatter_boulders.bind(LAYOUT.area, BOULDERS, WAY_CLEARANCE),
		art._lay_snow,
		art._rocks.build.bind(queue),
	]:
		queue.add(task)


static func _shelter() -> NeighborhoodArt.Building:
	var shelter: NeighborhoodArt.Building = NeighborhoodArt.Building.new()
	shelter.file = SHELTER_FILE
	shelter.at = PasoBlockout.REFUGE
	shelter.size = PasoBlockout.REFUGE_SIZE
	shelter.turn = PI
	shelter.rise = SHELTER_ROOF
	return shelter


func _clearings() -> PackedVector3Array:
	var refuge: Vector2 = PasoBlockout.REFUGE
	var result: PackedVector3Array = PackedVector3Array([Vector3(refuge.x, refuge.y, 4.2)])
	for cairn: Vector2 in CAIRNS:
		result.append(Vector3(cairn.x, cairn.y, 1.2))
	return result


## Peñas en fila de través a la ladera, con bloques y cascajo caídos debajo.
func _build_outcrops() -> void:
	for place: Vector3 in OUTCROPS:
		var center: Vector2 = Vector2(place.x, place.y)
		var fall: Vector2 = -_slope(center).normalized()
		var turn: float = -fall.angle() + PI * 0.5
		var along: float = -place.z
		while along < place.z:
			var at: Vector2 = (
				center + fall.orthogonal() * along + fall * _rng.randf_range(-1.6, 1.6)
			)
			var edge: float = 1.0 - 0.45 * absf(along) / place.z
			var tall: bool = _rng.randf() < 0.35
			var rock: RockPile.Rock = RockPile.Rock.TOWER if tall else RockPile.Rock.CRAG
			var size: float = _rng.randf_range(0.75, 1.5) * edge
			along += _rng.randf_range(1.8, 3.6)
			if not _nature.is_free(at, WAY_CLEARANCE):
				continue
			_lay(rock, at, size, 0.38, turn + _rng.randf_range(-0.5, 0.5))
		for _i: int in ceili(place.z * 1.6):
			var down: float = place.z * lerpf(0.2, 1.5, _rng.randf())
			var side: float = _rng.randf_range(-place.z, place.z)
			var at: Vector2 = center + fall * down + fall.orthogonal() * side
			var rock: RockPile.Rock = RockPile.Rock.BLOCK
			if not _nature.is_free(at, BOULDER_CLEARANCE):
				continue
			_lay(
				rock if _rng.randf() < 0.5 else RockPile.Rock.SMALL,
				at,
				_rng.randf_range(0.4, 1.1),
				0.3
			)
		var foot: Vector2 = center + fall * place.z * 0.7
		_heaped.append_array(_chips(foot, place.z, 70, Vector3.ZERO))


## Una piedra larga en pie, cercada de cantos, con ofrendas delante.
func _build_altar() -> void:
	var at: Vector2 = PasoBlockout.ALTAR + Vector2(0.0, 1.4)
	_rocks.add(
		RockPile.Rock.TOWER,
		_on_ground(at, -0.7),
		Vector3(0.05, 0.5, -0.05),
		Vector3(0.42, 0.74, 0.40)
	)
	_lay_flat(at + Vector2(0.0, -1.5), 0.1)
	for step: int in 15:
		var angle: float = TAU * float(step) / 15.0
		if absf(angle_difference(angle, -PI * 0.5)) < 0.5:
			continue
		var spot: Vector2 = PasoBlockout.ALTAR + Vector2.from_angle(angle) * 3.7
		_lay(RockPile.Rock.SMALL, spot, _rng.randf_range(0.45, 0.85), 0.3)
	_put("pch_offering_shrine.glb", PasoBlockout.ALTAR + Vector2(1.7, 0.4), 2.6, 1.2)
	_put("pch_offering_gift.glb", PasoBlockout.ALTAR + Vector2(-1.3, -0.3), 0.6, 1.0)
	_put(ArrabalArt.JAR, PasoBlockout.ALTAR + Vector2(-1.8, 0.6), 0.3, 1.4)
	_pile_stones(PasoBlockout.ALTAR + Vector2(-2.6, 3.0), 1.25, 1.15)


## Parapeto de pirca, que pone el trazado, entre dos peñas, y una losa de asiento.
func _build_mirador() -> void:
	var at: Vector2 = PasoBlockout.MIRADOR
	_lay(RockPile.Rock.CRAG, at + Vector2(1.6, -7.0), 0.85, 0.3, 1.2)
	_lay(RockPile.Rock.TOWER, at + Vector2(-1.4, -7.6), 0.55, 0.3, 0.4)
	_lay(RockPile.Rock.BLOCK, at + Vector2(3.6, -6.0), 1.1, 0.3)
	_lay_flat(at + Vector2(-1.2, -3.3), 0.3)


## Losa baja. Sale de un bloque: otro modelo costaría cinco llamadas de dibujo.
func _lay_flat(at: Vector2, turn: float) -> void:
	var spot: Vector3 = _on_ground(at, -0.12)
	_rocks.add(RockPile.Rock.BLOCK, spot, Vector3(0.0, turn, 0.0), Vector3(1.25, 0.42, 1.1))


func _build_cairns() -> void:
	for cairn: Vector2 in CAIRNS:
		_pile_stones(cairn, _rng.randf_range(0.6, 0.8), _rng.randf_range(0.8, 1.15))
	var heaps: MultiMeshInstance3D = DryStone.loose(_heaped, Vector3.ZERO, _rng, 0.9, 1.3)
	heaps.name = "Cairns"
	heaps.visibility_range_end = 0.0
	add_child(heaps)


## Montón de cantos, que choca como un cono.
func _pile_stones(at: Vector2, radius: float, height: float) -> void:
	var origin: Vector3 = _on_ground(at, 0.0)
	var level: float = 0.0
	while level < height:
		var reach: float = radius * pow(1.0 - level / (height * 1.06), 0.8)
		var size: float = lerpf(0.42, 0.24, level / height)
		var around: int = maxi(ceili(TAU * reach / (size * 0.85)), 1)
		for step: int in around:
			var angle: float = TAU * (float(step) + _rng.randf() * 0.5) / float(around)
			var away: Vector2 = Vector2.from_angle(angle) * reach
			var under: float = _height(at + away) - origin.y
			var spot: Vector3 = Vector3(
				away.x, lerpf(under, 0.0, level / height) + level + size * 0.2, away.y
			)
			var turn: Basis = Basis.from_euler(
				Vector3(
					_rng.randf_range(-0.25, 0.25), _rng.randf() * TAU, _rng.randf_range(-0.25, 0.25)
				)
			)
			var shape: Vector3 = Vector3(1.35, 0.62, 1.0) * size * _rng.randf_range(0.8, 1.25)
			_heaped.append(Transform3D(turn * Basis.from_scale(shape), origin + spot))
		level += size * 0.42
	var cone: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	var points: PackedVector3Array = PackedVector3Array([Vector3.UP * height])
	for step: int in 8:
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / 8.0) * radius
		points.append(Vector3(way.x, -0.3, way.y))
	cone.points = points
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	shape_node.shape = cone
	var body: StaticBody3D = StaticBody3D.new()
	body.position = origin
	body.add_child(shape_node)
	FootstepFloors.mark_stone(body)
	add_child(body)


## Lo que deja quien pasa: fogón, leña, un cántaro y una manta.
func _furnish_shelter(pass_site: PasoBlockout) -> void:
	var level: float = pass_site.refuge_floor() - global_position.y
	for item: Array in [
		["pch_prop_hearth", Vector2(-1.7, 0.2), 0.4, 1.0],
		["pch_prop_firewood", Vector2(-2.0, 1.4), 1.5, 1.0],
		["pch_prop_jar", Vector2(2.0, -0.9), 0.3, 1.5],
		["pch_prop_blanket", Vector2(1.0, 1.1), 0.1, 1.0],
	]:
		var file: String = item[0]
		var offset: Vector2 = item[1]
		var turn: float = item[2]
		var size: float = item[3]
		var prop: MeshInstance3D = _put(file, PasoBlockout.REFUGE + offset, turn, size)
		prop.position.y = level


func _lay_snow() -> void:
	var places: PackedVector3Array = SnowPatches.pick(
		LAYOUT.area.grow(-10.0), SNOW_COUNT, _ground, _nature.is_free, _rng
	)
	var snow: SnowPatches = SnowPatches.new()
	snow.name = "Snow"
	add_child(snow)
	snow.build(places, _ground, global_position.y, _rng)
