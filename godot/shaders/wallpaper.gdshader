shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Çocuk odası duvarı: geniş çizgiler, serpilmiş yıldız ve noktalar, altta lambri.

uniform vec4 base : source_color = vec4(1.0, 0.86, 0.58, 1.0);
uniform vec4 stripe : source_color = vec4(1.0, 0.82, 0.50, 1.0);
uniform vec4 mark : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec4 panel : source_color = vec4(1.0, 0.96, 0.89, 1.0);
uniform vec4 groove : source_color = vec4(0.93, 0.80, 0.66, 1.0);
uniform float dado = 2.4;
uniform float stripe_width = 1.3;

varying vec3 world;

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float k = TAU / 5.0;
	a = mod(a + k * 0.5, k) - k * 0.5;
	vec2 q = length(p) * vec2(cos(a), abs(sin(a)));
	q -= vec2(r, 0.0);
	vec2 edge = normalize(vec2(-r * 0.62, r * 0.36));
	return dot(q, vec2(edge.y, -edge.x) * -1.0);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xy;
	float s = fract(p.x / (stripe_width * 2.0));
	float w = fwidth(p.x) / (stripe_width * 2.0);
	float on = smoothstep(0.5 - w, 0.5 + w, s) * (1.0 - smoothstep(1.0 - w, 1.0, s));
	vec3 c = mix(base.rgb, stripe.rgb, on);
	float column = floor(p.x / stripe_width);
	vec2 g = vec2(fract(p.x / stripe_width) - 0.5, fract((p.y + mod(column, 2.0) * stripe_width * 0.5) / stripe_width) - 0.5) * stripe_width;
	float blur = fwidth(p.y) * 1.2;
	float star_shape = star(g, 0.17);
	float dot_shape = length(g) - 0.075;
	float shape = mod(column, 2.0) < 0.5 ? star_shape : dot_shape;
	c = mix(c, mark.rgb, 1.0 - smoothstep(-blur, blur, shape));
	if (p.y < dado) {
		vec2 cell = vec2(fract(p.x / 1.5) - 0.5, 0.0) * 1.5;
		cell.y = p.y - dado * 0.54;
		vec2 box = abs(cell) - vec2(0.55, dado * 0.30);
		float d = max(box.x, box.y);
		float line = 1.0 - smoothstep(0.018, 0.018 + blur * 1.5, abs(d));
		c = mix(panel.rgb, groove.rgb, line);
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
