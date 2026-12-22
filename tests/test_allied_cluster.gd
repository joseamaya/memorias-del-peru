extends RefCounted
## Salidas agrupadas de los aliados después de un combate y recuperación de la
## formación cuando el jugador se aleja.
##
## Vive aparte de `test_allied_follow` porque el archivo pasaría el límite de
## 20 métodos públicos y 400 líneas con estas simulaciones. Usa el orden real
## de `AlliedWarrior._physics_process`: seguir, separar, rodear tiendas, separar.

const STEP: float = 1.0 / 60.0
const CAMP: Vector3 = CarmencaBattle.CAMP


func test_following_separation_does_not_cancel_the_advance() -> bool:
	# Dos aliados en la misma línea: el de detrás no puede cancelar su avance
	# solo porque el de delante esté cerca. Antes se cancelaba y el seguidor
	# quedaba atascado varios metros detrás de su puesto.
	var others: Array[Vector3] = [Vector3(1.0, 0.0, 0.0)]
	var velocity: Vector3 = AlliedFormation.separate_velocity(
		Vector3(AlliedFormation.SPEED, 0.0, 0.0), Vector3.ZERO, others, 0, true
	)
	return velocity.x > 0.5


func test_following_allies_settle_from_a_clustered_start() -> bool:
	# Salida agrupada tras un combate. Antes la zona muerta de 0,4 m dejaba a
	# dos vecinos dentro del radio de separación y el que tenía que cruzar
	# entre ellos recorría metros sin moverse. Se prueban varias densidades y
	# el caso junto a la tienda 7.
	var tents: Array[CampLayout.Tent] = CampLayout.tents(CAMP)
	var open_player: Vector3 = CAMP + Vector3(30.0, 0.0, 0.0)
	for orientation: int in 8:
		var angle: float = TAU * float(orientation) / 8.0
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		for spread: float in [0.15, 0.45, 0.75]:
			var positions: Array[Vector3] = []
			for slot: int in AlliedFormation.SLOT_COUNT:
				var spawn_angle: float = TAU * float(slot) / float(AlliedFormation.SLOT_COUNT)
				positions.append(
					(
						open_player
						+ Vector3(cos(spawn_angle), 0.0, sin(spawn_angle)) * spread
						+ Vector3(0.0, 0.0, 3.0)
					)
				)
			for _step: int in 600:
				_step_follow(positions, open_player, direction, tents)
			if not _follow_stays_still(positions, open_player, direction, tents):
				return false
	var tent: CampLayout.Tent = tents[7]
	var tent_player: Vector3 = tent.center + Vector3(-4.0, 0.0, 0.0)
	var tent_forward: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var tent_positions: Array[Vector3] = []
	for slot: int in AlliedFormation.SLOT_COUNT:
		var spawn_angle: float = TAU * float(slot) / float(AlliedFormation.SLOT_COUNT)
		tent_positions.append(
			(
				tent_player
				+ Vector3(cos(spawn_angle), 0.0, sin(spawn_angle)) * 0.45
				+ Vector3(0.0, 0.0, 3.0)
			)
		)
	for _step: int in 600:
		_step_follow(tent_positions, tent_player, tent_forward, tents)
	return _follow_stays_still(tent_positions, tent_player, tent_forward, tents)


func test_following_ally_does_not_stay_behind_a_moving_player() -> bool:
	# Caso del revisor: los aliados salen agrupados en camp+(13; -2,7) y el
	# jugador se aleja 19 m. Uno se quedaba a 1,95 m de su puesto aunque el
	# jugador siguiera moviéndose.
	var tents: Array[CampLayout.Tent] = CampLayout.tents(CAMP)
	var direction: Vector3 = Vector3(cos(TAU * 3.0 / 8.0), 0.0, sin(TAU * 3.0 / 8.0))
	var forward: Vector3 = -direction
	var player: Vector3 = CAMP + Vector3(8.0, 0.0, 0.0)
	var positions: Array[Vector3] = []
	for slot: int in AlliedFormation.SLOT_COUNT:
		positions.append(CAMP + Vector3(13.0, 0.0, -2.7) + Vector3(0.02 * float(slot), 0.0, 0.0))
	for _step: int in 600:
		player += direction * (19.0 / 600.0)
		_step_follow(positions, player, forward, tents)
	for _step: int in 1200:
		_step_follow(positions, player, forward, tents)
	for slot: int in positions.size():
		var spot: Vector3 = AlliedFormation.follow_spot(player, forward, slot, tents)
		if _flat_distance(positions[slot], spot) > 0.35:
			return false
	return true


func test_stable_forward_holds_on_idle_camera_turn() -> bool:
	# Mirar alrededor no debe hacer orbitar a los aliados: en reposo se conserva
	# el rumbo anterior, aunque la mirada gire 90°.
	var kept: Vector3 = AlliedFormation.stable_forward(Vector3.RIGHT, Vector3.ZERO, Vector3.FORWARD)
	return kept.dot(Vector3.FORWARD) > 0.99


func test_stable_forward_follows_the_movement_not_the_view() -> bool:
	# De espaldas: mira a +X y se mueve a -X. La formación se orienta a -X y
	# sus puestos quedan delante de los ojos, no en el camino del jugador.
	var back: Vector3 = AlliedFormation.stable_forward(
		Vector3.RIGHT, Vector3(-2.0, 0.0, 0.0), Vector3.FORWARD
	)
	var ok: bool = back.dot(Vector3.LEFT) > 0.99
	for slot: int in AlliedFormation.SLOT_COUNT:
		var spot: Vector3 = AlliedFormation.slot_position(Vector3.ZERO, back, slot)
		ok = ok and spot.x > 0.0
	# De lado y con caída: solo cuenta el movimiento en planta.
	var side: Vector3 = AlliedFormation.stable_forward(
		Vector3.RIGHT, Vector3(0.0, -9.0, 3.0), Vector3.FORWARD
	)
	return ok and side.dot(Vector3.BACK) > 0.99


func test_stable_forward_ignores_slow_drift() -> bool:
	# Una frenada o un empujón por debajo del umbral no reorientan a nadie, y
	# sin rumbo previo decide la mirada.
	var slow: Vector3 = Vector3(AlliedFormation.HEADING_SPEED * 0.9, 0.0, 0.0)
	var kept: Vector3 = AlliedFormation.stable_forward(Vector3.BACK, slow, Vector3.FORWARD)
	var first: Vector3 = AlliedFormation.stable_forward(Vector3.BACK, slow, Vector3.ZERO)
	return kept.dot(Vector3.FORWARD) > 0.99 and first.dot(Vector3.BACK) > 0.99


func _follow_stays_still(
	positions: Array[Vector3],
	player: Vector3,
	forward: Vector3,
	tents: Array[CampLayout.Tent],
) -> bool:
	var start: Array[Vector3] = positions.duplicate()
	var previous: Array[Vector3] = positions.duplicate()
	var last_step: Array[Vector2] = []
	var traveled: Array[float] = []
	var reversals: Array[int] = []
	for _slot: int in positions.size():
		last_step.append(Vector2.ZERO)
		traveled.append(0.0)
		reversals.append(0)
	for _step: int in 300:
		_step_follow(positions, player, forward, tents)
		for slot: int in positions.size():
			var movement: Vector2 = Vector2(
				positions[slot].x - previous[slot].x, positions[slot].z - previous[slot].z
			)
			traveled[slot] += movement.length()
			if (
				movement.length() > 0.001
				and last_step[slot].length() > 0.001
				and movement.dot(last_step[slot]) < 0.0
			):
				reversals[slot] += 1
			last_step[slot] = movement
			previous[slot] = positions[slot]
	for slot: int in positions.size():
		if traveled[slot] > 0.30:
			return false
		if reversals[slot] > 6:
			return false
		if _flat_distance(start[slot], positions[slot]) > 0.35:
			return false
	return _min_gap(positions) >= AlliedFormation.FOLLOW_GAP - 0.05


func _step_follow(
	positions: Array[Vector3],
	player: Vector3,
	forward: Vector3,
	tents: Array[CampLayout.Tent],
) -> void:
	for slot: int in positions.size():
		var velocity: Vector3 = AlliedFormation.follow_velocity(
			positions[slot], player, forward, slot, tents
		)
		var inside_tent: bool = CampAvoidance.inside_any(positions[slot], tents, 0.0)
		if not inside_tent:
			velocity = AlliedFormation.separate_velocity(
				velocity, positions[slot], _others(positions, slot), slot, true
			)
		velocity = CampAvoidance.steer(
			velocity, positions[slot], tents, AlliedWarrior.BODY_RADIUS, slot
		)
		if not inside_tent:
			velocity = AlliedFormation.separate_velocity(
				velocity, positions[slot], _others(positions, slot), slot, true
			)
		positions[slot] += velocity * STEP


func _others(positions: Array[Vector3], slot: int) -> Array[Vector3]:
	var others: Array[Vector3] = []
	for index: int in positions.size():
		if index != slot:
			others.append(positions[index])
	return others


func _min_gap(positions: Array[Vector3]) -> float:
	var gap: float = INF
	for first: int in positions.size():
		for second: int in range(first + 1, positions.size()):
			gap = minf(gap, _flat_distance(positions[first], positions[second]))
	return gap


func _flat_distance(first: Vector3, second: Vector3) -> float:
	return Vector2(first.x - second.x, first.z - second.z).length()
