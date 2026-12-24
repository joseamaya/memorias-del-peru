extends SceneTree
## Los vecinos tienen cuerpo: el jugador no los atraviesa ni se sube a ellos, y
## ninguno lo deja encerrado ni se queda parado para siempre delante de él.

const PLAYER: String = "res://core/player/player_fps.tscn"
const POPULATION: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
## Menos distancia entre los dos ejes sería estar dentro del vecino.
const MIN_GAP: float = 0.6
const FEET_TOLERANCE: float = 0.1

var _steps: CheckSteps = CheckSteps.new()
var _player: PlayerFPS = null
var _definition: NpcDefinition = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_definition = (load(POPULATION) as PopulationDefinition).npcs[0]
	_build_floor()
	_player = (load(PLAYER) as PackedScene).instantiate() as PlayerFPS
	root.add_child(_player)
	await _check_walk_into()
	await _check_jump()
	await _check_waits()
	await _check_overlap()
	var ok: bool = _steps.is_ok()
	_steps.report("NEIGHBOUR_BODY")
	quit(0 if ok else 1)


## Andar y correr de frente: se para delante, con los pies en el suelo.
func _check_walk_into() -> void:
	for running: bool in [false, true]:
		var actor: NpcSimActor = _spawn(Vector3.ZERO, PackedVector3Array())
		await _place(Vector3(0.0, 0.0, 3.0))
		if running:
			Input.action_press("run")
		var seen: Vector2 = await _push(actor, 150, false)
		Input.action_release("run")
		var title: String = "corriendo" if running else "andando"
		_steps.check("%s no se atraviesa (%.2f m)" % [title, seen.x], seen.x >= MIN_GAP)
		_steps.check("%s no se sube (%.2f m)" % [title, seen.y], seen.y <= FEET_TOLERANCE)
		await _clear(actor)


## Saltando sin parar contra él tampoco se le sube encima.
func _check_jump() -> void:
	var actor: NpcSimActor = _spawn(Vector3.ZERO, PackedVector3Array())
	await _place(Vector3(0.0, 0.0, 2.0))
	var seen: Vector2 = await _push(actor, 300, true)
	_steps.check("saltando no se pasa por encima (%.2f m)" % seen.x, seen.x >= MIN_GAP)
	await _clear(actor)


## Un vecino en marcha espera ante el jugador; si no se aparta, sigue su camino.
func _check_waits() -> void:
	var path: PackedVector3Array = PackedVector3Array([Vector3(0.0, 0.0, -5.0)])
	var actor: NpcSimActor = _spawn(Vector3(0.0, 0.0, 5.0), path)
	await _place(Vector3.ZERO)
	var waited: float = 0.0
	var arrived: bool = false
	for _i: int in 900:
		var before: Vector3 = actor.position
		var delta: float = 1.0 / Engine.physics_ticks_per_second
		actor.advance(delta)
		await physics_frame
		if actor.position.is_equal_approx(before):
			waited += delta
		if actor.position.z < -4.9:
			arrived = true
			break
	_steps.check("espera ante el jugador (%.1f s)" % waited, waited >= 1.0 and waited < 5.0)
	_steps.check("y al final llega", arrived)
	var moved: float = Vector2(_player.position.x, _player.position.z).length()
	_steps.check("sin arrastrarlo (%.2f m)" % moved, moved < 0.3)
	await _clear(actor)


## Aparece encima del jugador: deja salir, y al salir vuelve a tener cuerpo.
func _check_overlap() -> void:
	await _place(Vector3.ZERO)
	var actor: NpcSimActor = _spawn(Vector3(0.1, 0.0, 0.0), PackedVector3Array())
	for _i: int in 30:
		await physics_frame
	var pushed: float = Vector2(_player.position.x, _player.position.z).length()
	_steps.check("no lo expulsa de golpe (%.2f m)" % pushed, pushed < 0.1)
	Input.action_press("move_forward")
	for _i: int in 60:
		await physics_frame
	Input.action_release("move_forward")
	_steps.check("se puede salir", _player.position.z < -1.5)
	_player.rotation.y = PI
	var seen: Vector2 = await _push(actor, 120, false)
	_player.rotation.y = 0.0
	_steps.check("y ya no se vuelve a entrar (%.2f m)" % seen.x, seen.x >= MIN_GAP)
	await _clear(actor)


## Empuja hacia delante. Devuelve lo más cerca que estuvo y lo más alto que subió.
func _push(actor: NpcSimActor, frames: int, jumping: bool) -> Vector2:
	var nearest: float = INF
	var highest: float = 0.0
	Input.action_press("move_forward")
	for index: int in frames:
		if jumping and index % 10 == 0:
			Input.action_press("jump")
		elif jumping:
			Input.action_release("jump")
		await physics_frame
		var way: Vector3 = _player.global_position - actor.global_position
		nearest = minf(nearest, Vector2(way.x, way.z).length())
		highest = maxf(highest, _player.global_position.y)
	Input.action_release("move_forward")
	Input.action_release("jump")
	return Vector2(nearest, highest)


func _place(at: Vector3) -> void:
	_player.global_position = at + Vector3.UP * 0.05
	_player.velocity = Vector3.ZERO
	for _i: int in 20:
		await physics_frame


func _spawn(at: Vector3, path: PackedVector3Array) -> NpcSimActor:
	var mover: NpcMover = NpcMover.new()
	mover.set_path(path)
	var actor: NpcSimActor = NpcSimActor.new()
	actor.setup(_definition, mover)
	actor.position = at + Vector3.UP * NpcDirector.BODY_OFFSET
	root.add_child(actor)
	actor.set_lod(NpcSimActor.Lod.ANIMATED)
	return actor


func _clear(actor: NpcSimActor) -> void:
	actor.queue_free()
	await physics_frame


func _build_floor() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	root.add_child(body)
