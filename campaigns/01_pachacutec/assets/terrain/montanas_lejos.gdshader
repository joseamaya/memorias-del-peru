shader_type spatial;
// Sierra lejana: el color y el relieve fino salen de los mapas que calcula
// tools/build_mountain_relief.py, así que la malla puede ser sencilla.
render_mode specular_disabled;

uniform sampler2D tint_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float half_extent = 8192.0;
// Color medio de las texturas del terreno cercano, para que no se note la junta.
uniform vec3 grass : source_color = vec3(0.43, 0.41, 0.28);
uniform vec3 stone : source_color = vec3(0.45, 0.41, 0.36);
uniform vec3 snow : source_color = vec3(0.90, 0.92, 0.95);
uniform float snow_from = 4780.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 at = place.xz / (half_extent * 2.0) + 0.5;
	vec3 up = normalize(texture(normal_map, at).xyz * 2.0 - 1.0);
	vec3 ground = mix(stone, grass, smoothstep(0.76, 0.86, up.y));
	vec3 tint = texture(tint_map, at).rgb;
	float white = smoothstep(snow_from, snow_from + 90.0, place.y + (tint.g - 0.7) * 250.0);
	white *= smoothstep(0.58, 0.74, up.y);
	ALBEDO = mix(ground * tint, snow, white);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}
