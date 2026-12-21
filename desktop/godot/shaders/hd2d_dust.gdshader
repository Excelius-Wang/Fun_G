shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

uniform vec4 puff_color : source_color = vec4(0.92, 0.72, 0.46, 0.76);
uniform float alpha_scale = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 q = (floor(UV * 12.0) + 0.5) / 12.0 * 2.0 - 1.0;
	float r = length(q);
	if (r > 0.92) {
		discard;
	}
	float hi = smoothstep(0.65, -0.45, q.y + q.x * 0.25);
	ALBEDO = mix(puff_color.rgb * 0.82, min(vec3(1.0), puff_color.rgb * 1.15), hi);
	ALPHA = (1.0 - smoothstep(0.58, 0.92, r)) * puff_color.a * alpha_scale;
}
