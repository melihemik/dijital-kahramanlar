shader_type spatial;
// Veri noktası (web: 6px #facc15 kare, #eab308 parıltı): dönen, hafifçe süzülen parlak küp.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.980, 0.800, 0.082, 1.0);
uniform vec4 glow : source_color = vec4(0.918, 0.702, 0.031, 1.0);
uniform float energy = 1.4;

void vertex() {
	vec3 wp = NODE_POSITION_WORLD;
	float phase = wp.x * 1.7 + wp.z * 2.3;
	float a = TIME * 1.6 + phase;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	VERTEX.y += sin(TIME * 3.0 + phase) * 0.025;
}

void fragment() {
	ALBEDO = color.rgb;
	EMISSION = glow.rgb * energy;
	ROUGHNESS = 0.3;
}
