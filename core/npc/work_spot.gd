class_name WorkSpot
extends Resource
## Puesto de un oficio: dónde se pone quien trabaja, hacia dónde mira y qué hace.
##
## Es contenido de campaña. Las posiciones son locales del sector (X, Z), como las
## anclas. Sin puesto, quien trabaja ocupa su sitio en el anillo del ancla.

@export var id: StringName = &""
## Ancla a la que pertenece; debe ser la de la franja que lo usa.
@export var anchor_id: StringName = &""
@export var at: Vector2 = Vector2.ZERO
## Punto al que mira: la labor.
@export var facing: Vector2 = Vector2.ZERO
## Gesto propio del oficio ([NpcCraftClips]); vacío = el de trabajar.
@export var gesture: StringName = &""
## Lo que tiene en las manos mientras trabaja o mientras acarrea.
@export var held: PackedScene = null
## Lo que tiene delante, en [member facing]; en un acarreo, también al otro extremo.
@export var prop: PackedScene = null
@export var prop_scale: float = 1.0
## Con acarreo, lleva la carga de [member at] a [member haul_to] y vuelve a por otra.
@export var hauls: bool = false
@export var haul_to: Vector2 = Vector2.ZERO

## Acabado de la campaña para lo que lleva: `Callable(root: Node)`. Opcional.
var finish: Callable = Callable()


func is_valid() -> bool:
	if id == &"" or anchor_id == &"" or at.is_equal_approx(facing):
		return false
	return not hauls or at.distance_to(haul_to) > 1.0


## Lo que lleva en las manos, ya con su acabado, o `null`.
func build_held() -> Node3D:
	return _build(held)


## Lo que tiene delante, a su tamaño, para ponerlo en una sala; o `null`.
func build_prop() -> Node3D:
	var thing: Node3D = _build(prop)
	if thing != null:
		thing.scale = Vector3.ONE * prop_scale
	return thing


func _build(scene: PackedScene) -> Node3D:
	if scene == null:
		return null
	var thing: Node3D = scene.instantiate() as Node3D
	if finish.is_valid():
		finish.call(thing)
	return thing


## Copia con las posiciones pasadas por [param to_world] (Vector2 → Vector2).
func placed(to_world: Callable) -> WorkSpot:
	var spot: WorkSpot = duplicate() as WorkSpot
	spot.at = to_world.call(at)
	spot.facing = to_world.call(facing)
	spot.haul_to = to_world.call(haul_to)
	return spot
