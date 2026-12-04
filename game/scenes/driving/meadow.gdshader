shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow_color : source_color = vec4(0.65, 0.75, 0.55, 1.0);

void fragment() {
	vec2 meters = UV * 4.0;
	vec3 grass = texture(turf, UV).rgb;
	float edge = abs(meters.x) - 3.6;
	// Broad, low-contrast patches break up the repeating turf without new texture reads.
	float field_patch = 0.5 + 0.5 * sin(meters.x * 0.058 + sin(meters.y * 0.083) * 1.8) * sin(meters.y * 0.031 + meters.x * 0.023);
	vec3 field_tint = mix(vec3(1.02, 0.96, 0.85), vec3(0.91, 1.07, 0.93), field_patch);
	ALBEDO = grass * meadow_color.rgb * field_tint;
	if (edge < 2.0) {
		vec3 stone = texture(aggregate, meters * 1.24).rgb;
		float grain = dot(stone, vec3(0.30, 0.59, 0.11));
		float side = sign(meters.x);
		float width = 0.78 + 0.16 * sin(meters.y * 0.29 + side) + 0.12 * sin(meters.y * 0.71 - side);
		float turf_cover = smoothstep(width - 0.20, width + 0.18, edge + (grass.g - 0.21) * 1.15);
		vec3 soil = (0.030 + grain * 0.51) * vec3(0.94, 0.90, 0.80);
		ALBEDO = mix(soil, ALBEDO, turf_cover);
	}
	ROUGHNESS = 1.0;
}
