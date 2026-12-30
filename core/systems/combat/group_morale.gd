class_name GroupMorale
extends Node
## Ánimo compartido de un grupo de enemigos.
##
## Cada baja, caída o huida, desanima a los que siguen en pie. Quien se queda
## sin ánimo huye y cuenta como otra baja, así que el grupo se rompe entero sin
## tener que derribar a todos. No mueve a nadie ni conoce la escena.

## Alguien del grupo ha echado a correr por primera vez.
signal broken

var rules: MoraleRules = MoraleRules.new()

var _members: Array[EnemyCombatant] = []
var _lost: Array[EnemyCombatant] = []
var _pending: Array[float] = []
var _size: int = 0
var _is_broken: bool = false


func _physics_process(delta: float) -> void:
	advance(delta)


## Empieza un grupo nuevo. [param works] son las obras que ya lo han castigado.
func begin(combatants: Array[EnemyCombatant], works: int = 0) -> void:
	clear()
	_size = combatants.size()
	for member: EnemyCombatant in combatants:
		_members.append(member)
		member.defeated.connect(_on_lost.bind(member))
		member.fled.connect(_on_fled.bind(member))
		member.tree_exiting.connect(_forget.bind(member))
		member.character.change_morale(-rules.loss_per_work * float(works))


func clear() -> void:
	for member: EnemyCombatant in _members.duplicate():
		_forget(member)
	_lost.clear()
	_pending.clear()
	_size = 0
	_is_broken = false


## ¿Ha huido ya alguien de este grupo?
func is_broken() -> bool:
	return _is_broken


## Aplica las bajas cuya reacción ha vencido y hace huir a quien se queda sin
## ánimo. Público para las pruebas.
func advance(delta: float) -> void:
	var due: int = 0
	for index: int in range(_pending.size() - 1, -1, -1):
		_pending[index] -= delta
		if _pending[index] <= 0.0:
			_pending.remove_at(index)
			due += 1
	var loss: float = rules.loss_group * float(due) / float(maxi(_size, 1))
	for member: EnemyCombatant in _members.duplicate():
		if member.is_down() or member.is_fleeing():
			continue
		if due > 0:
			member.character.change_morale(-loss)
		if member.character.get_morale() <= member.flee_morale:
			member.flee()


func _on_fled(member: EnemyCombatant) -> void:
	_on_lost(member)
	if not _is_broken:
		_is_broken = true
		broken.emit()


## Quien huye y luego cae cuenta una sola vez.
func _on_lost(member: EnemyCombatant) -> void:
	if _lost.has(member):
		return
	_lost.append(member)
	_pending.append(rules.reaction_seconds)


func _forget(member: EnemyCombatant) -> void:
	_members.erase(member)
	_lost.erase(member)
	for link: Array in [
		[member.defeated, _on_lost.bind(member)],
		[member.fled, _on_fled.bind(member)],
		[member.tree_exiting, _forget.bind(member)],
	]:
		var source: Signal = link[0]
		var target: Callable = link[1]
		if source.is_connected(target):
			source.disconnect(target)
