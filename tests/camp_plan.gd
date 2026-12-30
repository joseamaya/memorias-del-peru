class_name CampPlan
extends RefCounted
## Batalla de prueba entre las tiendas del campamento, un momento por oleada.
##
## La campaña pelea en el arrabal; el campamento sigue siendo el sitio más
## difícil para moverse, y ahí se miden los atascos y la separación.


## Con [param stays], un último momento sin nadie que no acaba: la línea sigue
## junto al jugador.
static func build(waves: Array[int], stays: bool = false) -> BattlePlan:
	var plan: BattlePlan = BattlePlan.new()
	var camp: Vector2 = Vector2(CarmencaBattle.CAMP.x, CarmencaBattle.CAMP.z)
	for count: int in waves:
		var group: BattleGroup = BattleGroup.new()
		group.count = count
		group.at = camp
		group.anchor = camp
		var moment: BattleMoment = BattleMoment.new()
		moment.groups = [group]
		moment.facing = camp
		moment.respawn = camp + Vector2(20.0, 0.0)
		plan.moments.append(moment)
	if stays:
		var quiet: BattleMoment = BattleMoment.new()
		quiet.goal_radius = 1.0
		plan.moments.append(quiet)
	return plan
