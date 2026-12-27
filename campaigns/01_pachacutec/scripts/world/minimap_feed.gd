class_name MinimapFeed
extends Node
## Tiene al día el mapa de la esquina: por dónde va el jugador, lo que descubre y
## lo que le queda por hacer. Lo quita de la vista cuando estorba.

## Los encargos cambian con la hora y las conversaciones, no a cada fotograma.
const GOAL_SECONDS: float = 0.5

var minimap: Minimap = null
var _world: RegionWorld = null
var _ui: RegionUi = null
var _sheet: MapSheet = null
var _wait: float = 0.0


func setup(world: RegionWorld, ui: RegionUi, layer: CanvasLayer) -> void:
	_world = world
	_ui = ui
	minimap = Minimap.new()
	minimap.name = "Minimap"
	layer.add_child(minimap)
	# Debajo del HUD: la pausa y los avisos quedan encima.
	layer.move_child(minimap, 0)
	world.get_discovery().poi_discovered.connect(_on_discovered)


func _process(delta: float) -> void:
	var hud: PlayerHud = _ui.hud
	minimap.visible = hud.visible and not hud.is_cinematic() and not hud.is_journal_open()
	if not minimap.visible:
		return
	if _sheet == null:
		_sheet = RegionMap.sheet_for(_world)
		minimap.show_sheet(_sheet)
	_wait -= delta
	if _wait <= 0.0:
		_wait = GOAL_SECONDS
		RegionMap.refresh_goals(_sheet, _world)
		minimap.refresh_marks()
	var player: PlayerFPS = _world.get_player()
	var at: Vector3 = player.global_position
	minimap.follow(Vector2(at.x, at.z), player.global_rotation.y)


func _on_discovered(_id: StringName) -> void:
	_sheet = null
