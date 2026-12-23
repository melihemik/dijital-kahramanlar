shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Konfeti: her kâğıt kendi ekseninde takla atarak uçar. INSTANCE_CUSTOM.x parçacığın o anki açısıdır.

void vertex() {
	float seed = float(INSTANCE_ID) + 1.0;
	vec3 axis = normalize(vec3(sin(seed * 12.99), 0.7 * sin(seed * 78.23), sin(seed * 37.72)) + vec3(0.01));
	float s = sin(INSTANCE_CUSTOM.x);
	float c = cos(INSTANCE_CUSTOM.x);
	VERTEX = VERTEX * c + cross(axis, VERTEX) * s + axis * dot(axis, VERTEX) * (1.0 - c);
	NORMAL = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	// Işığa sırtını dönen kâğıt da rengini korur.
	EMISSION = COLOR.rgb * 0.18;
}
