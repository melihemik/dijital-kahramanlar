class_name Look
## Sahne ışığı: gökyüzü, güneş, ortam ve renk ayarı hazır takımları.

const PRESETS := {
	"day": {
		"top": "#2f86f2", "mid": "#69bdff", "horizon": "#c8ecff", "ground": "#8fd0f5", "sun": "#fff0c9",
		"sun_rot": Vector3(-48, -36, 0), "sun_energy": 0.95, "ambient": 0.6, "fog": "#cfeeff", "fog_density": 0.0045,
	},
	"garden": {
		"top": "#3d95f5", "mid": "#86cdff", "horizon": "#f3fbe6", "ground": "#bfe59a", "sun": "#fff0c0",
		"sun_rot": Vector3(-56, -30, 0), "sun_energy": 0.98, "ambient": 0.6, "fog": "#e3f6df", "fog_density": 0.0035,
	},
	"sea": {
		"top": "#1f7fe8", "mid": "#55b9fb", "horizon": "#d6f7ff", "ground": "#6fd4ea", "sun": "#fff3cf",
		"sun_rot": Vector3(-46, 38, 0), "sun_energy": 0.98, "ambient": 0.6, "fog": "#cdf4ff", "fog_density": 0.004,
	},
	"sunset": {
		"top": "#4a3fb0", "mid": "#c76ad0", "horizon": "#ffd3a0", "ground": "#f7a98c", "sun": "#ffd9a0",
		"sun_rot": Vector3(-34, -42, 0), "sun_energy": 0.95, "ambient": 0.62, "fog": "#ffc9b0", "fog_density": 0.004,
	},
	"city": {
		"top": "#3a2f94", "mid": "#7d5fd8", "horizon": "#ffc0dd", "ground": "#8f79d8", "sun": "#ffe6c9",
		"sun_rot": Vector3(-58, -34, 0), "sun_energy": 0.9, "ambient": 0.66, "fog": "#c9b2f5", "fog_density": 0.004,
	},
	"stage": {
		"top": "#1c1147", "mid": "#3b1f78", "horizon": "#7a3aa8", "ground": "#2a1558", "sun": "#ffeccd",
		"sun_rot": Vector3(-52, -22, 0), "sun_energy": 0.75, "ambient": 0.75, "fog": "#56308f", "fog_density": 0.006,
	},
	"room": {
		"top": "#ffd9a8", "mid": "#ffe7c4", "horizon": "#fff3de", "ground": "#e8c199", "sun": "#fff0d2",
		"sun_rot": Vector3(-58, -40, 0), "sun_energy": 0.85, "ambient": 0.6, "fog": "#ffeed6", "fog_density": 0.0,
	},
}


## Verilen köke gökyüzü + güneş ekler. Dönen sözlük: env, sun, sky.
static func apply(root: Node3D, preset: String, overrides: Dictionary = {}) -> Dictionary:
	var p: Dictionary = PRESETS[preset].duplicate()
	p.merge(overrides, true)
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/sky_toon.gdshader")
	sky_material.set_shader_parameter("top_color", Color(p.top))
	sky_material.set_shader_parameter("mid_color", Color(p.mid))
	sky_material.set_shader_parameter("horizon_color", Color(p.horizon))
	sky_material.set_shader_parameter("ground_color", Color(p.ground))
	sky_material.set_shader_parameter("sun_color", Color(p.sun))
	sky_material.set_shader_parameter("stars", float(p.get("stars", 0.0)))
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(p.ambient)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Doğrusal ton eşleme: boyadığımız canlı renkler griye kaçmadan ekrana gelir.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = float(p.get("exposure", 1.0))
	env.adjustment_enabled = true
	env.adjustment_saturation = float(p.get("saturation", 1.1))
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	if float(p.fog_density) > 0.0:
		env.fog_enabled = true
		env.fog_light_color = Color(p.fog)
		env.fog_density = float(p.fog_density)
		env.fog_sky_affect = 0.0
		env.fog_aerial_perspective = 0.35
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(p.sun)
	sun.light_energy = float(p.sun_energy)
	sun.rotation_degrees = p.sun_rot
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = float(p.get("shadow_distance", 40.0))
	root.add_child(sun)
	Quality.register(world, sun)
	return {"env": env, "sun": sun, "sky": sky_material}
