// Agua que baja: arroyo y salto. U cruza la corriente y V la recorre, en metros;
// el rojo del vértice dice cuánta espuma lleva. No simula nada: el dibujo corre.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 deep : source_color = vec4(0.27, 0.36, 0.35, 1.0);
uniform vec4 foam : source_color = vec4(0.86, 0.90, 0.90, 1.0);
uniform float speed = 1.6;
uniform float width = 1.4;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float white = COLOR.r;
	// Hebras largas en la dirección de la corriente; en el salto, más finas.
	float run = UV.y - TIME * speed * (1.0 + 2.2 * white);
	float across = UV.x * width;
	float strands = grain(vec2(across * 9.0, run * mix(3.4, 0.9, white))) * 0.55;
	strands += grain(vec2(across * 21.0 + 7.0, run * mix(8.0, 2.1, white))) * 0.45;
	float froth = smoothstep(0.62 - 0.46 * white, 1.12 - 0.52 * white, strands);
	// De lejos las hebras no se distinguen y parpadeaban: queda su media.
	froth = mix(froth, 0.12 + 0.6 * white, smoothstep(25.0, 70.0, length(VERTEX)));
	float side = min(UV.x, 1.0 - UV.x) * width;
	float torn = grain(vec2(UV.x * 3.0, UV.y * 1.3)) * 0.22 + strands * 0.25 * white;
	ALBEDO = mix(deep.rgb, foam.rgb, froth);
	ROUGHNESS = mix(0.1, 0.7, froth);
	SPECULAR = 0.5;
	ALPHA = smoothstep(torn * 0.6, torn + 0.14, side) * mix(0.86, 0.55 + 0.45 * froth, white);
}
