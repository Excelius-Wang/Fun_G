shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Oldshore Scheme T-1: Delicate Animated Kitchen Steam Wisp Shader (Last Bus Noodles bowls & cauldron)
uniform float phase = 0.0;
uniform float opacity = 0.34;

void fragment() {
	float t = TIME * 0.85 + phase;
	vec2 uv = UV;
	// Gentle S-curve drift as warm broth steam rises and disperses
	float rise = fract(1.0 - uv.y - t * 0.42);
	float sway = sin(uv.y * 9.0 + t * 2.6) * 0.16 * (1.0 - uv.y);
	float cx = abs((uv.x - 0.5) - sway);
	float width = mix(0.26, 0.11, uv.y);
	float core = 1.0 - smoothstep(width * 0.35, width, cx);
	float puffs = 0.55 + 0.45 * sin(uv.y * 12.5 + t * 3.8);
	float vfade = smoothstep(0.0, 0.24, 1.0 - uv.y) * smoothstep(0.0, 0.35, uv.y);
	float a = core * puffs * vfade * opacity;
	if (a < 0.01) {
		discard;
	}
	// Warm cream-golden steam illuminated by the noodle stall tungsten lamps
	ALBEDO = vec3(1.00, 0.90, 0.72);
	ALPHA = a;
}
