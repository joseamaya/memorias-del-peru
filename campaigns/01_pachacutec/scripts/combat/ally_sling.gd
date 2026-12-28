class_name AllySling
extends RefCounted
## Honda de un vecino: tira por encima de la línea mientras no los tiene encima.
## Alcance y daño son de [LineRules].

const EYE: Vector3 = Vector3(0.0, 1.5, 0.0)
const FLIGHT_SPEED: float = 26.0
const STONE_RADIUS: float = 0.07

var _rules: LineRules = null
var _cooldown: float = 0.0


func _init(rules: LineRules, slot: int) -> void:
	_rules = rules
	# Desfasados, para que no tiren todos a la vez.
	_cooldown = float(slot % 3) * 0.7


func advance(delta: float, owner: CharacterBody3D) -> void:
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	var target: ChancaWarrior = _pick(owner)
	if target == null:
		return
	_cooldown = _rules.sling_cooldown
	_throw(owner, target)


## El más cercano a tiro, sin muros en medio.
func _pick(owner: CharacterBody3D) -> ChancaWarrior:
	var best: ChancaWarrior = null
	var best_distance: float = _rules.sling_range
	for node: Node in owner.get_tree().get_nodes_in_group(&"chanca_warrior"):
		var enemy: ChancaWarrior = node as ChancaWarrior
		if enemy == null or not enemy.is_fighting() or enemy.is_waiting():
			continue
		var distance: float = owner.global_position.distance_to(enemy.global_position)
		if distance < best_distance and distance > _rules.sling_min and _sees(owner, enemy):
			best = enemy
			best_distance = distance
	return best


func _sees(owner: CharacterBody3D, enemy: ChancaWarrior) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		owner.global_position + EYE, enemy.global_position + EYE, 1
	)
	return owner.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## La piedra tarda en llegar; si el chanca ya no está, se pierde.
func _throw(owner: CharacterBody3D, target: ChancaWarrior) -> void:
	var stone: MeshInstance3D = MeshInstance3D.new()
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = STONE_RADIUS
	ball.height = STONE_RADIUS * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	stone.mesh = ball
	stone.material_override = BlockoutKit.material(CuscoBlockout.STONE)
	owner.get_parent().add_child(stone)
	var from: Vector3 = owner.global_position + EYE
	var to: Vector3 = target.global_position + Vector3.UP
	stone.global_position = from
	var flight: Tween = stone.create_tween()
	flight.tween_property(stone, "global_position", to, from.distance_to(to) / FLIGHT_SPEED)
	var damage: float = _rules.sling_damage
	var hit: Callable = func() -> void:
		if is_instance_valid(target) and target.is_fighting():
			target.take_damage(damage)
	flight.tween_callback(hit)
	flight.tween_callback(stone.queue_free)
