extends RefCounted
## Comprueba las capas y máscaras de colisión del jugador.


func test_player_collision_layers() -> bool:
	var packed: PackedScene = load("res://core/player/player_fps.tscn") as PackedScene
	if packed == null:
		return false
	var player: PlayerFPS = packed.instantiate() as PlayerFPS
	if player == null:
		return false
	# Capa 2: jugador. Máscara 57 = mundo (1) + guerreros (8) + aliados (16) + vecinos (32):
	# el jugador no atraviesa a nadie.
	var ok: bool = player.collision_layer == 2 and player.collision_mask == 57
	player.free()
	return ok
