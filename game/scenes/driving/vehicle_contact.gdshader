shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 edge = abs(UV * 2.0 - 1.0);
	float footprint = (1.0 - smoothstep(0.46, 1.0, edge.x)) *
		(1.0 - smoothstep(0.59, 1.0, edge.y));
	ALBEDO = vec3(0.012, 0.017, 0.022);
	ALPHA = 0.28 * footprint * strength;
}
