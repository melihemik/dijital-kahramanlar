shader_type spatial;
// Antivirüs kalkanı: kenarlarda parlayan (fresnel), taranan çizgili saydam baloncuk.
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float strength = 1.0;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float bands = 0.5 + 0.5 * sin(UV.y * 48.0 - TIME * 5.0);
	ALBEDO = color.rgb * (fres * 1.5 + 0.05 + bands * fres * 0.5) * strength;
}
