class_name Look
## Sahne ışığı: gökyüzü, güneş, ortam ve renk ayarı hazır takımları.

const PRESETS := {
	"day": {
		"top": "#2f86f2", "mid": "#69bdff", "horizon": "#c8ecff", "ground": "#8fd0f5", "sun": "#fff0c9",
		"sun_rot": Vector3(-48, -36, 0), "sun_energy": 1.04, "ambient": 0.6, "sky_mix": 0.5, "fill": "#fff5e8", "fog": "#cfeeff", "haze": 0.4,
	},
	"garden": {
		"top": "#2f8cf4", "mid": "#6cc3ff", "horizon": "#c9efff", "ground": "#a9e08a", "sun": "#fff0c0",
		"sun_rot": Vector3(-56, -30, 0), "sun_energy": 1.15, "ambient": 0.72, "sky_mix": 0.4, "fill": "#fff5e6", "fog": "#cdf3e4", "haze": 0.3,
	},
	"sea": {
		"top": "#1f7fe8", "mid": "#55b9fb", "horizon": "#c9f3ff", "ground": "#6fd4ea", "sun": "#fff3cf",
		"sun_rot": Vector3(-46, 38, 0), "sun_energy": 1.1, "ambient": 0.68, "sky_mix": 0.45, "fill": "#fff6ea", "fog": "#cdf4ff", "haze": 0.4,
	},
	"sunset": {
		"top": "#4a3fb0", "mid": "#c76ad0", "horizon": "#ffd3a0", "ground": "#f7a98c", "sun": "#ffd9a0",
		"sun_rot": Vector3(-34, -42, 0), "sun_energy": 1.05, "ambient": 0.68, "sky_mix": 0.45, "fill": "#ffe6d8", "fog": "#ffc9b0", "haze": 0.4,
	},
	"city": {
		"top": "#3a2f94", "mid": "#7d5fd8", "horizon": "#ffc0dd", "ground": "#8f79d8", "sun": "#ffe6c9",
		"sun_rot": Vector3(-58, -34, 0), "sun_energy": 1.05, "ambient": 0.72, "sky_mix": 0.4, "fill": "#f6ecff", "fog": "#c9b2f5", "haze": 0.4,
	},
	"stage": {
		"top": "#1c1147", "mid": "#3b1f78", "horizon": "#7a3aa8", "ground": "#2a1558", "sun": "#ffeccd",
		"sun_rot": Vector3(-52, -22, 0), "sun_energy": 0.95, "ambient": 0.72, "sky_mix": 0.3, "fill": "#f2e4ff", "fog": "#56308f", "haze": 0.0,
	},
	"room": {
		"top": "#ffd9a8", "mid": "#ffe7c4", "horizon": "#fff3de", "ground": "#e8c199", "sun": "#fff0d2",
		"sun_rot": Vector3(-58, -40, 0), "sun_energy": 1.05, "ambient": 0.72, "sky_mix": 0.3, "fill": "#fff3e2", "fog": "#ffeed6", "haze": 0.0,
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
	# Gök durağandır: ışıma haritası kare kare değil, bir kez hesaplanır.
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Dolgu ışığı: yalnız gökten gelirse yatay yüzeyler maviye, sıcak renkler griye çalar.
	env.ambient_light_color = Color(p.fill)
	env.ambient_light_energy = float(p.ambient)
	env.ambient_light_sky_contribution = float(p.sky_mix)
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
	if float(p.haze) > 0.0:
		# Yalnızca uzaktakiler havaya karışır; oyun alanı pırıl pırıl kalır.
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = Color(p.fog)
		env.fog_density = float(p.haze)
		env.fog_depth_begin = float(p.get("haze_from", 20.0))
		env.fog_depth_end = float(p.get("haze_to", 90.0))
		env.fog_depth_curve = 0.8
		env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(p.sun)
	sun.light_energy = float(p.sun_energy)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Yedek (OpenGL) çizici yumuşak güneş ışığını yaklaşık üç kat parlak hesaplar.
		sun.light_energy *= 0.28
		env.ambient_light_energy *= 0.82
	sun.rotation_degrees = p.sun_rot
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.05
	# Tek bölüm: kameranın hemen önü her sahnede boş olduğundan ikinci bölüm haritanın yarısını boşa harcar,
	# gölge kenarları da tarak gibi dişli çıkardı.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = float(p.get("shadow_distance", 40.0))
	root.add_child(sun)
	Quality.register(world, sun)
	return {"env": env, "sun": sun, "sky": sky_material}
