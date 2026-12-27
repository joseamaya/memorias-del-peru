shader_type canvas_item;
// Pinta el plano del mapa y, si se pide, lo recorta en redondo (más barato que
// `clip_children`, que copia la pantalla entera). El suelo llega como pendiente
// en grises: el límite entre llano y ladera queda nítido a cualquier escala.

uniform bool is_ground = false;
uniform vec4 ground_color : source_color = vec4(1.0);
uniform vec4 hillside_color : source_color = vec4(1.0);
uniform vec4 steep_color : source_color = vec4(1.0);
// Pendiente, de 0 a 1 (90 grados): fin del llano y principio de lo escarpado.
uniform float flat_until = 0.13;
uniform float steep_from = 0.34;
uniform vec2 center = vec2(0.0);
// Cero: sin recorte.
uniform float radius = 0.0;

varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float past(float slope, float limit) {
	float soft = max(fwidth(slope), 0.0005) * 0.75;
	return smoothstep(limit - soft, limit + soft, slope);
}

void fragment() {
	if (is_ground) {
		float slope = texture(TEXTURE, UV).r;
		vec4 tone = mix(ground_color, hillside_color, past(slope, flat_until));
		COLOR = mix(tone, steep_color, past(slope, steep_from));
	}
	if (radius > 0.0) {
		COLOR.a *= 1.0 - smoothstep(radius - 1.0, radius, distance(spot, center));
	}
}
