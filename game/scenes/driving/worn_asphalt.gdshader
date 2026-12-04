shader_type spatial;

uniform sampler2D road_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	// The strip stores signed cross-road metres and station, both divided by four.
	vec2 metres = UV * 4.0;
	vec2 tiles = mat2(vec2(0.9659, 0.2588), vec2(-0.2588, 0.9659)) * (metres / 3.0);
	// A slowly wandering texture phase breaks up the most obvious repeating crack.
	tiles.x += 0.20 * sin(metres.y * 0.073) + 0.09 * sin(metres.y * 0.31);
	vec3 aggregate = texture(road_albedo, tiles).rgb;
	float shoulder = abs(metres.x);
	float track_in = 1.0 - smoothstep(0.08, 0.57, abs(shoulder - 0.93));
	float track_out = 1.0 - smoothstep(0.08, 0.61, abs(shoulder - 2.63));
	float variation = 0.78 + 0.22 * sin(metres.y * 0.15 + metres.x * 0.6);
	float wheel_wear = max(track_in, track_out) * variation * 0.105;
	float dust = smoothstep(2.96, 3.60, shoulder) * (0.68 + 0.32 * sin(metres.y * 0.35));
	ALBEDO = (aggregate * vec3(0.85, 0.85, 0.84) + vec3(0.023)) * (1.0 - wheel_wear);
	ALBEDO = mix(ALBEDO, vec3(0.33, 0.27, 0.21), dust * 0.25);
	ROUGHNESS = 0.98;
	SPECULAR = 0.25;
}
