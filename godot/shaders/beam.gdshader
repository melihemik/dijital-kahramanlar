shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sahne ışığının havada görünen konisi (UV.y: 0 lambada, 1 yerde).

uniform vec4 color : source_color = vec4(1.0, 0.92, 0.7, 1.0);
uniform float strength = 0.22;

void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float soft = smoothstep(0.0, 0.75, rim);
	float along = (1.0 - UV.y) * (1.0 - UV.y);
	ALBEDO = color.rgb;
	ALPHA = clamp(soft * along * strength, 0.0, 1.0);
}
