shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
// Gezegenin çevresindeki hava: kenarda parlak, dışa doğru sönen halka.

uniform vec3 tint : source_color = vec3(0.75, 0.93, 1.0);
// Gezegen yarıçapının dörtgenin yarı kenarına oranı
uniform float rim = 0.70;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float away = clamp((r - rim) / (1.0 - rim), 0.0, 1.0);
	ALBEDO = mix(tint, vec3(1.0), 0.35 * (1.0 - away));
	ALPHA = pow(1.0 - away, 2.4) * 0.75 * step(0.0, 1.0 - r);
}
