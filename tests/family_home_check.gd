extends SceneTree
## Volver a casa (F4 4.2.4): quién está dentro según la hora y la fase, qué dice
## cada día, cómo llega andando y qué queda tras guardar y cargar.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const CAMPAIGN: StringName = &"01_pachacutec"
const AUTO: StringName = SaveManagerService.AUTO_SLOT
const SETTLE_FRAMES: int = 600
const MOTHER: StringName = &"npc_madre"
const SISTER: StringName = &"npc_hermana"

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("family_home_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(1, 480)
	var world: RegionWorld = await _spawn()
	if world != null:
		_steps.check("nota de Yauri en el diario", world.get_journal().has(FamilyHome.MEMORY_ID))
		await _check_who_is_home(world)
		await _check_conversation(world)
		await _check_walks_home(world)
		await _check_enter_from_the_air(world)
		await _check_round_trip(world)
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("FAMILY")
	quit(0 if ok else 1)


func _check_who_is_home(world: RegionWorld) -> void:
	await _expect_home(world, "mañana", 1, 480, [MOTHER])
	await _expect_home(world, "mediodía", 1, 660, [SISTER])
	await _expect_home(world, "tarde en paz", 1, 900, [MOTHER])
	await _expect_home(world, "noche", 1, 1300, [MOTHER, SISTER])
	WorldPhases.advance_to(WorldPhases.NOTICIA)
	await _expect_home(world, "tarde en la noticia", 1, 900, [MOTHER, SISTER])
	# En las otras casas con puerta no vive nadie de los datos.
	var other: InteriorDoor = _doors(world)[1]
	world.get_player().global_position = other.global_position + Vector3(0.0, 1.0, 2.4)
	world.get_interiors().enter(other)
	_steps.check("casa ajena vacía", _residents(world).is_empty())
	world.get_interiors().exit()


func _check_conversation(world: RegionWorld) -> void:
	var first: Array[StringName] = await _expect_home(world, "día 1", 1, 660, [SISTER])
	var second: Array[StringName] = await _expect_home(world, "día 2", 2, 660, [SISTER])
	_steps.check("día 1 en la noticia", first == [&"casa_hermana_noticia_1"])
	_steps.check("día 2 dice otra cosa", second == [&"casa_hermana_noticia_2"])
	await _go_home(world, 2, 660)
	world.get_interiors().enter(_doors(world)[0])
	await process_frame
	var talks: Array[Node] = world.get_interiors().get_room().find_children(
		"*", "NpcInteractable", true, false
	)
	var talk: NpcInteractable = talks[0] as NpcInteractable if talks.size() == 1 else null
	_steps.check("se puede hablar dentro", talk != null and talk.is_available())
	if talk != null:
		talk.interact(world.get_player())
		_steps.check("conversación abierta", world.get_dialogue().is_active())
		world.get_dialogue().runner.choose(0)
		world.get_dialogue().runner.advance()
		_steps.check("conversación cerrada", not world.get_dialogue().is_active())
	world.get_interiors().exit()


## A la vista del jugador no desaparece: llega andando y entonces entra.
func _check_walks_home(world: RegionWorld) -> void:
	var director: NpcDirector = world.get_population().get_director()
	await _go_home(world, 3, 660)
	_steps.check("la madre está fuera", director.get_lod(MOTHER) != NpcSimActor.Lod.DORMANT)
	WorldClockService.instance().set_time(3, 780)
	for _i: int in 3:
		await process_frame
	_steps.check("vuelve andando", not director.is_indoors(MOTHER))
	_steps.check("se la ve volver", director.get_lod(MOTHER) != NpcSimActor.Lod.DORMANT)
	director.advance(60.0)
	director.update_lod()
	_steps.check("entra al llegar", director.is_indoors(MOTHER))
	_steps.check("ya no está en la calle", director.get_lod(MOTHER) == NpcSimActor.Lod.DORMANT)


## Quien pulsa la acción en pleno salto entra igual que quien llega andando.
func _check_enter_from_the_air(world: RegionWorld) -> void:
	await _go_home(world, 3, 1300)
	var player: PlayerFPS = world.get_player()
	player.global_position += Vector3(0.0, 1.0, 0.0)
	await physics_frame
	_steps.check("entra desde el aire", not player.is_on_floor())
	world.get_interiors().enter(_doors(world)[0])
	for _i: int in 30:
		await physics_frame
	var room: InteriorRoom = world.get_interiors().get_room()
	var distance: float = player.global_position.distance_to(room.global_position)
	_steps.check("sigue dentro de la sala", distance < InteriorRoom.WIDTH)
	world.get_interiors().exit()


func _check_round_trip(world: RegionWorld) -> void:
	await _go_home(world, 4, 1300)
	_steps.check("guarda", world.get_session().save_auto())
	world.queue_free()
	await process_frame
	await process_frame
	WorldStateService.instance().clear()
	SaveManagerService.instance().request_load(CAMPAIGN, AUTO)
	var loaded: RegionWorld = await _spawn()
	if loaded == null:
		return
	var said: Array[StringName] = await _expect_home(loaded, "al cargar", 4, 1300, [MOTHER, SISTER])
	_steps.check(
		"misma conversación al cargar", said == [&"casa_madre_noticia_2", &"casa_hermana_noticia_2"]
	)
	_steps.check("nota una sola vez", loaded.get_journal().has(FamilyHome.MEMORY_ID))
	loaded.queue_free()
	await process_frame


## Entra en casa a esa hora, comprueba quién hay y devuelve lo que dirían.
func _expect_home(
	world: RegionWorld, label: String, day: int, minute: int, expected: Array[StringName]
) -> Array[StringName]:
	await _go_home(world, day, minute)
	world.get_interiors().enter(_doors(world)[0])
	await process_frame
	var ids: Array[StringName] = []
	var said: Array[StringName] = []
	for actor: NpcSimActor in _residents(world):
		ids.append(actor.id)
		said.append(actor.definition.dialogue_id)
	_steps.check("%s: en casa %s" % [label, expected], ids == expected)
	world.get_interiors().exit()
	return said


## Deja al jugador ante su puerta y a cada vecino en su sitio de esa hora.
func _go_home(world: RegionWorld, day: int, minute: int) -> void:
	var director: NpcDirector = world.get_population().get_director()
	var door: InteriorDoor = _doors(world)[0]
	world.get_player().global_position = door.global_position + Vector3(0.0, 1.0, 2.4)
	WorldClockService.instance().set_time(day, minute)
	for _i: int in 3:
		await process_frame
	director.teleport_to_goal()
	for _i: int in 2:
		await process_frame


func _residents(world: RegionWorld) -> Array[NpcSimActor]:
	var result: Array[NpcSimActor] = []
	for node: Node in world.get_interiors().get_room().get_children():
		if node is NpcSimActor:
			result.append(node as NpcSimActor)
	return result


func _doors(world: RegionWorld) -> Array[InteriorDoor]:
	var city: CuscoBlockout = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
	return city.get_interior_doors()


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			# Las rutas necesitan el navmesh sincronizado.
			for _j: int in 60:
				await process_frame
			return world
	_steps.check("mundo listo", false)
	return null
