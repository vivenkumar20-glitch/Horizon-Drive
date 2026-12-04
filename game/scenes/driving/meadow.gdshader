shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow_color : source_color = vec4(0.65, 0.75, 0.55, 1.0);

uniform float field_contrast : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 meters = UV * 4.0;
	vec3 grass = texture(turf, UV).rgb;
	float edge = abs(meters.x) - 3.6;
	// Broad, low-contrast patches break up the repeating turf without new texture reads.
	float field_patch = 0.5 + 0.5 * sin(meters.x * 0.058 + sin(meters.y * 0.083) * 1.8) * sin(meters.y * 0.031 + meters.x * 0.023);
	vec3 field_tint = mix(vec3(1.02, 0.96, 0.85), vec3(0.91, 1.07, 0.93), field_patch);
	// Irregular shorter grass and dry ground transition into the taller model patches.
	float bank = meters.x * 0.65;
	float patch = 0.54 + 0.27 * sin(meters.y * 0.17 + sin(bank) * 1.25)
		+ 0.19 * cos(bank * 0.89 - meters.y * 0.11);
	vec3 bank_tint = mix(vec3(0.85, 0.92, 0.79), vec3(1.14, 1.04, 0.91), smoothstep(0.21, 0.84, patch));
	vec3 patchwork = mix(vec3(1.24, 1.10, 0.83), vec3(0.78, 1.02, 0.81), smoothstep(0.38, 0.62, field_patch));
	field_tint *= mix(vec3(1.0), patchwork, field_contrast * smoothstep(4.0, 12.0, edge));
	ALBEDO = grass * meadow_color.rgb * field_tint * mix(bank_tint, vec3(1.0), smoothstep(14.0, 38.0, edge));
	if (edge < 2.45) {
		vec3 stone = texture(aggregate, meters * 1.24).rgb;
		float grain = dot(stone, vec3(0.30, 0.59, 0.11));
		float side = sign(meters.x);
		float width = 1.32 + 0.15 * sin(meters.y * 0.29 + side) + 0.11 * sin(meters.y * 0.71 - side);
		float turf_cover = smoothstep(width - 0.20, width + 0.18, edge + (grass.g - 0.21) * 1.15);
		float dust = 0.88 + 0.12 * sin(meters.y * 0.43 + side * 1.4);
		vec3 soil = (0.044 + grain * 0.54) * vec3(1.02, 0.79, 0.58) * dust;
		ALBEDO = mix(soil, ALBEDO, turf_cover);
	}
	ROUGHNESS = 1.0;
}
