extends RefCounted
## Ánimo de grupo y huida (F4 4.3.3): cuándo se rompe un grupo y cómo corre.

const RULES_PATH: String = "res://campaigns/01_pachacutec/data/batalla/chancas_moral.tres"


## Grupo de prueba: los nodos viven fuera del árbol y se liberan al final.
class Squad:
	var morale: GroupMorale = GroupMorale.new()
	var members: Array[EnemyCombatant] = []
	var breaks: Array[bool] = []

	func _init(count: int) -> void:
		morale.rules = load(RULES_PATH) as MoraleRules
		morale.broken.connect(func() -> void: breaks.append(true))
		for _slot: int in count:
			var member: EnemyCombatant = EnemyCombatant.new()
			member.character = CharacterState.new()
			member.character.max_health = 60.0
			member.character.health = 60.0
			member.add_child(member.character)
			members.append(member)
		morale.begin(members)

	func hit(index: int, damage: float) -> void:
		members[index].take_damage(damage, damage * morale.rules.loss_per_damage)

	func settle() -> void:
		for _step: int in 40:
			morale.advance(0.1)

	func standing() -> int:
		var count: int = 0
		for member: EnemyCombatant in members:
			if not member.is_down() and not member.is_fleeing():
				count += 1
		return count

	func free_all() -> void:
		morale.clear()
		morale.free()
		for member: EnemyCombatant in members:
			member.free()


## Una baja de ocho no rompe a nadie; con cinco, los demás corren sin que los toquen.
func test_group_breaks_before_everyone_falls() -> bool:
	var squad: Squad = Squad.new(8)
	squad.hit(0, 60.0)
	squad.settle()
	var ok: bool = squad.standing() == 7 and not squad.morale.is_broken()
	for index: int in range(1, 5):
		squad.hit(index, 60.0)
	squad.settle()
	ok = ok and squad.standing() == 0 and squad.morale.is_broken()
	ok = ok and squad.breaks.size() == 1
	squad.free_all()
	return ok


## Los dos que caen al foso pesan más cuanto menor es el grupo.
func test_pit_victims_leave_a_small_group_close_to_breaking() -> bool:
	var ok: bool = true
	for count: int in [5, 8]:
		var squad: Squad = Squad.new(count)
		for index: int in BattleHost.PIT_VICTIMS:
			squad.hit(index, 60.0)
		squad.settle()
		ok = ok and squad.standing() == count - BattleHost.PIT_VICTIMS
		# Un golpe más: el grupo de cinco pierde a otro; el de ocho aguanta.
		squad.hit(2, 48.0)
		squad.settle()
		ok = ok and (squad.standing() == 0) == (count == 5)
		squad.free_all()
	return ok


func test_reaction_is_not_instant() -> bool:
	var squad: Squad = Squad.new(2)
	squad.hit(0, 60.0)
	squad.hit(1, 20.0)
	squad.morale.advance(0.1)
	var ok: bool = squad.standing() == 1
	squad.settle()
	ok = ok and squad.standing() == 0
	squad.free_all()
	return ok


## Quien huye no vuelve a atacar aunque lo golpeen, y cuenta una sola vez.
func test_fleeing_never_returns_and_counts_once() -> bool:
	var squad: Squad = Squad.new(4)
	var runner: EnemyCombatant = squad.members[0]
	runner.weapon = CombatWeapon.new()
	runner.flee()
	squad.hit(0, 10.0)
	runner.advance(5.0)
	var ok: bool = runner.is_fleeing() and not runner.can_attack()
	squad.settle()
	var before: float = squad.members[1].character.get_morale()
	squad.hit(0, 60.0)
	squad.settle()
	ok = ok and runner.is_down()
	ok = ok and is_equal_approx(before, squad.members[1].character.get_morale())
	squad.free_all()
	return ok


func test_flee_run_follows_the_path_and_skips_when_stuck() -> bool:
	var path: PackedVector3Array = PackedVector3Array(
		[Vector3.ZERO, Vector3(10.0, 5.0, 0.0), Vector3(10.0, 0.0, 10.0)]
	)
	var run: FleeRun = FleeRun.new(path)
	var ok: bool = run.direction(Vector3.ZERO, 0.1).is_equal_approx(Vector3.RIGHT)
	# Clavado en el sitio: pasa al punto siguiente.
	for _step: int in 25:
		run.direction(Vector3(5.0, 0.0, 0.0), 0.1)
	ok = ok and run.direction(Vector3(5.0, 0.0, 0.0), 0.1).z > 0.5
	ok = ok and run.direction(Vector3(10.0, 0.0, 9.5), 0.1).is_zero_approx()
	return ok


## Seis heridos caben en el refugio sin pisarse y lejos de las tiendas.
func test_refuge_has_room_for_the_line() -> bool:
	var tents: Array[CampLayout.Tent] = CampLayout.tents(CarmencaBattle.CAMP)
	var ok: bool = true
	var center: Vector3 = Vector3(823.0, 0.0, 311.0)
	for slot: int in AlliedFormation.SLOT_COUNT:
		var at: Vector3 = BattlePaths.refuge_spot(center, slot)
		ok = ok and CampAvoidance.is_clear(at, tents, 5.0)
		for other: int in slot:
			ok = ok and at.distance_to(BattlePaths.refuge_spot(center, other)) >= 1.6
	return ok


func test_flee_run_ends_out_of_sight() -> bool:
	var run: FleeRun = FleeRun.new(PackedVector3Array())
	var ok: bool = run.is_over(FleeRun.GONE_DISTANCE, true) and not run.is_over(30.0, false)
	run.direction(Vector3.ZERO, FleeRun.HIDDEN_SECONDS)
	ok = ok and run.is_over(30.0, false) and not run.is_over(30.0, true)
	ok = ok and not run.is_over(FleeRun.HIDDEN_DISTANCE - 1.0, false)
	run.direction(Vector3.ZERO, FleeRun.MAX_SECONDS)
	return ok and run.is_over(5.0, true)
