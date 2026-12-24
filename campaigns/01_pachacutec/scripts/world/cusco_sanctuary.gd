class_name CuscoSanctuary
extends RefCounted
## Santuario del sol del Cusco preimperial (PCH-027): medidas y colisión.
##
## Terraza de piedra con el recinto encima, al sur de la plaza y con la escalinata
## mirando a ella. Es reconstrucción (R): la disposición concreta no está
## documentada. El aspecto lo pone [SanctuaryArt].

## Centro del santuario en coordenadas locales de S1. Al sur de la plaza.
const CENTER: Vector2 = Vector2(0.0, 86.0)
const PLATFORM: Vector2 = Vector2(38.0, 12.0)
## Pirca que rodea la terraza: grosor y alto. Los ejes van a esta media planta.
const WALL: Vector2 = Vector2(0.8, 1.1)
const WALL_HALF: Vector2 = Vector2(17.0, 5.0)
## Entrada al final de la escalinata.
const GATE_WIDTH: float = 3.2
## Recinto: planta y alto del muro. Va retirado para dejar un rellano en la entrada.
const ROOM: Vector3 = Vector3(10.0, 2.8, 6.0)
const ROOM_CENTER: Vector2 = Vector2(0.0, 87.0)
const STAIR_WIDTH: float = 5.0
## Donde empieza la escalinata. Fijo, porque también lo usa el navmesh.
const STAIR_FOOT_Z: float = 67.0
const STONE: Color = Color(0.66, 0.62, 0.54)


## Construye la colisión bajo [param parent] y devuelve la etiqueta del POI.
##
## [param ground] es la altura del terreno en coordenadas locales del sector:
## `Callable(x: float, z: float) -> float`.
static func build(parent: Node3D, ground: Callable) -> Label3D:
	var top: float = floor_height(ground)
	_box(parent, Vector3(PLATFORM.x, 0.6, PLATFORM.y), CENTER, top - 0.3, "CoricanchaPlataforma")
	for line: PackedVector2Array in wall_lines():
		var size: Vector2 = (line[1] - line[0]).abs() + Vector2.ONE * WALL.x
		var middle: Vector2 = (line[0] + line[1]) * 0.5
		_box(parent, Vector3(size.x, WALL.y, size.y), middle, top + WALL.y * 0.5, "CoricanchaMuro")
	_box(parent, ROOM, ROOM_CENTER, top + ROOM.y * 0.5, "CoricanchaRecinto")
	_build_stair_body(parent, ground, top)
	return BlockoutKit.add_label(
		parent, "POI-18 · Santuario del Sol", Vector3(CENTER.x, top + 7.0, CENTER.y)
	)


## Ejes de la pirca de la terraza, con el hueco de la entrada al norte.
static func wall_lines() -> Array[PackedVector2Array]:
	var low: Vector2 = CENTER - WALL_HALF
	var high: Vector2 = CENTER + WALL_HALF
	var gate: float = GATE_WIDTH * 0.5 + WALL.x * 0.5
	return [
		PackedVector2Array([low, Vector2(CENTER.x - gate, low.y)]),
		PackedVector2Array([Vector2(CENTER.x + gate, low.y), Vector2(high.x, low.y)]),
		PackedVector2Array([Vector2(low.x, high.y), high]),
		PackedVector2Array([low, Vector2(low.x, high.y)]),
		PackedVector2Array([Vector2(high.x, low.y), high]),
	]


## Suelo de la terraza: algo por encima del punto más alto de su huella.
static func floor_height(ground: Callable) -> float:
	var half: Vector2 = PLATFORM * 0.5
	var highest: float = _height(ground, CENTER)
	for corner: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
		highest = maxf(highest, _height(ground, CENTER + corner))
	return highest + 0.8


## Altura del primer escalón: la del lado más bajo, para que ninguno cuelgue.
static func stair_foot(ground: Callable) -> float:
	var side: float = STAIR_WIDTH * 0.5
	return minf(
		_height(ground, Vector2(CENTER.x - side, STAIR_FOOT_Z)),
		_height(ground, Vector2(CENTER.x + side, STAIR_FOOT_Z))
	)


static func stair_top_z() -> float:
	return CENTER.y - PLATFORM.y * 0.5


## Huella de terraza y escalinata en el mundo, para recortarla del navmesh.
static func footprint(origin: Vector3, margin: float) -> PackedVector3Array:
	var wide: float = PLATFORM.x * 0.5 + margin
	var narrow: float = STAIR_WIDTH * 0.5 + margin
	var front: float = stair_top_z() - margin
	var back: float = CENTER.y + PLATFORM.y * 0.5 + margin
	var foot: float = STAIR_FOOT_Z - margin
	var result: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [
		Vector2(-narrow, foot),
		Vector2(narrow, foot),
		Vector2(narrow, front),
		Vector2(wide, front),
		Vector2(wide, back),
		Vector2(-wide, back),
		Vector2(-wide, front),
		Vector2(-narrow, front),
	]:
		result.append(origin + Vector3(CENTER.x + corner.x, 0.0, corner.y))
	return result


static func _box(parent: Node3D, size: Vector3, at: Vector2, y: float, title: String) -> void:
	var where: Vector3 = Vector3(at.x, y, at.y)
	FootstepFloors.mark_stone(
		BlockoutKit.add_box(parent, size, where, STONE, true, Basis.IDENTITY, title)
	)


## Cuña maciza bajo los escalones. Antes era una tabla que acababa en el aire.
static func _build_stair_body(parent: Node3D, ground: Callable, top: float) -> void:
	var root: Node3D = Node3D.new()
	root.name = "Rampa"
	root.set_meta(&"blockout_kind", "Rampa")
	parent.add_child(root)
	var wedge: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	wedge.points = stair_wedge(ground, top)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = wedge
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(shape)
	root.add_child(body)
	FootstepFloors.mark_stone(body)


## Seis vértices de la cuña: pie, fondo y borde de arriba, a los dos lados. Acaba a
## ras de la terraza: con un resalte de 14 cm el jugador no pasaba.
static func stair_wedge(ground: Callable, top: float) -> PackedVector3Array:
	var foot: float = stair_foot(ground)
	var points: PackedVector3Array = PackedVector3Array()
	for side: float in [-0.5, 0.5]:
		var x: float = CENTER.x + STAIR_WIDTH * side
		points.append(Vector3(x, foot, STAIR_FOOT_Z))
		points.append(Vector3(x, foot, stair_top_z()))
		points.append(Vector3(x, top, stair_top_z()))
	return points


static func _height(ground: Callable, at: Vector2) -> float:
	var height: float = ground.call(at.x, at.y)
	return height
