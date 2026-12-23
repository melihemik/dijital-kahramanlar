shader_type spatial;
render_mode unshaded;
// Dev bilgisayar ekranı: gökyüzü, süzülen bulutlar, tepeler ve altta uygulama rafı.
// alarm yükselince ekran kırmızı uyarı ışığına döner (dev reklam sahnesi).

uniform vec2 size = vec2(14.0, 7.6);
uniform vec4 sky_top : source_color = vec4(0.16, 0.42, 0.95, 1.0);
uniform vec4 sky_low : source_color = vec4(0.62, 0.90, 1.0, 1.0);
uniform vec4 hill_a : source_color = vec4(0.30, 0.78, 0.52, 1.0);
uniform vec4 hill_b : source_color = vec4(0.45, 0.88, 0.50, 1.0);
uniform float alarm : hint_range(0.0, 1.0) = 0.0;

float cloud(vec2 p, vec2 at, float r) {
	vec2 q = p - at;
	float d = length(q) - r;
	d = min(d, length(q - vec2(r * 1.05, -r * 0.25)) - r * 0.72);
	d = min(d, length(q + vec2(r * 1.05, r * 0.25)) - r * 0.68);
	d = max(d, -(q.y + r * 0.42));
	return d;
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * size;
	float px = fwidth(p.y) * 1.2;
	float up = UV.y;
	vec3 c = mix(sky_top.rgb, sky_low.rgb, smoothstep(0.0, 0.78, up));
	// Güneş
	float sun = length(p - vec2(size.x * 0.33, size.y * 0.26));
	c = mix(c, vec3(1.0, 0.95, 0.62), 0.35 * exp(-sun * 0.9));
	c = mix(c, vec3(1.0, 0.90, 0.42), 1.0 - smoothstep(0.62 - px, 0.62 + px, sun));
	// Bulutlar
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float x = mod(f * 4.7 + TIME * (0.16 + 0.05 * f) + size.x * 0.5 + 1.6, size.x + 3.2) - size.x * 0.5 - 1.6;
		float d = cloud(p, vec2(x, size.y * (0.10 + 0.085 * f)), 0.42 + 0.10 * mod(f * 1.7, 2.0));
		c = mix(c, vec3(1.0), (1.0 - smoothstep(-px, px, d)) * 0.92);
	}
	// Tepeler
	float back = -size.y * 0.17 + 0.55 * sin(p.x * 0.52 + 0.6) + 0.18 * sin(p.x * 1.3);
	c = mix(c, hill_a.rgb, 1.0 - smoothstep(-px, px, p.y - back));
	float front = -size.y * 0.30 + 0.42 * sin(p.x * 0.40 - 1.5) + 0.12 * sin(p.x * 1.1 + 2.0);
	c = mix(c, hill_b.rgb, 1.0 - smoothstep(-px, px, p.y - front));
	// Uyarı ışığı
	float pulse = 0.55 + 0.45 * sin(TIME * 7.0);
	vec3 red = mix(vec3(0.42, 0.03, 0.16), vec3(0.95, 0.16, 0.24), pulse * (0.5 + 0.5 * sin(atan(p.y, p.x) * 12.0 + TIME * 2.0)));
	c = mix(c, red, alarm);
	// Köşe karartması: ekran bombeli görünsün.
	vec2 e = abs(UV - 0.5) * 2.0;
	c *= 1.0 - 0.16 * smoothstep(0.75, 1.15, length(e * e));
	ALBEDO = c;
}
