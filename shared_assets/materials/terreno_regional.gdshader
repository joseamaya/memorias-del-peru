// Suelo de la región: hierba con la tierra y el pasto del mapa de color.
//
// Sale del sombreador de Terrain3D 1.1 (MIT, © Cory Petkovsek, Roope Palmroos y
// colaboradores; ver `addons/terrain_3d/LICENSE.txt`). El original mezcla hasta
// ocho lecturas por píxel para poder pintar 32 texturas. Aquí hay una sola, la
// número 0, y no se pinta a mano: no se leen el mapa de control ni la segunda
// textura, y lejos basta una muestra en lugar de cuatro.
//
// **Si algún día se pintan texturas o agujeros, hay que volver al original.**
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, skip_vertex_transform;

group_uniforms private;
uniform vec3 _target_pos = vec3(0.f);
uniform float _mesh_size = 48.f;
uniform float _subdiv = 1.f;
uniform uint _background_mode = 1u;
uniform uint _mouse_layer = 0x80000000u;
uniform float _vertex_spacing = 1.0;
uniform float _vertex_density = 1.0;
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625;
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform vec2 _region_locations[1024];
uniform float _texture_normal_depth_array[32];
uniform float _texture_ao_strength_array[32];
uniform float _texture_ao_affect_array[32];
uniform float _texture_uv_scale_array[32];
uniform vec2 _texture_detile_array[32];
uniform vec4 _texture_color_array[32];
uniform vec3 _light_direction = vec3(0.0);
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _color_maps : source_color, filter_linear_mipmap, repeat_disable;
uniform highp sampler2DArray _texture_array_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2DArray _texture_array_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

// Con menos peso que esto, un vértice no se nota y no se lee su textura.
uniform float min_weight = 0.12;
// Desde estos metros se pasa de cuatro muestras a la del vértice más cercano.
uniform vec2 single_sample = vec2(16.0, 30.0);

// Escala con la que el original dibuja una textura sin escala pintada.
const float PAINT_SCALE = 0.5;

varying vec3 v_vertex;

ivec3 get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * _region_texel_size)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	int is_region = bounds * int(raw_index >= 0) * int(raw_index <  1024 );
	int is_dummy = bounds * int(map_val < 0);
	int layer_index = is_region * raw_index
	+ is_dummy * (map_val - 1)
	- (1 - is_region - is_dummy);
	return ivec3(ivec2(mod(r_uv, _region_size)), layer_index);
}
vec3 get_index_uv(const vec2 uv2) {
	ivec2 pos = ivec2(floor(uv2)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	int is_region = bounds * int(raw_index >= 0) * int(raw_index <  1024 );
	int is_dummy = bounds * int(map_val < 0);
	int layer_index = is_region * raw_index
	+ is_dummy * (map_val - 1)
	- (1 - is_region - is_dummy);
	return vec3(uv2 - _region_locations[layer_index], float(layer_index));
}
bool is_none_bg(const vec2 uv) {
	ivec4 regions = ivec4(
	get_index_coord(uv - vec2(0.5, 0.0)).z,
	get_index_coord(uv - vec2(0.0, 0.5)).z,
	get_index_coord(uv + vec2(1.0, 0.0)).z,
	get_index_coord(uv + vec2(0.0, 1.0)).z);
	return any(equal(regions, ivec4(-1)));
}

void vertex() {
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float scale = MODEL_MATRIX[0][0];
	float inv_scale = 1.0 / scale;
	float max_xz = max(abs(v_vertex.x - _target_pos.x), abs(v_vertex.z - _target_pos.z));
	float vertex_lerp = smoothstep(0.0, 1.0, (max_xz * inv_scale - _mesh_size - 4.0) / (_mesh_size - 4.0));
	vec2 vertex_fract = fract(VERTEX.xz * 0.5) * 2.0;
	vec2 shift = (scale < _vertex_spacing / _subdiv + 1e-6) ?
	mix(vertex_fract, vec2(vertex_fract.x, -vertex_fract.y),
	round(fract(round(mod(v_vertex.z * inv_scale, 4.0)) *
	round(mod(v_vertex.x * inv_scale, 4.0)) * 0.25))) :
	vertex_fract * round((fract(v_vertex.xz * 0.25 * inv_scale) - 0.5) * 4.0);
	vec2 start_pos = v_vertex.xz * _vertex_density;
	vec2 end_pos = (v_vertex.xz - shift * scale) * _vertex_density;
	v_vertex.xz -= shift * scale * vertex_lerp;
	UV = v_vertex.xz * _vertex_density;
	UV2 = fma(UV, vec2(_region_texel_size), vec2(0.5 * _region_texel_size));
	if (!(CAMERA_VISIBLE_LAYERS == _mouse_layer) && _background_mode == 0u && is_none_bg(UV)) {
		v_vertex.x = 0. / 0.;
	} else {
		ivec3 coord_a = get_index_coord(start_pos);
		ivec3 coord_b = get_index_coord(end_pos);
		v_vertex.y = mix(texelFetch(_height_maps, coord_a, 0).r, texelFetch(_height_maps, coord_b, 0).r, vertex_lerp);
	}
	VERTEX = (VIEW_MATRIX * vec4(v_vertex, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}

float random(in vec2 xy) {
	return fract(sin(dot(xy, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 rotate_vec2(const vec2 v, const vec2 cs) {
	return vec2(cs.x * v.x + cs.y * v.y, cs.x * v.y - cs.y * v.x);
}

float height_of(const ivec3 index) {
	return texelFetch(_height_maps, index, 0).r;
}

// Suma la hierba vista desde un vértice, girada para que no se repita. Devuelve su
// peso, que crece con la altura del dibujo.
float add_grass(vec2 corner, float weight, vec4 grad, inout vec4 color, inout vec4 bump, inout float shade) {
	float scale = _texture_uv_scale_array[0] * PAINT_SCALE;
	vec2 center = floor(corner * _vertex_spacing * scale + 0.5);
	vec2 turn = (random(center) * 2.0 - 1.0) * _texture_detile_array[0] * TAU;
	vec2 cs = vec2(cos(turn.x), sin(turn.x));
	vec2 at = rotate_vec2(v_vertex.xz * scale - center, cs) + center + turn.y - 0.5;
	vec2 dx = rotate_vec2(grad.xy, cs);
	vec2 dy = rotate_vec2(grad.zw, cs);
	vec4 alb = textureGrad(_texture_array_albedo, vec3(at, 0.0), dx, dy);
	vec4 nrm = textureGrad(_texture_array_normal, vec3(at, 0.0), dx, dy);
	nrm.xyz = nrm.xzy * 2.0 - 1.0;
	float ao = length(nrm.xyz) * 2.0 - 1.0;
	ao = mix(ao * ao * _texture_ao_strength_array[0] + 1.0 - _texture_ao_strength_array[0], 1.0, alb.a * alb.a);
	nrm.xyz = normalize(nrm.xyz);
	nrm.xz = rotate_vec2(nrm.xz, cs);
	float total = exp2(34.0 * log2(weight + 1.0 + alb.a)) * weight;
	color += alb * total;
	bump += nrm * total;
	shade += ao * total;
	return total;
}

void fragment() {
	vec2 cell = floor(UV);
	vec2 f = min(fract(UV), 1.0 - 1e-7);
	vec4 weights = vec4((1.0 - f.x) * f.y, f.x * f.y, f.x * (1.0 - f.y), (1.0 - f.x) * (1.0 - f.y));
	vec3 ddx = dFdxCoarse(v_vertex);
	vec3 ddy = dFdyCoarse(v_vertex);
	float region_mip = log2(max(length(ddx.xz), length(ddy.xz)) * _vertex_density);

	// Inclinación: la de cada vértice, mezclada entre los cuatro de la celda.
	const vec3 o = vec3(0, 1, 2);
	ivec3 index[4];
	index[3] = get_index_coord(cell);
	bool fast = index[3].z >= 0 && max(index[3].x, index[3].y) < int(_region_size) - 2;
	index[0] = fast ? index[3] + ivec3(0, 1, 0) : get_index_coord(cell + o.xy);
	index[2] = fast ? index[3] + ivec3(1, 0, 0) : get_index_coord(cell + o.yx);
	float h3 = height_of(index[3]);
	float h2 = height_of(index[2]);
	float h0 = height_of(index[0]);
	vec3 up = normalize(vec3(h3 - h2, _vertex_spacing, h3 - h0));
	if (region_mip < 4.0) {
		index[1] = fast ? index[3] + ivec3(1, 1, 0) : get_index_coord(cell + o.yy);
		float h1 = height_of(index[1]);
		float h4 = height_of(fast ? index[3] + ivec3(1, 2, 0) : get_index_coord(cell + o.yz));
		float h5 = height_of(fast ? index[3] + ivec3(2, 1, 0) : get_index_coord(cell + o.zy));
		float h6 = height_of(fast ? index[3] + ivec3(2, 0, 0) : get_index_coord(cell + o.zx));
		float h7 = height_of(fast ? index[3] + ivec3(0, 2, 0) : get_index_coord(cell + o.xz));
		up = normalize(vec3(h0 - h1, _vertex_spacing, h0 - h7)) * weights[0]
			+ normalize(vec3(h1 - h5, _vertex_spacing, h1 - h4)) * weights[1]
			+ normalize(vec3(h2 - h6, _vertex_spacing, h2 - h1)) * weights[2]
			+ up * weights[3];
	}
	vec3 tangent = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	NORMAL = mat3(VIEW_MATRIX) * up;
	TANGENT = mat3(VIEW_MATRIX) * tangent;
	BINORMAL = mat3(VIEW_MATRIX) * normalize(cross(up, tangent));

	// Hierba. Cerca, los cuatro vértices de la celda; lejos, solo el mayor.
	vec4 grad = vec4(ddx.xz, ddy.xz) * _texture_uv_scale_array[0] * PAINT_SCALE;
	float top = max(max(weights.x, weights.y), max(weights.z, weights.w));
	float least = mix(min_weight, 1.0, smoothstep(single_sample.x, single_sample.y, length(VERTEX)));
	const vec2 corners[4] = { vec2(0, 1), vec2(1, 1), vec2(1, 0), vec2(0, 0) };
	vec4 color = vec4(0.0);
	vec4 bump = vec4(0.0);
	float shade = 0.0;
	float total = 0.0;
	for (int i = 0; i < 4; i++) {
		if (weights[i] >= min(least, top)) {
			total += add_grass(cell + corners[i], weights[i], grad, color, bump, shade);
		}
	}
	total = max(total, 1e-8);
	color /= total;
	bump /= total;

	vec2 map_at = UV2;
	vec3 region_uv = get_index_uv(map_at);
	vec4 color_map = region_uv.z > -1.0 ? textureLod(_color_maps, region_uv, max(region_mip, 0.0)) : vec4(1.0, 1.0, 1.0, 0.5);
	float wetness = 1.0 - 2.0 * color_map.a;
	float facing = clamp(dot(up, normalize(_light_direction)), 0.0, 1.0);
	ALBEDO = color.rgb * _texture_color_array[0].rgb * color_map.rgb;
	ROUGHNESS = clamp(bump.a - wetness, 0.0, 1.0);
	SPECULAR = clamp((1.0 - bump.a) * facing + wetness, 0.0, 1.0);
	NORMAL_MAP = normalize(bump.xzy) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = _texture_normal_depth_array[0] * clamp(max(length(ddx.xz), length(ddy.xz)), 1.0, 2.0);
	AO = clamp(shade / total, 0.0, 1.0);
	AO_LIGHT_AFFECT = _texture_ao_affect_array[0];
}
