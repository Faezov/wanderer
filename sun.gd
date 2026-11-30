extends DirectionalLight3D

@export var day_length: float = 100.0
@export var world_environment: WorldEnvironment
@export var sun_size: float = 1.5


func _ready() -> void:
	light_angular_distance = sun_size
	sky_mode = SKY_MODE_LIGHT_AND_SKY


func _process(delta: float) -> void:
	# Rotate the sun continuously.
	rotation_degrees.x = fposmod(
		rotation_degrees.x + 360.0 * delta / maxf(day_length, 1.0),
		360.0
	)

	# Sun altitude: -1 = midnight, 1 = midday.
	var altitude = global_transform.basis.z.normalized().y

	# Smooth transitions between night, twilight and day.
	var daylight = smoothstep(0.0, 0.65, altitude)
	var twilight = smoothstep(-0.20, 0.15, altitude)

	# Golden hour peaks near the horizon.
	var golden_hour = (
		smoothstep(-0.18, 0.05, altitude)
		* (1.0 - smoothstep(0.05, 0.45, altitude))
	)

	# Direct sunlight.
	light_energy = smoothstep(0.0, 0.25, altitude) * (
		0.65 + daylight * 0.65
	)

	light_color = Color("#FF8844").lerp(
		Color("#FFF4DE"), daylight
	)

	# Update the environment.
	if not world_environment or not world_environment.environment:
		return

	var env = world_environment.environment

	# Sky colours.
	var sky_top = Color("#071024").lerp(
		Color("#447CB5"), twilight
	)

	sky_top = sky_top.lerp(
		Color("#665478"), golden_hour * 0.65
	)

	var horizon = Color("#192239").lerp(
		Color("#CBDDE8"), twilight
	)

	horizon = horizon.lerp(
		Color("#FFAA70"), golden_hour
	)

	# Ambient illumination.
	env.ambient_light_energy = lerpf(
		0.12, 0.65, twilight
	)

	env.ambient_light_color = Color("#647BAA").lerp(
		Color("#D9E5F0"), twilight
	)

	env.ambient_light_color = env.ambient_light_color.lerp(
		Color("#FFD0A0"), golden_hour * 0.6
	)

	# Keep atmospheric fog consistent with the sky.
	env.fog_light_color = horizon
	env.background_color = horizon

	# Update procedural sky.
	if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var sky = env.sky.sky_material as ProceduralSkyMaterial

		sky.sky_top_color = sky_top
		sky.sky_horizon_color = horizon
		sky.ground_horizon_color = horizon

		sky.ground_bottom_color = Color("#101522").lerp(
			Color("#55594A"), twilight
		)
