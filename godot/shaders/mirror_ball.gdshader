shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Disko topu: küçük düz aynalardan örülüdür. Her ayna odanın tek bir yönünü yansıtır, top döndükçe göz kırpar.

#include "mirror.gdshaderinc"

uniform vec4 lamps[4] : source_color;
uniform vec4 floor_color : source_color = vec4(0.95, 0.52, 0.93, 1.0);
uniform vec4 wall_color : source_color = vec4(0.58, 0.44, 0.96, 1.0);
uniform vec4 roof_color : source_color = vec4(0.27, 0.16, 0.60, 1.0);
uniform vec4 seam_color : source_color = vec4(0.17, 0.09, 0.42, 1.0);
uniform float rows = 13.0;

varying vec3 local;
varying vec3 world;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(local);
	vec2 id;
	vec2 at;
	vec3 middle;
	vec2 reach;
	mirror_tile(way, rows, id, at, middle, reach);
	// Aynalar elle dizilmiş gibi azıcık eğridir.
	vec3 tilt = vec3(mirror_hash(id), mirror_hash(id + 17.0), mirror_hash(id + 31.0)) - 0.5;
	vec3 n = normalize((MODEL_MATRIX * vec4(middle + tilt * 0.18, 0.0)).xyz);
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 r = reflect(look, n);
	vec3 c = mix(floor_color.rgb, wall_color.rgb, smoothstep(-0.7, 0.0, r.y));
	c = mix(c, roof_color.rgb, smoothstep(0.1, 0.9, r.y));
	// Odanın çevresindeki renkli lambalar ve tepedeki beyaz ışık
	float around = (atan(r.x, r.z) / TAU + 0.5) * 8.0;
	float lamp = smoothstep(0.30, 0.90, cos((fract(around) - 0.5) * TAU)) * smoothstep(-0.7, -0.2, r.y) * (1.0 - smoothstep(0.45, 0.85, r.y));
	vec3 beam = lamps[int(mod(floor(around), 4.0))].rgb;
	c = mix(c, mix(beam, vec3(1.0), 0.25), lamp);
	c *= 0.80 + 0.40 * mirror_hash(id + 5.0);
	c = mix(c, vec3(1.0), smoothstep(0.80, 0.95, dot(r, normalize(vec3(-0.35, 0.62, 0.70)))));
	// Yuvarlaklık: kenara doğru koyulaşır.
	float front = clamp(-dot(normalize((MODEL_MATRIX * vec4(way, 0.0)).xyz), look), 0.0, 1.0);
	c *= mix(0.50, 1.0, smoothstep(0.0, 0.75, front));
	vec2 edge = (1.0 - abs(at)) * reach;
	float px = length(fwidth(way)) * 0.8;
	c = mix(seam_color.rgb, c, smoothstep(0.012, 0.012 + px, min(edge.x, edge.y)));
	ALBEDO = c;
}
