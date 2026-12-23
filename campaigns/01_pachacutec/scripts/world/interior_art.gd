class_name InteriorArt
extends Node
## Aspecto de las cuatro salas del Cusco: muros de barro y piedra, techo de paja y
## los enseres de cada casa. La sala, su colisión y el lecho utilizable son de
## [InteriorRoom]. Reconstrucción (R): PCH-007, PCH-010, PCH-041 y PCH-056.

const ROOM: String = "pch_room"
const BED: String = "pch_bed"
const FLAME_SHADER: Shader = preload("res://shared_assets/materials/llama.gdshader")
const FLAME_SIZE: Vector2 = Vector2(0.34, 0.5)
const HEARTH: Vector2 = Vector2(1.9, 1.6)
const DAY_COLOR: Color = Color(1.0, 0.88, 0.70)
const DAY_ENERGY: float = 1.7
## Enseres por vestido: modelo, x, z, giro en grados y escala.
const DRESSING: Dictionary[StringName, Array] = {
	&"home":
	[
		["pch_bed_home", -2.6, 1.4, 0.0, 1.0],
		["pch_prop_hearth", 1.9, 1.6, 0.0, 1.0],
		["pch_prop_folded", -2.9, -2.1, 8.0, 1.0],
		["pch_prop_bench", 0.5, -2.4, 0.0, 1.0],
		["pch_prop_jar", 3.4, -0.7, 30.0, 1.7],
		["pch_prop_jar", 3.3, -0.2, 110.0, 1.3],
		["pch_prop_firewood", 3.4, 1.5, 90.0, 1.0],
		["pch_prop_grain", -3.4, -1.3, 0.0, 1.0],
	],
	&"authority":
	[
		["pch_bed_fine", -2.6, 1.4, 0.0, 1.0],
		["pch_prop_rack", 1.8, -2.1, 0.0, 1.0],
		["pch_prop_folded", -2.6, -2.1, -6.0, 1.15],
		["pch_prop_bench", -0.9, -2.4, 0.0, 1.0],
		["pch_prop_jar", 3.3, 1.9, 20.0, 1.9],
		["pch_prop_jar", 3.35, 1.35, 80.0, 1.4],
		["pch_prop_wool", 3.3, 0.3, 0.0, 0.9],
	],
	&"workshop":
	[
		["pch_loom", -1.9, -1.2, 90.0, 1.0],
		["pch_loom", 1.7, -1.2, 90.0, 1.0],
		["pch_prop_rack", 0.0, -2.5, 0.0, 1.0],
		["pch_prop_folded", 2.9, 1.8, 5.0, 1.1],
		["pch_prop_wool", 3.3, 0.9, 0.0, 1.0],
		["pch_prop_wool", 2.7, 0.7, 50.0, 0.85],
		["pch_prop_bench", -3.3, 1.2, 90.0, 1.0],
	],
}

## Sala y enseres de cada vestido, unidos en una malla: se dibujan de una vez.
var _rooms: Dictionary[StringName, ArrayMesh] = {}


## Une las tres salas al cargar la partida, para que entrar no pare el juego.
func setup(interiors: InteriorController) -> void:
	for style: StringName in DRESSING:
		_rooms[style] = _merge(DRESSING[style])
	interiors.entered.connect(_on_entered)


## El lecho queda aparte: se resalta al mirarlo.
func _merge(pieces: Array) -> ArrayMesh:
	var pile: MeshPile = MeshPile.new()
	_add_model(pile, ROOM, Transform3D.IDENTITY)
	for piece: Array in pieces:
		var file: String = piece[0]
		if not file.begins_with(BED):
			_add_model(pile, file, _placed(piece))
	return pile.to_mesh()


func _add_model(pile: MeshPile, file: String, at: Transform3D) -> void:
	var model: Node = (load(PropModel.DIR + file + ".glb") as PackedScene).instantiate()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		pile.add(MeshPile.arrays_of(piece.mesh), at * piece.transform)
	model.free()


func _placed(piece: Array) -> Transform3D:
	var x: float = piece[1]
	var z: float = piece[2]
	var turn: float = piece[3]
	var size: float = piece[4]
	var basis: Basis = Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size)
	return Transform3D(basis, Vector3(x, 0.0, z))


func _on_entered(_door: InteriorDoor, room: InteriorRoom) -> void:
	for node: Node in room.get_children():
		if node is MeshInstance3D:
			(node as MeshInstance3D).visible = false
	var style: StringName = room.dressing if DRESSING.has(room.dressing) else &"home"
	var shell: MeshInstance3D = MeshInstance3D.new()
	shell.name = "Dressing"
	shell.mesh = _rooms[style]
	SurfaceMaterials.apply_to_model(shell)
	room.add_child(shell)
	for piece: Array in DRESSING[style]:
		var file: String = piece[0]
		if file.begins_with(BED):
			_add_bed(room, file, _placed(piece))
	if style == &"home":
		_add_flame(room)
	_warm_light(room)


func _add_bed(room: InteriorRoom, file: String, at: Transform3D) -> void:
	var bed: MeshInstance3D = PropModel.open(file)
	bed.name = "Bed"
	bed.transform = at
	room.add_child(bed)
	var spot: SleepSpotInteractable = room.get_node_or_null(^"SleepSpot") as SleepSpotInteractable
	if spot != null:
		spot.highlight_target = bed


func _add_flame(room: InteriorRoom) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = FLAME_SIZE
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLAME_SHADER
	var flame: MeshInstance3D = MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = quad
	flame.material_override = material
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = Vector3(HEARTH.x, 0.16 + FLAME_SIZE.y * 0.5, HEARTH.y)
	room.add_child(flame)


## La luz general, cálida; el fogón manda en su rincón. Sin sombras: el fuego
## volvería a dibujar toda la sala.
func _warm_light(room: InteriorRoom) -> void:
	for node: Node in room.get_children():
		var light: OmniLight3D = node as OmniLight3D
		if light == null:
			continue
		if light.position.y > 1.5:
			light.light_color = DAY_COLOR
			light.light_energy = DAY_ENERGY
