shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Smoke as thinning pixels, so it goes through the same colour pass as everything else.
#include "common.gdshaderinc"
uniform float clock = 0.0;
uniform vec3 tint : source_color = vec3(0.93, 0.76, 0.68);
uniform float lean = 0.5;

void fragment() {
	float v = 1.0 - UV.y;
	float x = UV.x - 0.5 - lean * v * v * 0.45 - 0.07 * sin(v * 6.0 - clock * 0.9) * v;
	float w = 0.05 + 0.20 * v;
	float n = fbm(vec2(x * 5.0, v * 4.0 - clock * 0.45)) ;
	float d = (1.0 - smoothstep(0.2, 1.0, abs(x) / w)) * (1.0 - v) * (0.35 + 1.1 * n) * smoothstep(0.0, 0.05, v);
	if (d < 0.42 + bayer(FRAGCOORD.xy) * 0.62 || stage != 3) discard;
	ALBEDO = to_linear(mix(tint * vec3(0.62, 0.60, 0.74), tint, smoothstep(0.42, 0.62, n + (x < 0.0 ? 0.08 : -0.06))));
}
