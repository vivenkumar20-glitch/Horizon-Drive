shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 meadow_color : source_color = vec4(0.663, 0.706, 0.576, 1.0);

void fragment() {
	vec2 meters = UV * 4.0;
	vec3 grass = texture(turf, UV).rgb;
	float edge = abs(meters.x) - 3.6;
	ALBEDO = grass * meadow_color.rgb;
	if (edge < 2.0) {
		vec3 stone = texture(aggregate, meters * 0.64).rgb;
		float grain = dot(stone, vec3(0.30, 0.59, 0.11));
		float side = sign(meters.x);
		float width = 1.05 + 0.24 * sin(meters.y * 0.29 + side) + 0.18 * sin(meters.y * 0.71 - side);
		float turf_cover = smoothstep(0.06, width, edge + (grass.g - 0.21) * 1.7);
		vec3 soil = (0.07 + grain * 0.72) * vec3(0.94, 0.88, 0.76);
		ALBEDO = mix(soil, ALBEDO, turf_cover);
	}
	ROUGHNESS = 1.0;
}
