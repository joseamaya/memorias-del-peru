extends RefCounted
## El arte del arrabal no estorba: deja libres pasos y casas, y las pircas
## conservan las aberturas por las que cruza el jugador.

const FLAT: float = 10.0


func _nature() -> ArrabalNature:
	var nature: ArrabalNature = ArrabalNature.new()
	var trail: PackedVector2Array = PackedVector2Array([Vector2(-112, -58), Vector2(-112, -92)])
	var trails: Array[PackedVector2Array] = [trail]
	nature.configure(
		func(_x: float, _z: float) -> float: return FLAT,
		CuscoBlockout.ARRABAL_HOUSES.duplicate(),
		trails
	)
	return nature


func test_vegetation_leaves_paths_free() -> bool:
	var nature: ArrabalNature = _nature()
	var ok: bool = not nature.is_free(CuscoBlockout.ARRABAL_CENTER)
	for house: Vector2 in CuscoBlockout.ARRABAL_HOUSES:
		ok = ok and not nature.is_free(house)
		# Delante de la puerta también.
		ok = ok and not nature.is_free(house + Vector2(0.0, 3.0))
	ok = ok and not nature.is_free(Vector2(-113.5, -75.0))
	ok = ok and nature.is_free(Vector2(-100.0, -75.0))
	nature.free()
	return ok


func test_pircas_keep_their_openings() -> bool:
	var pircas: Array[Array] = CuscoBlockout.arrabal_pircas()
	var west_from: Vector2 = pircas[0][0]
	var west_gaps: Array[Vector2] = pircas[0][2]
	var north_from: Vector2 = pircas[1][0]
	var north_gaps: Array[Vector2] = pircas[1][2]
	var gate: float = west_from.y + (west_gaps[0].x + west_gaps[0].y) * 0.5
	var ok: bool = pircas.size() == 2 and is_equal_approx(gate, CuscoBlockout.ARRABAL_GATE.y)
	ok = ok and is_equal_approx(west_gaps[0].y - west_gaps[0].x, CuscoBlockout.ARRABAL_GATE_WIDTH)
	var breach: Vector2 = north_gaps[0] + Vector2(north_from.x, north_from.x)
	return ok and breach.is_equal_approx(CuscoBlockout.ARRABAL_PIRCA_BREACH)


func test_stone_is_unit_sized() -> bool:
	var size: Vector3 = DryStone.stone_mesh().get_aabb().size
	return size.x > 0.8 and size.x < 1.2 and size.y > 0.8 and size.y < 1.2


func test_quenuas_are_out_of_the_way() -> bool:
	var nature: ArrabalNature = _nature()
	var ok: bool = true
	for tree: Vector2 in ArrabalNature.QUENUAS:
		ok = ok and nature.is_free(tree)
	nature.free()
	return ok
