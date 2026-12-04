shader_type spatial;
uniform bool braking = false;
varying float lens_height;

void vertex() {
	lens_height = VERTEX.y;
}

void fragment() {
	float ribbon = smoothstep(0.727, 0.735, lens_height) * (1.0 - smoothstep(0.758, 0.768, lens_height));
	ALBEDO = mix(vec3(0.18, 0.012, 0.021), vec3(0.52, 0.023, 0.033), ribbon);
	ROUGHNESS = 0.23;
	SPECULAR = 0.55;
	EMISSION = braking ? vec3(1.0, 0.09, 0.034) * (0.38 + ribbon * 0.92) : vec3(0.0);
}
