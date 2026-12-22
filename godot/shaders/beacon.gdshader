shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Yerdeki bir hedefi uzaktan gösteren ışık sütunu: altta parlak, yukarı doğru söner, içinde halkalar yükselir.

uniform vec4 color : source_color = vec4(0.24, 0.94, 0.68, 1.0);
uniform float strength = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	float body = pow(1.0 - up, 1.3);
	float ring = smoothstep(0.72, 1.0, sin((up * 3.0 - TIME * 0.9) * TAU));
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(color.rgb, vec3(1.0), 0.35 * ring);
	ALPHA = clamp(body * (0.20 + 0.42 * rim + 0.34 * ring) * strength, 0.0, 1.0);
}
