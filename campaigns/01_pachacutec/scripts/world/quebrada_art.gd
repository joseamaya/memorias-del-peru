class_name QuebradaArt
extends Node3D
## Aspecto de la quebrada alta: peñas, queñual, arroyo con su salto, cueva con
## ofrendas, cantera, andenes de papa y refugio de pastores.
##
## Las rocas y los andenes traen su colisión. El lugar es ficticio (GN); casa,
## andenes y plantas, reconstrucción (R): PCH-007, PCH-008, PCH-012 y PCH-013.

const LAYOUT: NeighborhoodLayout = preload(
	"res://campaigns/01_pachacutec/data/barrios/s4_quebrada.tres"
)
const CAVE: Vector2 = Vector2(-113.0, -56.0)
const QUARRY: Vector2 = Vector2(80.0, 39.0)
const REFUGE_TURN: float = PI
const HUT_FILE: String = "pch_kitchen_b"
const PROPS_VISIBLE_TO: float = 45.0
## Rocas sueltas por toda la ladera.
const BOULDERS: int = 170
const BOULDER_CLEARANCE: float = 1.4

var _ground: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rocks: RockPile = RockPile.new()
var _nature: ArrabalNature = null


## Deja en [param queue] el vestido de [param gorge].
static func dress(
	gorge: QuebradaBlockout,
	ground: Callable,
	region: CampaignRegion,
	terraces: ContourTerraces,
	queue: DressingQueue
) -> void:
	var art: QuebradaArt = QuebradaArt.new()
	art.name = "QuebradaArt"
	art._ground = ground
	art._rng.seed = 404
	gorge.add_child(art)
	art._rocks.name = "Rocks"
	art.add_child(art._rocks)
	var water: QuebradaWater = QuebradaWater.new()
	water.name = "Water"
	art.add_child(water)
	water.enqueue(ground, region, queue)
	terraces.enqueue(queue)
	var layout: NeighborhoodLayout = LAYOUT.duplicate() as NeighborhoodLayout
	layout.clearings = terraces.clearings() + art._clearings(water)
	var hut: Array[NeighborhoodArt.Building] = [_refuge()]
	var homes: NeighborhoodArt = NeighborhoodArt.dress(gorge, layout, ground, queue, hut)
	art._nature = homes.get_node("Nature") as ArrabalNature
	for task: Callable in [
		art._build_fall_rocks,
		art._build_cave,
		art._build_quarry,
		art._line_stream.bind(water),
		art._scatter_boulders,
		art._rocks.build.bind(queue),
	]:
		queue.add(task)


static func _refuge() -> NeighborhoodArt.Building:
	var hut: NeighborhoodArt.Building = NeighborhoodArt.Building.new()
	hut.file = HUT_FILE
	hut.at = QuebradaBlockout.REFUGE
	hut.size = QuebradaBlockout.REFUGE_SIZE
	hut.turn = REFUGE_TURN
	hut.grow = hut.size.x / NeighborhoodLayout.HUT_SIZE.x
	hut.rise = NeighborhoodArt.HUT_ROOF * hut.grow
	return hut


func _clearings(water: QuebradaWater) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array(
		[
			Vector3(QuebradaWater.POOL.x, QuebradaWater.POOL.y, QuebradaWater.POOL_RADIUS + 1.0),
			Vector3(CAVE.x, CAVE.y, 5.5),
			Vector3(QUARRY.x, QUARRY.y, 7.0),
		]
	)
	for course: PackedVector2Array in [
		PackedVector2Array(QuebradaWater.UPPER), water.lower_course()
	]:
		for index: int in range(course.size() - 1):
			if not LAYOUT.area.has_point(course[index]):
				break
			var steps: int = ceili(course[index].distance_to(course[index + 1]) / 2.5)
			for step: int in steps:
				var at: Vector2 = course[index].lerp(course[index + 1], float(step) / float(steps))
				result.append(Vector3(at.x, at.y, 1.5))
	return result


## Pared del salto: peñas donde el corte es más empinado, un labio por el que
## salta el agua y un cerco de bloques en la poza.
func _build_fall_rocks() -> void:
	var pool: Vector2 = QuebradaWater.POOL
	_cover_cliff(pool, 17.0, Rect2(-8.0, -76.0, 40.0, 18.0), 1.05, Rect2(10.8, -70.0, 3.6, 10.5))
	var x: float = QuebradaWater.FALL_X
	var level: float = _height(pool) + 0.32
	# Labio, repisa del medio y fondo de cada caída.
	_rock(RockPile.Rock.SLAB, Vector3(x, level + 10.8, -60.7), Vector3(0.0, 0.2, 0.0), 0.95)
	_rock(RockPile.Rock.CRAG, Vector3(x + 0.4, level + 6.4, -61.8), Vector3(0.0, 0.3, 0.0), 1.15)
	_rock(RockPile.Rock.SLAB, Vector3(x - 0.2, level + 4.7, -64.6), Vector3(0.0, 1.8, 0.0), 0.85)
	_rock(RockPile.Rock.CRAG, Vector3(x, level + 0.4, -65.6), Vector3(0.0, 2.9, 0.0), 1.2)
	for step: int in 20:
		var angle: float = TAU * float(step) / 20.0 + _rng.randf_range(-0.08, 0.08)
		var at: Vector2 = pool + Vector2.from_angle(angle) * (QuebradaWater.POOL_RADIUS + 0.1)
		if at.distance_to(QuebradaWater.OUTLET) < 1.5 or absf(at.x - x) < 1.2 and at.y > pool.y:
			continue
		_lay(RockPile.Rock.SMALL, at, _rng.randf_range(0.7, 1.35), 0.35)


## Dos peñas a los lados, otras al fondo y una losa encima: se entra por el este.
func _build_cave() -> void:
	var base: float = _height(CAVE)
	_cover_cliff(CAVE, 15.0, Rect2(-128.0, -72.0, 14.0, 32.0), 1.0, Rect2())
	for side: float in [-1.0, 1.0]:
		var flank: Vector3 = Vector3(CAVE.x - 1.0, base - 0.5, CAVE.y + side * 4.1)
		_rock(RockPile.Rock.CRAG, flank, Vector3(0.0, 1.6 + side, side * 0.1), 1.05)
		var mouth: Vector3 = Vector3(CAVE.x + 2.2, base - 0.6, CAVE.y + side * 4.3)
		_rock(RockPile.Rock.CRAG, mouth, Vector3(0.0, 0.4 * side, side * 0.16), 0.9)
	_rock(
		RockPile.Rock.CRAG, Vector3(CAVE.x - 5.6, base - 0.4, CAVE.y), Vector3(0.0, 1.5, 0.0), 1.35
	)
	_rock(
		RockPile.Rock.SLAB,
		Vector3(CAVE.x - 2.6, base + 2.95, CAVE.y),
		Vector3(0.0, 1.4, -0.08),
		1.7
	)
	_rock(
		RockPile.Rock.SLAB,
		Vector3(CAVE.x + 1.2, base + 2.75, CAVE.y),
		Vector3(0.05, 1.7, 0.1),
		1.45
	)
	_put("pch_offering_shrine.glb", CAVE + Vector2(-2.9, 0.0), PI * 0.5, 1.5)
	_put("pch_offering_gift.glb", CAVE + Vector2(-2.2, 1.3), 0.6, 1.0)
	_put(ArrabalArt.JAR, CAVE + Vector2(-3.0, -1.4), 0.3, 1.5)
	_put(ArrabalArt.JAR, CAVE + Vector2(-2.5, -1.9), 1.9, 1.1)
	_put("pch_prop_folded.glb", CAVE + Vector2(-2.9, 1.9), 0.2, 1.0)


## Afloramiento con bloques desprendidos, lajas y cascajo a sus pies.
func _build_quarry() -> void:
	_lay(RockPile.Rock.CRAG, QUARRY + Vector2(4.5, 6.0), 1.15, 0.22, 0.4)
	_lay(RockPile.Rock.CRAG, QUARRY + Vector2(0.4, 7.4), 0.95, 0.22, 2.0)
	_lay(RockPile.Rock.TOWER, QUARRY + Vector2(8.2, 4.0), 0.8, 0.22, 1.0)
	_lay(RockPile.Rock.SLAB, QUARRY + Vector2(-4.0, 6.4), 0.9, 0.22, 0.7)
	_lay(RockPile.Rock.CRAG, QUARRY + Vector2(10.4, -0.6), 0.8, 0.22, 1.3)
	for index: int in 26:
		var at: Vector2 = (
			QUARRY + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf() * 7.5
		)
		_lay(
			RockPile.Rock.BLOCK if index % 3 == 0 else RockPile.Rock.SMALL,
			at,
			_rng.randf_range(0.3, 0.9),
			0.2
		)
	var chips: Array[Transform3D] = []
	var origin: Vector3 = _on_ground(QUARRY, 0.0)
	for _i: int in 220:
		var at: Vector2 = (
			QUARRY + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf() * 8.0
		)
		var size: float = _rng.randf_range(0.08, 0.28)
		var turn: Basis = Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf()))
		turn *= Basis.from_scale(Vector3(size * 1.5, size * 0.6, size))
		chips.append(Transform3D(turn, _on_ground(at, size * 0.15) - origin))
	var rubble: MultiMeshInstance3D = DryStone.loose(chips, origin, _rng, 0.8, 1.6)
	rubble.name = "Chips"
	rubble.visibility_range_end = 60.0
	add_child(rubble)


## Cantos en las dos orillas, a trechos.
func _line_stream(water: QuebradaWater) -> void:
	for course: PackedVector2Array in [
		PackedVector2Array(QuebradaWater.UPPER), water.lower_course()
	]:
		for index: int in range(course.size() - 1):
			var along: Vector2 = course[index].direction_to(course[index + 1])
			var steps: int = ceili(course[index].distance_to(course[index + 1]) / 1.5)
			for step: int in steps:
				var at: Vector2 = course[index].lerp(course[index + 1], float(step) / float(steps))
				if at.distance_to(QuebradaWater.POOL) < QuebradaWater.POOL_RADIUS + 1.0:
					continue
				for side: float in [-1.0, 1.0]:
					if _rng.randf() < 0.4:
						continue
					var away: float = QuebradaWater.STREAM_WIDTH * 0.5 + _rng.randf_range(0.0, 0.5)
					var spot: Vector2 = at + along.orthogonal() * side * away
					_lay(RockPile.Rock.SMALL, spot, _rng.randf_range(0.22, 0.65), 0.35)


## Peñas y bloques por la ladera: más donde es empinada, y a corros.
func _scatter_boulders() -> void:
	var area: Rect2 = LAYOUT.area
	for _i: int in BOULDERS:
		var share: Vector2 = Vector2(_rng.randf(), _rng.randf())
		var at: Vector2 = area.position + area.size * share
		var roll: float = _rng.randf()
		var size: float = _rng.randf_range(0.7, 1.5)
		if not _nature.is_free(at, BOULDER_CLEARANCE):
			continue
		if roll < 0.12:
			var rock: RockPile.Rock = RockPile.Rock.CRAG if roll < 0.08 else RockPile.Rock.TOWER
			_lay(rock, at, size * 0.62, 0.42)
			for _j: int in 3:
				var near: Vector2 = at + Vector2.from_angle(_rng.randf() * TAU) * 2.6
				_lay(RockPile.Rock.BLOCK, near, _rng.randf_range(0.5, 1.0), 0.35)
		else:
			_lay(RockPile.Rock.BLOCK if roll < 0.5 else RockPile.Rock.SMALL, at, size, 0.35)


## Cubre de peñas lo más empinado alrededor de [param center], salvo en [param gap].
func _cover_cliff(center: Vector2, reach: float, area: Rect2, steep: float, gap: Rect2) -> void:
	var step: float = 2.5
	for row: int in ceili(area.size.y / step):
		for column: int in ceili(area.size.x / step):
			var jitter: Vector2 = Vector2(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.7, 0.7))
			var at: Vector2 = area.position + Vector2(column, row) * step + jitter
			var slope: Vector2 = _slope(at)
			if at.distance_to(center) > reach or slope.length() < steep or gap.has_point(at):
				continue
			var tower: bool = _rng.randf() < 0.3
			var size: float = _rng.randf_range(0.62, 0.95)
			# La cara ancha mira ladera abajo.
			var turn: float = -slope.angle() + PI * 0.5 + _rng.randf_range(-0.4, 0.4)
			_lay(RockPile.Rock.TOWER if tower else RockPile.Rock.CRAG, at, size, 0.5, turn)


## Apoya una roca en el suelo, hundida [param sink] de su altura.
func _lay(rock: RockPile.Rock, at: Vector2, size: float, sink: float, turn: float = NAN) -> void:
	var heading: float = _rng.randf_range(0.0, TAU) if is_nan(turn) else turn
	var tall: float = RockPile.source(rock).get_aabb().size.y * size
	var lean: Vector3 = Vector3(_rng.randf_range(-0.1, 0.1), heading, _rng.randf_range(-0.1, 0.1))
	_rock(rock, _on_ground(at, -tall * sink), lean, size)


func _rock(rock: RockPile.Rock, at: Vector3, turn: Vector3, size: float) -> void:
	_rocks.add(rock, at, turn, Vector3.ONE * size)


func _slope(at: Vector2) -> Vector2:
	return (
		Vector2(
			_height(at + Vector2(1.5, 0.0)) - _height(at - Vector2(1.5, 0.0)),
			_height(at + Vector2(0.0, 1.5)) - _height(at - Vector2(0.0, 1.5))
		)
		/ 3.0
	)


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
	return Vector3(at.x, _height(at) + lift, at.y)


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
