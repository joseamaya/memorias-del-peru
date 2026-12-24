class_name NpcLook
extends Resource
## Aspecto de un vecino: modelo con esqueleto, su atlas de color y su talla.
##
## Es contenido de campaña. Sin aspecto, el actor usa la figura de blockout
## ([NpcGestures]).

@export var model: PackedScene = null
@export var skin: Texture2D = null
## Relieve de piel, pelo y tela, y cuánto brilla cada zona. Van juntos; el modelo
## trae además en sus vértices la sombra de los huecos.
@export var relief: Texture2D = null
@export var roughness: Texture2D = null
## Escala sobre la talla del modelo; el cuerpo base mide cerca de 1,80 m.
@export var body_scale: float = 0.88
