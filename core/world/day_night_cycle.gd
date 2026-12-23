class_name DayNightCycle
extends Node
## Ata el sol, el ambiente y la niebla al reloj del mundo.
##
## `WorldClock` marca la hora; este nodo la traduce a luz. El sol sale por el este
## (+X), culmina al norte (−Z), como en el hemisferio sur, y se pone por el oeste:
## con un rumbo fijo, la montaña dejaba el arrabal a oscuras media mañana.
## La noche y el amanecer son reconstrucción de ambiente (R).
##
## Los interiores no dependen de este nodo: su sala lleva luz propia.

const DAY_MINUTES: float = 1440.0
## Hora a la que el sol cruza el horizonte por la mañana.
const SUNRISE_HOUR: float = 6.0
## Elevación máxima del sol a mediodía, en grados.
const MAX_ELEVATION: float = 70.0
## Por debajo de esta elevación el sol deja de iluminar.
const SUN_MIN_ELEVATION: float = -2.0

const DAY_SUN_COLOR: Color = Color(1.0, 0.96, 0.90)
const LOW_SUN_COLOR: Color = Color(1.0, 0.62, 0.35)
const DAY_SUN_ENERGY: float = 1.35
## Elevación con la que el sol ya calienta con toda su fuerza.
const FULL_SUN_ELEVATION: float = 22.0
## Luz diurna con la que el ambiente ya es de pleno día.
const FULL_DAYLIGHT: float = 0.22

const DAY_AMBIENT_COLOR: Color = Color(0.62, 0.66, 0.72)
const NIGHT_AMBIENT_COLOR: Color = Color(0.10, 0.14, 0.26)
## Con el sol bajo, la luz que rebota en las laderas también es dorada.
const LOW_AMBIENT_COLOR: Color = Color(0.86, 0.68, 0.54)
const DAY_AMBIENT_ENERGY: float = 0.95
const NIGHT_AMBIENT_ENERGY: float = 0.35

const DAY_FOG_COLOR: Color = Color(0.66, 0.74, 0.86)
const NIGHT_FOG_COLOR: Color = Color(0.10, 0.13, 0.20)
const DUSK_FOG_COLOR: Color = Color(0.55, 0.42, 0.40)
const DAY_FOG_DENSITY: float = 0.00025
const CLOUD_COLOR: Color = Color(1.0, 0.99, 0.97)
const NIGHT_FOG_DENSITY: float = 0.0009

## Rebote cálido del suelo sobre las caras en sombra.
const DAY_FILL_COLOR: Color = Color(0.95, 0.82, 0.64)
const NIGHT_FILL_COLOR: Color = Color(0.45, 0.55, 0.85)
const DAY_FILL_ENERGY: float = 0.25
const NIGHT_FILL_ENERGY: float = 0.15

var _sun: DirectionalLight3D = null
var _fill: DirectionalLight3D = null
var _environment: Environment = null
var _clouds: ShaderMaterial = null
var _last_minute: int = -1


func _ready() -> void:
	add_to_group(&"day_night_cycle")
	_apply_from_clock()


func setup(sun: DirectionalLight3D, fill: DirectionalLight3D, environment: Environment) -> void:
	_sun = sun
	_fill = fill
	_environment = environment


## Nubes que se tiñen con la hora: sin esto brillarían de noche.
func set_clouds(material: ShaderMaterial) -> void:
	_clouds = material


func _process(_delta: float) -> void:
	var clock: WorldClockService = WorldClockService.instance()
	if clock == null:
		return
	var minute: int = clock.get_minute_of_day()
	if minute == _last_minute:
		return
	_last_minute = minute
	_apply(minute)


func get_sun() -> DirectionalLight3D:
	return _sun


func get_fill() -> DirectionalLight3D:
	return _fill


func get_environment() -> Environment:
	return _environment


## Aplica la luz de una hora concreta. Público para pruebas y capturas.
func apply_minute(minute: float) -> void:
	_apply(minute)


func _apply_from_clock() -> void:
	var clock: WorldClockService = WorldClockService.instance()
	if clock == null:
		return
	var minute: int = clock.get_minute_of_day()
	_last_minute = minute
	_apply(minute)


## Luz diurna (0–1) de una hora del día. La antorcha del jugador la usa para
## encenderse sola al caer el sol, sin repetir la fórmula del sol.
static func daylight_at(minute: float) -> float:
	var normalized: float = fposmod(minute, DAY_MINUTES) / DAY_MINUTES
	return clampf(sin((normalized - SUNRISE_HOUR / 24.0) * TAU), 0.0, 1.0)


func _apply(minute: float) -> void:
	var normalized: float = fposmod(minute, DAY_MINUTES) / DAY_MINUTES
	# A las 6:00 el sol sale por el horizonte; a las 12:00 está en lo alto.
	var angle: float = (normalized - SUNRISE_HOUR / 24.0) * TAU
	var tilt: float = deg_to_rad(MAX_ELEVATION)
	var to_sun: Vector3 = Vector3(cos(angle), sin(angle) * sin(tilt), -sin(angle) * cos(tilt))
	var daylight: float = daylight_at(minute)
	var dusk: float = clampf(1.0 - absf(sin(angle)) * 4.0, 0.0, 1.0)
	_apply_sun(to_sun, daylight)
	var brightness: float = smoothstep(0.0, FULL_DAYLIGHT, daylight)
	_apply_environment(brightness, dusk, 1.0 - smoothstep(0.2, 0.65, daylight))
	_apply_fill(brightness)


func _apply_sun(to_sun: Vector3, daylight: float) -> void:
	if _sun == null:
		return
	var elevation: float = rad_to_deg(asin(to_sun.y))
	_sun.basis = Basis.looking_at(-to_sun)
	_sun.visible = elevation > SUN_MIN_ELEVATION
	if not _sun.visible:
		_sun.light_energy = 0.0
		return
	# Rampa suave desde el horizonte: sin ella, la energía salta al salir el sol.
	var strength: float = smoothstep(SUN_MIN_ELEVATION, FULL_SUN_ELEVATION, elevation)
	_sun.light_energy = DAY_SUN_ENERGY * strength
	_sun.light_color = LOW_SUN_COLOR.lerp(DAY_SUN_COLOR, clampf(daylight * 1.6, 0.0, 1.0))


func _apply_environment(daylight: float, dusk: float, low_sun: float) -> void:
	if _environment == null:
		return
	var warmth: float = clampf(dusk, 0.0, 1.0)
	var day_color: Color = DAY_AMBIENT_COLOR.lerp(LOW_AMBIENT_COLOR, low_sun * 0.8)
	var ambient_color: Color = NIGHT_AMBIENT_COLOR.lerp(day_color, daylight)
	_environment.ambient_light_color = ambient_color
	_environment.ambient_light_energy = lerpf(NIGHT_AMBIENT_ENERGY, DAY_AMBIENT_ENERGY, daylight)
	var fog_color: Color = NIGHT_FOG_COLOR.lerp(DAY_FOG_COLOR, daylight)
	fog_color = fog_color.lerp(DUSK_FOG_COLOR, maxf(warmth * 0.55, low_sun * daylight * 0.45))
	_environment.fog_light_color = fog_color
	_environment.fog_density = lerpf(NIGHT_FOG_DENSITY, DAY_FOG_DENSITY, daylight)
	if _clouds != null:
		var lit: Color = NIGHT_FOG_COLOR.lerp(CLOUD_COLOR, daylight)
		_clouds.set_shader_parameter(
			"cloud_light", lit.lerp(LOW_SUN_COLOR, warmth * daylight * 0.5)
		)
		_clouds.set_shader_parameter("cloud_shadow", lit * Color(0.68, 0.72, 0.80))


func _apply_fill(daylight: float) -> void:
	if _fill == null:
		return
	_fill.light_color = NIGHT_FILL_COLOR.lerp(DAY_FILL_COLOR, daylight)
	_fill.light_energy = lerpf(NIGHT_FILL_ENERGY, DAY_FILL_ENERGY, daylight)
