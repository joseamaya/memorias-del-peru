class_name SlopeArt
extends Node3D
## Lo común al vestir una ladera de altura: rocas apoyadas en el suelo, peñas en
## lo empinado, cascajo y enseres. Lo usan [QuebradaArt] y [PasoArt].

const PROPS_VISIBLE_TO: float = 45.0
const BOULDER_CLEARANCE: float = 1.4

var _ground: Callable = Callable()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rocks: RockPile = RockPile.new()
var _nature: ArrabalNature = null


## Peñas y bloques por la ladera: más donde es empinada, y a corros.
func _scatter_boulders(area: Rect2, count: int, clearance: float = BOULDER_CLEARANCE) -> void:
	for _i: int in count:
		var share: Vector2 = Vector2(_rng.randf(), _rng.randf())
		var at: Vector2 = area.position + area.size * share
		var roll: float = _rng.randf()
		var size: float = _rng.randf_range(0.7, 1.5)
		if not _nature.is_free(at, clearance):
			continue
		if roll < 0.12:
			var rock: RockPile.Rock = RockPile.Rock.CRAG if roll < 0.08 else RockPile.Rock.TOWER
			_lay(rock, at, size * 0.62, 0.42)
			for _j: int in 3:
				var near: Vector2 = at + Vector2.from_angle(_rng.randf() * TAU) * 2.6
				_lay(RockPile.Rock.BLOCK, near, _rng.randf_range(0.5, 1.0), 0.35)
		else:
			_lay(RockPile.Rock.BLOCK if roll < 0.5 else RockPile.Rock.SMALL, at, size, 0.35)


## Cascajo suelto alrededor de [param center].
func _spill_chips(center: Vector2, reach: float, count: int) -> void:
	var origin: Vector3 = _on_ground(center, 0.0)
	var rubble: MultiMeshInstance3D = DryStone.loose(
		_chips(center, reach, count, origin), origin, _rng, 0.8, 1.6
	)
	rubble.name = "Chips"
	rubble.visibility_range_end = 60.0
	add_child(rubble, true)


## Piedras del cascajo, en posiciones relativas a [param origin].
func _chips(center: Vector2, reach: float, count: int, origin: Vector3) -> Array[Transform3D]:
	var chips: Array[Transform3D] = []
	for _i: int in count:
		var at: Vector2 = (
			center + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf() * reach
		)
		var size: float = _rng.randf_range(0.08, 0.28)
		var turn: Basis = Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf()))
		turn *= Basis.from_scale(Vector3(size * 1.5, size * 0.6, size))
		chips.append(Transform3D(turn, _on_ground(at, size * 0.15) - origin))
	return chips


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


func _put(file: String, at: Vector2, turn: float, size: float) -> MeshInstance3D:
	var prop: MeshInstance3D = PropModel.open(file.get_basename())
	prop.set_meta(&"blockout_kind", "Enser")
	prop.position = _on_ground(at, -PropModel.SINK)
	prop.rotation.y = turn
	prop.scale = Vector3.ONE * size
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.visibility_range_end = PROPS_VISIBLE_TO
	add_child(prop, true)
	return prop


func _on_ground(at: Vector2, lift: float) -> Vector3:
	return Vector3(at.x, _height(at) + lift, at.y)


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
