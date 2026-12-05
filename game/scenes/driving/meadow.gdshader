shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Trilinear sampling bounds field cost; road and gravel stay anisotropic.
uniform sampler2D turf_art : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_art_turf = false;
uniform bool root_beds = false;
uniform vec2 first_root;
uniform vec2 second_root;
// Out of range when only the earlier beds are enabled.
uniform vec2 late_root = vec2(1024.0, 22.0);
uniform bool field_layout = false;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow_color : source_color = vec4(0.65, 0.75, 0.55, 1.0);

uniform float turf_repeat_ratio = 1.0;
uniform float turf_green_center = 0.21;

uniform vec3 dry_field = vec3(1.02, 0.96, 0.85);
uniform vec3 green_field = vec3(0.91, 1.07, 0.93);

uniform bool weathered_edge = false;
varying float verge_drift;
varying vec3 field_color;

vec3 blend_field(vec2 meters) {
	float edge = abs(meters.x) - 3.6;
	float field_patch = 0.5 + 0.5 * sin(meters.x * 0.058 + sin(meters.y * 0.083) * 1.8) * sin(meters.y * 0.031 + meters.x * 0.023);
	vec3 tint = mix(dry_field, green_field, field_patch);
	float bank = meters.x * 0.65;
	float patch = 0.54 + 0.27 * sin(meters.y * 0.17 + sin(bank) * 1.25)
		+ 0.19 * cos(bank * 0.89 - meters.y * 0.11);
	vec3 bank_tint = mix(vec3(0.85, 0.92, 0.79), vec3(1.14, 1.04, 0.91), smoothstep(0.21, 0.84, patch));
	return tint * mix(bank_tint, vec3(1.0), smoothstep(14.0, 38.0, edge));
}

void vertex() {
	// Each bank follows its own long shoulder sweeps between the 2 m mesh stations.
	float station_m = UV.y * 4.0;
	float bank_side = sign(UV.x);
	verge_drift = 0.37 * sin(station_m * 0.089 + bank_side * 1.9)
		+ 0.15 * sin(station_m * 0.233 - bank_side);
	field_color = vec3(1.0);
	if (field_layout) {
		vec2 meters = UV * 4.0;
		float station = meters.y;
		float slice_weight = smoothstep(12.0, 30.0, station) * (1.0 - smoothstep(249.0, 273.0, station));
		float bough = meters.x + 2.4 * sin(station * 0.040);
		float pasture = smoothstep(11.0, 16.0, bough) * (1.0 - smoothstep(58.0, 70.0, bough));
		pasture *= smoothstep(49.0, 74.0, station) * (1.0 - smoothstep(187.0, 222.0, station));
		float hedgebank = smoothstep(12.0, 18.0, -bough) * (1.0 - smoothstep(39.0, 57.0, -bough));
		field_color = blend_field(meters) * mix(vec3(1.0), vec3(1.22, 1.11, 0.76), pasture * slice_weight) *
			mix(vec3(1.0), vec3(0.78, 0.86, 0.77), hedgebank * slice_weight);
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
	// Keep the authentic v28 shader path for the fixed reference capture.
	vec3 tint = field_layout ? field_color : blend_field(meters);
	ALBEDO = grass * meadow_color.rgb * tint;
	if (edge < (weathered_edge ? 2.85 : 2.45)) {
		vec3 stone = texture(aggregate, meters * 1.24).rgb;
		float grain = dot(stone, vec3(0.30, 0.59, 0.11));
		float side = sign(meters.x);
		float width = 1.32 + 0.15 * sin(meters.y * 0.29 + side) + 0.11 * sin(meters.y * 0.71 - side);
		float turf_cover = smoothstep(width - 0.20, width + 0.18, edge + (grass.g - turf_green_center) * 1.15);
		float dust = 0.88 + 0.12 * sin(meters.y * 0.43 + side * 1.4);
		vec3 soil = (0.044 + grain * 0.54) * vec3(1.02, 0.79, 0.58) * dust;
		if (weathered_edge) {
			float transition = edge - width - verge_drift;
			transition += clamp((grass.g - turf_green_center) * 1.7 - (grain - 0.25) * 0.65, -0.28, 0.28);
			turf_cover = smoothstep(-0.38, 0.45, transition);
			// Dry grass and loose grit share a narrow fringe at the meadow edge.
			ALBEDO *= mix(vec3(1.12, 0.95, 0.76), vec3(1.0), turf_cover);
		}
		ALBEDO = mix(soil, ALBEDO, turf_cover);
	}
	if (root_beds) {
		vec2 station_offset = meters.yx;
		bool first = station_offset.x < (first_root.x + second_root.x) * 0.5;
		bool late = station_offset.x > (second_root.x + late_root.x) * 0.5;
		vec2 local = station_offset - (late ? late_root : (first ? first_root : second_root));
		if (abs(local.x) < (late ? 5.6 : 4.5) && abs(local.y) < (late ? 3.8 : 4.0)) {
			local.x *= first ? 1.0 : -1.0;
			// A downslope tongue of litter beside a smaller sheltered pocket.
			// The existing turf supplies the grain and breaks up the margin.
			float margin;
			if (late) {
				// Ground beside the trunk stays open on the road-facing side.
				// Off-centre contours blend an exposed belt into the uphill tufts.
				float skew = local.y + local.x * 0.26 + 0.55;
				float slope = length(vec2((local.x + 0.32) / 4.1, skew / 2.32));
				float upper = length((local - vec2(1.8, 0.38)) / vec2(2.8, 1.42));
				margin = min(slope, upper) + (grass.g - turf_green_center) * 1.35;
			} else {
				float tongue = length(vec2((local.x + 0.38 * local.y) / 3.15, (local.y + 0.65) / 2.35));
				float pocket = length((local - vec2(1.5, 0.6)) / vec2(1.45, 1.5));
				margin = min(tongue, pocket) + (grass.g - turf_green_center) * 1.2;
			}
			float exposed = 1.0 - smoothstep(0.47, 1.07, margin);
			vec3 litter = vec3(0.12, 0.075, 0.041) * (0.55 + 1.2 * grass.g);
			if (late) {
				// A shaded contact core, surrounded by warmer soil, not a solid disk.
				float core = 1.0 - smoothstep(0.28, 1.64, length(local));
				litter = mix(vec3(0.185, 0.119, 0.070), vec3(0.070, 0.049, 0.032), core)
					* (0.49 + 1.52 * grass.g);
			}
			ALBEDO = mix(ALBEDO, litter, exposed * (late ? 0.92 : 0.86));
		}
	}
	ROUGHNESS = 1.0;
}
