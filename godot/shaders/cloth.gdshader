shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Pelerin ve bayraklar: köşe alfa kanalındaki ağırlıkla dalgalanır.

uniform vec4 tint : source_color = vec4(1.0);
uniform float wave = 0.05;
uniform float speed = 5.0;
uniform float frequency = 7.0;
uniform vec3 axis = vec3(0.0, 0.0, 1.0);
uniform vec3 lift = vec3(0.0);

vec3 to_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c; // Yedek (OpenGL) çizici dönüşümü kendisi yapar.
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}

void vertex() {
	float w = 1.0 - COLOR.a;
	float phase = TIME * speed + dot(VERTEX, vec3(0.9, 1.0, 0.7)) * frequency;
	VERTEX += axis * sin(phase) * wave * w;
	VERTEX += axis.zxy * cos(phase * 0.7) * wave * 0.35 * w;
	VERTEX += lift * w * w;
}

void fragment() {
	vec3 base = to_linear(COLOR.rgb) * tint.rgb;
	ALBEDO = base;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	RIM = 0.35;
	RIM_TINT = 0.7;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Arkadan vuran ışık yedek çizicide ters işler; içten parlaklık elle verilir.
	EMISSION = base * 0.40;
#else
	BACKLIGHT = base * 0.25;
#endif
}
