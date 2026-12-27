shader_type canvas_item;
// Recorta en redondo lo que dibuja el mapa de la esquina. Es más barato que
// `clip_children`, que copia la pantalla entera.

uniform vec2 center = vec2(0.0);
uniform float radius = 100.0;

varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a *= 1.0 - smoothstep(radius - 1.0, radius, distance(spot, center));
}
