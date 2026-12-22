extends RefCounted
## Comprueba que los cuatro perfiles cargan con sus valores clave.

const LOW: String = "res://core/systems/graphics/profiles/low.tres"
const MEDIUM: String = "res://core/systems/graphics/profiles/medium.tres"
const HIGH: String = "res://core/systems/graphics/profiles/high.tres"
const ULTRA: String = "res://core/systems/graphics/profiles/ultra.tres"


func test_graphics_profiles_load() -> bool:
	var low: GraphicsProfile = load(LOW) as GraphicsProfile
	var medium: GraphicsProfile = load(MEDIUM) as GraphicsProfile
	var high: GraphicsProfile = load(HIGH) as GraphicsProfile
	var ultra: GraphicsProfile = load(ULTRA) as GraphicsProfile
	if low == null or medium == null or high == null or ultra == null:
		return false
	return (
		not low.volumetric_fog_enabled
		and not medium.volumetric_fog_enabled
		and high.volumetric_fog_enabled
		and ultra.volumetric_fog_enabled
		and not low.ssao_enabled
		and medium.ssao_enabled
		and high.ssao_enabled
		and ultra.sdfgi_enabled
		and low.shadow_atlas_size < medium.shadow_atlas_size
		and medium.shadow_atlas_size < high.shadow_atlas_size
		and low.shadow_filter_quality == RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW
		and ultra.shadow_filter_quality == RenderingServer.SHADOW_QUALITY_SOFT_HIGH
	)


## Un perfil más bajo nunca pinta más píxeles que el siguiente. Hasta la tarea
## 4.1.4 de F4, Bajo tenía escala 0,75 y Medio 0,68: Bajo medía menos FPS.
func test_render_scale_never_drops_with_quality() -> bool:
	var previous: float = 0.0
	for path: String in [LOW, MEDIUM, HIGH, ULTRA]:
		var profile: GraphicsProfile = load(path) as GraphicsProfile
		if profile == null or profile.render_scale < previous:
			return false
		previous = profile.render_scale
	var low: GraphicsProfile = load(LOW) as GraphicsProfile
	var medium: GraphicsProfile = load(MEDIUM) as GraphicsProfile
	return low.render_scale < medium.render_scale
