shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

// What a person standing here keeps the light off: a tight dark core under the soles, a softer ring round it.

uniform float opacity = 1.0;
uniform float lift = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 core_p = (p - vec2(0.0, 0.06)) * vec2(1.42, 2.05);
	float core = exp(-dot(core_p, core_p) * 3.1) * 0.74;
	vec2 soft_p = (p - vec2(0.06, 0.02)) * vec2(0.96, 1.30);
	float penumbra = exp(-dot(soft_p, soft_p) * 2.2) * 0.50;
	float edge = 1.0 - smoothstep(0.68, 1.0, length(p * vec2(0.95, 1.12)));
	float fade = clamp(1.0 - lift * 0.78, 0.18, 1.0);
	// Close to black, so it still shows where the ground is already in shade
	ALBEDO = vec3(0.006, 0.006, 0.016);
	ALPHA = clamp((core + penumbra) * edge * opacity * fade, 0.0, 1.0) * 0.62;
}
