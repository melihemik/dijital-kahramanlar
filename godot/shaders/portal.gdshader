shader_type spatial;
// Tünel geçidi: yukarı akan çizgili, kenarlara doğru sönen camgöbeği enerji perdesi.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float strength = 0.9;

void fragment() {
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float fade = UV.y;
	float stripes = 0.55 + 0.45 * sin(UV.y * 30.0 + TIME * 6.0);
	ALBEDO = color.rgb * edge * fade * stripes * strength;
}
