class_name WallDispute
extends Node
## «La pirca entre dos casas» (S01): encargo y recuerdo en el diario.
##
## Dónde va el muro se decide al asentar la primera piedra: los dos trazos están
## en `data/pircas/` y lo que dicen los vecinos, en sus conversaciones.

const ASKED_FLAG: StringName = &"s01_pirca_pedido"
const QUEST: StringName = &"s01_pirca_encargo"
const TITLE: StringName = &"PCH_S01_PIRCA_TITULO"
const BODY: StringName = &"PCH_S01_PIRCA_CUERPO"
const MEMORY: StringName = &"s01_pirca_mem"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-049"

var _journal: Journal = null


## Debe llamarse después de colocar las pircas.
func setup(world: RegionWorld) -> void:
	_journal = world.get_journal()
	var state: WorldStateService = WorldStateService.instance()
	if state == null or _journal == null:
		return
	state.flag_changed.connect(_on_flag_changed)
	for flag: StringName in [ASKED_FLAG, WorldPhases.WALL_FLAG]:
		_on_flag_changed(flag, state.get_flag(flag))


func _on_flag_changed(key: StringName, value: int) -> void:
	if value == 0:
		return
	if key == ASKED_FLAG:
		_journal.add_quest(QUEST, TITLE, BODY)
	elif key == WorldPhases.WALL_FLAG:
		_journal.add_quest(QUEST, TITLE, BODY)
		_journal.complete_quest(QUEST)
		var side: String = "OESTE" if value == WorldPhases.WALL_WEST else "ESTE"
		var title: StringName = StringName("PCH_S01_PIRCA_MEM_%s_TITULO" % side)
		var body: StringName = StringName("PCH_S01_PIRCA_MEM_%s_CUERPO" % side)
		_journal.add_memory(MEMORY, title, body, BADGE, SOURCE)
