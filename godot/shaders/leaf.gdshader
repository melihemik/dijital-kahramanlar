shader_type spatial;
render_mode diffuse_lambert_wrap, cull_back;
// Yapraklar ve otlar: köşe alfa kanalındaki ağırlıkla rüzgârda salınır.

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.06;
uniform float speed = 1.5;

vec3 to_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c; // Yedek (OpenGL) çizici dönüşümü kendisi yapar.
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}

void vertex() {
	float w = 1.0 - COLOR.a;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * speed + world.x * 0.55 + world.z * 0.45;
	vec3 push = vec3(sin(t) + 0.45 * sin(t * 2.3 + 1.0), 0.0, 0.6 * cos(t * 0.8 + world.x));
	vec3 local = (inverse(mat3(MODEL_MATRIX)) * push);
	VERTEX += local * strength * w;
}

void fragment() {
	vec3 base = to_linear(COLOR.rgb) * tint.rgb;
	ALBEDO = base;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	RIM = 0.30;
	RIM_TINT = 0.75;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Arkadan vuran ışık yedek çizicide ters işler; içten parlaklık elle verilir.
	EMISSION = base * 0.42;
#else
	BACKLIGHT = base * 0.35;
#endif
}
