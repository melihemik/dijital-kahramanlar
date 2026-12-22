shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Kalkan balonu: kenarı parlak, içi saydam, üstünde kayan ışık.

uniform vec4 color : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float strength = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(f, 2.2);
	float sweep = smoothstep(0.86, 1.0, sin(local.y * 5.0 + local.x * 2.0 - TIME * 4.0));
	float shine = smoothstep(0.93, 0.97, dot(normalize(NORMAL), normalize(vec3(-0.45, 0.65, 0.6))));
	ALBEDO = color.rgb;
	ALPHA = clamp((0.10 + rim * 1.05 + sweep * 0.16 + shine * 0.6) * strength, 0.0, 1.0);
}
