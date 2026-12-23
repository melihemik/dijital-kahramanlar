// Disko topunun aynaları. Yön küresi kare kare bölünür: satırlar enlem, sütunlar boylam boyunca dizilir.

float mirror_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

// id: karenin satırı ve sütunu, at: kare içindeki yer (-1..1), middle: karenin baktığı yön, reach: karenin yarı boyu (açı)
void mirror_tile(vec3 way, float rows, out vec2 id, out vec2 at, out vec3 middle, out vec2 reach) {
	float up = asin(clamp(way.y, -1.0, 1.0)) / PI + 0.5;
	float row = clamp(floor(up * rows), 0.0, rows - 1.0);
	float height = ((row + 0.5) / rows - 0.5) * PI;
	float count = max(4.0, floor(2.0 * rows * cos(height)));
	float around = atan(way.z, way.x) / TAU + 0.5;
	float column = clamp(floor(around * count), 0.0, count - 1.0);
	float angle = ((column + 0.5) / count - 0.5) * TAU;
	id = vec2(row, column);
	at = vec2(around * count - column, up * rows - row) * 2.0 - 1.0;
	middle = vec3(cos(height) * cos(angle), sin(height), cos(height) * sin(angle));
	reach = vec2(PI / count * cos(height), PI * 0.5 / rows);
}

// Aynalardan yere ve duvara vuran, topla birlikte gezen ışık benekleri
vec3 mirror_specks(vec3 from_ball, float spin) {
	vec3 d = normalize(from_ball);
	float c = cos(spin);
	float s = sin(spin);
	vec2 id;
	vec2 at;
	vec3 middle;
	vec2 reach;
	mirror_tile(vec3(d.x * c - d.z * s, d.y, d.x * s + d.z * c), 13.0, id, at, middle, reach);
	vec2 off = vec2(mirror_hash(id + 3.0), mirror_hash(id + 9.0)) * 0.7 - 0.35;
	float far = length((at - off) * reach) / reach.y;
	float dot_shape = 1.0 - smoothstep(0.24, 0.40, far);
	float hue = mirror_hash(id + 21.0);
	vec3 paint = mix(vec3(1.0), 0.5 + 0.5 * cos(TAU * (hue + vec3(0.0, 0.33, 0.67))), 0.45);
	return paint * dot_shape * step(0.42, mirror_hash(id));
}
