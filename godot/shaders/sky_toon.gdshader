shader_type sky;
// Yumuşak renk geçişli çizgi film göğü.

uniform vec3 top_color : source_color = vec3(0.16, 0.48, 0.95);
uniform vec3 mid_color : source_color = vec3(0.40, 0.75, 1.0);
uniform vec3 horizon_color : source_color = vec3(0.85, 0.95, 1.0);
uniform vec3 ground_color : source_color = vec3(0.60, 0.85, 0.98);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.78);
uniform float sun_size = 0.035;
uniform float sun_glow = 0.5;
uniform float stars = 0.0;
uniform float energy = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(horizon_color, mid_color, smoothstep(0.0, 0.26, h));
	c = mix(c, top_color, smoothstep(0.16, 0.85, h));
	c = mix(c, ground_color, smoothstep(0.0, -0.22, h));
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		float ang = acos(clamp(s, -1.0, 1.0));
		c += sun_color * sun_glow * (pow(s, 6.0) * 0.22 + pow(s, 48.0) * 0.45);
		if (!AT_CUBEMAP_PASS) {
			c = mix(c, sun_color * 1.6, 1.0 - smoothstep(sun_size, sun_size * 1.35, ang));
		}
	}
	if (stars > 0.0 && h > -0.1) {
		vec2 grid = vec2(atan(d.x, d.z) * 24.0, h * 40.0);
		vec2 cell = floor(grid);
		float r = hash(cell);
		vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5;
		float dist = length(fract(grid) - 0.5 - off * 0.6);
		float tw = 0.6 + 0.4 * sin(TIME * (1.0 + r * 2.0) + r * 40.0);
		c += vec3(1.0, 0.96, 0.85) * stars * step(0.80, r) * tw * (1.0 - smoothstep(0.02, 0.09, dist)) * smoothstep(-0.05, 0.25, h);
	}
	COLOR = c * energy;
}
