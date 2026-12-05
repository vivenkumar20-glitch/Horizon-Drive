shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Trilinear sampling bounds field cost; road and gravel stay anisotropic.
uniform sampler2D turf_art : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_art_turf = false;
uniform bool field_layout = false;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow_color : source_color = vec4(0.65, 0.75, 0.55, 1.0);

uniform float turf_repeat_ratio = 1.0;
uniform float turf_green_center = 0.21;

uniform vec3 dry_field = vec3(1.02, 0.96, 0.85);
uniform vec3 green_field = vec3(0.91, 1.07, 0.93);

varying vec2 field_weights;

void vertex() {
	field_weights = vec2(0.0);
	if (field_layout) {
		vec2 meters = UV * 4.0;
		float station = meters.y;
		float slice_weight = smoothstep(12.0, 30.0, station) * (1.0 - smoothstep(249.0, 273.0, station));
		float bough = meters.x + 2.4 * sin(station * 0.040);
		float pasture = smoothstep(11.0, 16.0, bough) * (1.0 - smoothstep(58.0, 70.0, bough));
		pasture *= smoothstep(49.0, 74.0, station) * (1.0 - smoothstep(187.0, 222.0, station));
		float hedgebank = smoothstep(12.0, 18.0, -bough) * (1.0 - smoothstep(39.0, 57.0, -bough));
		field_weights = vec2(pasture, hedgebank) * slice_weight;
	}
}

void fragment() {
	vec2 meters = UV * 4.0;
	vec3 grass;
	if (use_art_turf) {
		grass = texture(turf_art, UV * turf_repeat_ratio).rgb;
	} else {
		grass = texture(turf, UV).rgb;
	}
	float edge = abs(meters.x) - 3.6;
	// Broad, low-contrast patches break up the repeating turf without new texture reads.
	float field_patch = 0.5 + 0.5 * sin(meters.x * 0.058 + sin(meters.y * 0.083) * 1.8) * sin(meters.y * 0.031 + meters.x * 0.023);
	vec3 field_tint = mix(dry_field, green_field, field_patch);
	// Compute low-frequency field masks on strip vertices. Interpolation
	// preserves broad boundaries without shading each ground pixel twice.
	field_tint *= mix(vec3(1.0), vec3(1.22, 1.11, 0.76), field_weights.x);
	field_tint *= mix(vec3(1.0), vec3(0.78, 0.86, 0.77), field_weights.y);
	// Irregular shorter grass and dry ground transition into the taller model patches.
	float bank = meters.x * 0.65;
	float patch = 0.54 + 0.27 * sin(meters.y * 0.17 + sin(bank) * 1.25)
		+ 0.19 * cos(bank * 0.89 - meters.y * 0.11);
	vec3 bank_tint = mix(vec3(0.85, 0.92, 0.79), vec3(1.14, 1.04, 0.91), smoothstep(0.21, 0.84, patch));
	ALBEDO = grass * meadow_color.rgb * field_tint * mix(bank_tint, vec3(1.0), smoothstep(14.0, 38.0, edge));
	if (edge < 2.45) {
		vec3 stone = texture(aggregate, meters * 1.24).rgb;
		float grain = dot(stone, vec3(0.30, 0.59, 0.11));
		float side = sign(meters.x);
		float width = 1.32 + 0.15 * sin(meters.y * 0.29 + side) + 0.11 * sin(meters.y * 0.71 - side);
		float turf_cover = smoothstep(width - 0.20, width + 0.18, edge + (grass.g - turf_green_center) * 1.15);
		float dust = 0.88 + 0.12 * sin(meters.y * 0.43 + side * 1.4);
		vec3 soil = (0.044 + grain * 0.54) * vec3(1.02, 0.79, 0.58) * dust;
		ALBEDO = mix(soil, ALBEDO, turf_cover);
	}
	ROUGHNESS = 1.0;
}
