class_name TerrainWall
extends RefCounted
## Muro bajo de blockout que sigue el terreno, con aberturas.
##
## Una caja recta apoyada en una sola altura no sirve para una pirca larga en
## ladera: un extremo queda enterrado y el otro sube varios metros. Este muro se
## parte en tramos cortos; cada tramo toma la altura de su propio suelo, así la
## coronación queda siempre a la misma altura sobre el terreno.
##
## Todo el muro es una malla y un cuerpo estático: no añade un draw call por
## tramo. Las aberturas se dan como intervalos en metros desde el inicio.

## Longitud máxima de un tramo. Con 2 m, una ladera del 15 % desvía la
## coronación menos de 4 cm respecto a la curva del terreno.
const STEP: float = 2.0
## Lo que el muro se hunde bajo el suelo para no dejar rendijas.
const SINK: float = 0.3
## Solape entre los colisionadores de dos tramos vecinos.
const COLLISION_OVERLAP: float = 0.1
## Dos triángulos por cuadrilátero.
const QUAD_ORDER: Array[int] = [0, 1, 2, 0, 2, 3]


## Construye el muro entre [param from] y [param to] (XZ en coordenadas del
## padre). [param height_at] recibe (x, z) y devuelve la altura del suelo en
## coordenadas globales, igual que en el resto de [BlockoutKit]. En [param copies]
## se dejan los datos de la malla, para unirla con otras sin leerla de la gráfica.
static func build(
	parent: Node3D,
	from: Vector2,
	to: Vector2,
	size: Vector2,
	color: Color,
	height_at: Callable,
	gaps: Array[Vector2] = [],
	name_hint: String = "Pirca",
	copies: Array[Array] = [],
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = name_hint
	root.set_meta(&"blockout_kind", name_hint)
	parent.add_child(root)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	root.add_child(body)
	FootstepFloors.mark_stone(body)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_y: float = parent.global_position.y if parent.is_inside_tree() else parent.position.y
	for run: Vector2 in runs(from.distance_to(to), gaps):
		_add_run(surface, body, from, to, run, size, height_at, base_y)
	surface.generate_normals()
	var arrays: Array = surface.commit_to_arrays()
	copies.append(arrays)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = mesh
	instance.material_override = BlockoutKit.material(color)
	root.add_child(instance)
	return root


## Tramos macizos de un muro de [param length] metros una vez quitadas las
## aberturas. Cada elemento es (inicio, fin) en metros desde el origen.
static func runs(length: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var sorted: Array[Vector2] = []
	for gap: Vector2 in gaps:
		var start: float = clampf(minf(gap.x, gap.y), 0.0, length)
		var end: float = clampf(maxf(gap.x, gap.y), 0.0, length)
		if end > start:
			sorted.append(Vector2(start, end))
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result: Array[Vector2] = []
	var cursor: float = 0.0
	for gap: Vector2 in sorted:
		if gap.x > cursor:
			result.append(Vector2(cursor, gap.x))
		cursor = maxf(cursor, gap.y)
	if cursor < length:
		result.append(Vector2(cursor, length))
	return result


static func _add_run(
	surface: SurfaceTool,
	body: StaticBody3D,
	from: Vector2,
	to: Vector2,
	run: Vector2,
	size: Vector2,
	height_at: Callable,
	base_y: float,
) -> void:
	var length: float = from.distance_to(to)
	var along: Vector2 = (to - from) / length
	var side: Vector3 = Vector3(-along.y, 0.0, along.x) * (size.x * 0.5)
	var pieces: int = maxi(ceili((run.y - run.x) / STEP), 1)
	var previous: Array[Vector3] = []
	for index: int in pieces + 1:
		var distance: float = lerpf(run.x, run.y, float(index) / float(pieces))
		var flat: Vector2 = from + along * distance
		var section: Array[Vector3] = _section(flat, side, size.y, height_at, base_y)
		if index == 0:
			_quad(surface, section[0], section[1], section[3], section[2], -_flat(along))
		else:
			_quad(surface, previous[2], previous[3], section[3], section[2], side)
			_quad(surface, previous[0], previous[1], section[1], section[0], -side)
			_quad(surface, previous[1], previous[3], section[3], section[1], Vector3.UP)
			_add_collider(body, previous, section, size)
		if index == pieces:
			_quad(surface, section[0], section[1], section[3], section[2], _flat(along))
		previous = section


## Cuatro esquinas de la sección del muro en un punto: abajo y arriba del lado
## izquierdo, abajo y arriba del derecho. La base baja hasta el suelo más bajo
## de la sección y la coronación va a [param height] sobre el eje.
static func _section(
	flat: Vector2, side: Vector3, height: float, height_at: Callable, base_y: float
) -> Array[Vector3]:
	var center: Vector3 = Vector3(flat.x, 0.0, flat.y)
	var ground: float = _height(height_at, center) - base_y
	var left: Vector3 = center - side
	var right: Vector3 = center + side
	var low: float = minf(ground, _height(height_at, left) - base_y)
	low = minf(low, _height(height_at, right) - base_y) - SINK
	var top: float = ground + height
	return [
		Vector3(left.x, low, left.z),
		Vector3(left.x, top, left.z),
		Vector3(right.x, low, right.z),
		Vector3(right.x, top, right.z),
	]


## Caja inclinada que cubre un tramo: sigue la pendiente de la coronación.
static func _add_collider(
	body: StaticBody3D, start: Array[Vector3], end: Array[Vector3], size: Vector2
) -> void:
	var top_start: Vector3 = (start[1] + start[3]) * 0.5
	var top_end: Vector3 = (end[1] + end[3]) * 0.5
	var run: Vector3 = top_end - top_start
	var axis_x: Vector3 = run.normalized()
	var axis_z: Vector3 = (start[3] - start[1]).normalized()
	var axis_y: Vector3 = axis_z.cross(axis_x).normalized()
	var depth: float = size.y + SINK
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(run.length() + COLLISION_OVERLAP, depth, size.x)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(
		Basis(axis_x, axis_y, axis_z), (top_start + top_end) * 0.5 - axis_y * (depth * 0.5)
	)
	body.add_child(shape)


## Añade un cuadrilátero con la cara vista hacia [param outward]. Godot toma
## como frente el sentido horario, así que se invierte si hace falta.
static func _quad(
	surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3
) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	if (b - a).cross(c - a).dot(outward) > 0.0:
		corners = [a, d, c, b]
	for index: int in QUAD_ORDER:
		surface.add_vertex(corners[index])


static func _flat(along: Vector2) -> Vector3:
	return Vector3(along.x, 0.0, along.y)


static func _height(height_at: Callable, point: Vector3) -> float:
	var height: float = height_at.call(point.x, point.z)
	return height
