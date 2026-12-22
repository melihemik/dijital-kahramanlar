shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Tünel ağzındaki dönen ışık girdabı.

uniform vec4 color_a : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform vec4 color_b : source_color = vec4(0.50, 0.35, 1.0, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float swirl = sin(a * 3.0 + d * 9.0 - TIME * 5.0) * 0.5 + 0.5;
	vec3 c = mix(color_b.rgb, color_a.rgb, smoothstep(0.35, 0.65, swirl));
	c = mix(vec3(1.0), c, smoothstep(0.0, 0.45, d));
	ALBEDO = c;
	ALPHA = (1.0 - smoothstep(0.86, 1.0, d)) * 0.92;
}
