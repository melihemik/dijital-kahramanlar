shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Kahramanların yüz ekranı: gözler ve ağız işaretli uzaklık fonksiyonlarıyla çizilir.
// Ruh halleri birbirine yumuşakça dönüşür.

uniform vec3 screen_color : source_color = vec3(0.06, 0.09, 0.22);
uniform vec3 glow_color : source_color = vec3(0.45, 0.95, 1.0);
uniform vec3 cheek_color : source_color = vec3(1.0, 0.45, 0.6);
uniform float energy = 1.9;
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform vec2 look = vec2(0.0);
uniform float happy : hint_range(0.0, 1.0) = 0.0;
uniform float sad : hint_range(0.0, 1.0) = 0.0;
uniform float wow : hint_range(0.0, 1.0) = 0.0;
uniform float dizzy : hint_range(0.0, 1.0) = 0.0;
uniform float smile : hint_range(-1.0, 1.0) = 0.6;
uniform float mouth_open : hint_range(0.0, 1.0) = 0.0;
// Yüzün en/boy oranı (dar ekranda yüz küçülür)
uniform vec2 frame = vec2(1.455, 1.0);
uniform float eye_round : hint_range(0.0, 1.0) = 0.0;

float sd_capsule_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sd_segment(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// Parabol biçimli çizgi (kısa doğru parçalarıyla): gülen göz ve ağız için.
float sd_curve(vec2 p, float half_w, float bend, float r) {
	float d = 10.0;
	vec2 previous = vec2(-half_w, 0.0);
	for (int i = 1; i <= 8; i++) {
		float x = -half_w + 2.0 * half_w * float(i) / 8.0;
		vec2 next = vec2(x, bend * (1.0 - (x * x) / (half_w * half_w)));
		d = min(d, sd_segment(p, previous, next, 0.0));
		previous = next;
	}
	return d - r;
}

float fill(float d, float soft) {
	return 1.0 - smoothstep(-soft, soft, d);
}

float eye(vec2 p, float side) {
	float open_y = mix(1.0, 0.07, blink);
	vec2 size = mix(vec2(0.082, 0.132), vec2(0.105, 0.112), eye_round);
	size *= 1.0 + 0.22 * wow;
	size.y = max(size.y * open_y, 0.018);
	float d = sd_capsule_box(p, size, min(size.x, size.y));
	// Üzgün: üst kapak dışa doğru iner.
	float lid = (p.y - size.y * 0.42) * 0.92 + (p.x * side) * 0.55;
	d = mix(d, max(d, lid), sad);
	float arc = sd_curve(p + vec2(0.0, 0.045), 0.092, 0.115, 0.030);
	d = mix(d, arc, happy);
	float cross_d = min(sd_segment(p, vec2(-0.075, -0.075), vec2(0.075, 0.075), 0.024), sd_segment(p, vec2(-0.075, 0.075), vec2(0.075, -0.075), 0.024));
	return mix(d, cross_d, dizzy);
}

void fragment() {
	vec2 p = (UV - 0.5) * frame;
	p.y = -p.y;
	float soft = max(fwidth(p.x) * 0.9, 0.0035);
	vec2 q = p - look * vec2(0.055, 0.045);
	float d = min(eye(q - vec2(-0.215, 0.075), -1.0), eye(q - vec2(0.215, 0.075), 1.0));
	float mouth = sd_curve(q - vec2(0.0, -0.205 + 0.03 * smile), 0.088, -0.062 * smile, 0.021);
	vec2 mo = q - vec2(0.0, -0.215);
	float open_shape = sd_capsule_box(mo, vec2(0.070 + 0.02 * mouth_open, 0.02 + 0.062 * mouth_open), 0.02 + 0.05 * mouth_open);
	open_shape = max(open_shape, mo.y - mix(0.0, 0.035, 1.0 - mouth_open) - 0.03 - 0.10 * wow);
	mouth = mix(mouth, open_shape, smoothstep(0.05, 0.4, mouth_open));
	d = min(d, mouth);
	float lit = fill(d, soft);
	// Gözün içinde küçük parlaklık.
	float shade = 0.86 + 0.20 * smoothstep(-0.12, 0.16, q.y);
	float halo = exp(-max(d, 0.0) * 13.0) * 0.20;
	float cheeks = max(fill(length((q - vec2(-0.37, -0.095)) * vec2(0.85, 1.25)) - 0.052, 0.022), fill(length((q - vec2(0.37, -0.095)) * vec2(0.85, 1.25)) - 0.052, 0.022));
	cheeks *= 0.55 + 0.35 * happy;
	float scan = 0.97 + 0.03 * sin(UV.y * 230.0);
	ALBEDO = screen_color;
	EMISSION = (glow_color * (lit * shade + halo) * scan + cheek_color * cheeks * (1.0 - lit) * 0.8) * energy;
	ROUGHNESS = 0.13;
	SPECULAR = 0.6;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.05;
}
