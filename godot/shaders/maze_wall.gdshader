shader_type spatial;
// Virüs Avı labirent duvarı (web: .pacman-cell.wall): koyu lacivert blok, 2px #2563eb neon kenar
// ve içe doğru #1d4ed8 parıltı. Kenar mesafesi yerel konumdan hesaplanır (MultiMesh ile uyumlu).
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 half_size = vec3(0.49, 0.25, 0.49);
uniform vec4 fill_color : source_color = vec4(0.067, 0.118, 0.220, 1.0);
uniform vec4 side_color : source_color = vec4(0.035, 0.063, 0.137, 1.0);
uniform vec4 edge_color : source_color = vec4(0.145, 0.388, 0.922, 1.0);
uniform vec4 glow_color : source_color = vec4(0.114, 0.306, 0.847, 1.0);
uniform vec4 alt_edge_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float edge_width = 0.05;
uniform float edge_energy = 2.6;
uniform float alt_mix = 0.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 d = half_size - abs(local_pos);
	float lo = min(d.x, min(d.y, d.z));
	float hi = max(d.x, max(d.y, d.z));
	float mid = d.x + d.y + d.z - lo - hi;
	float aa = max(fwidth(mid), 0.002);
	float line = 1.0 - smoothstep(edge_width - aa, edge_width + aa, mid);
	float is_top = step(d.y, 0.002) * step(0.0, local_pos.y);
	float height01 = clamp((local_pos.y + half_size.y) / (2.0 * half_size.y), 0.0, 1.0);
	line *= mix(smoothstep(0.0, 0.55, height01), 1.0, is_top);
	float inner = exp(-mid / 0.07) * is_top;
	vec3 edge = mix(edge_color.rgb, alt_edge_color.rgb, alt_mix);
	vec3 base = mix(side_color.rgb * (0.65 + 0.35 * height01), fill_color.rgb, is_top);
	base = mix(base, glow_color.rgb, inner * 0.45);
	ALBEDO = mix(base, edge, line);
	EMISSION = edge * line * edge_energy + glow_color.rgb * inner * 0.55;
	ROUGHNESS = mix(0.55, 0.3, is_top);
	SPECULAR = 0.35;
}
