shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Smoke as thinning pixels, so it goes through the same colour pass as everything else.
// puffs = 0 is a stove. puffs > 0 is an engine that throws a ring that many times a second.
#include "common.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.93, 0.76, 0.68);
uniform float lean = 0.5;
uniform float puffs = 0.0;
varying float push;

void vertex() {
	push = wind((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz);
}

void fragment() {
	float v = 1.0 - UV.y;
	float way = lean < 0.0 ? -1.0 : 1.0;   // leans to the left when negative
	float ux = lean < 0.0 ? 1.0 - UV.x : UV.x;
	float bend = abs(lean) * (0.35 + 1.5 * push);
	float x = ux - 0.30 - bend * v * v * 0.55 - (0.05 + 0.05 * push) * sin(v * 6.0 - clock * 1.3) * v;
	float n = fbm(vec2(x * 5.0, v * 4.0 - clock * 0.75));
	float d = 0.0;
	float lit = n + (x * way < 0.0 ? 0.08 : -0.06);
	if (puffs > 0.0) {
		const float LIFE = 2.9;
		for (int i = 0; i < 6; i++) {
			float t = fract(clock * puffs / 6.0 + float(i) / 6.0) * 6.0 / puffs / LIFE;
			if (t > 1.0) continue;
			vec2 c = vec2(0.30 + bend * t * t * 0.55, pow(t, 0.72) * 0.84 + 0.01);
			float r = 0.032 + 0.17 * sqrt(t);
			vec2 o = (vec2(ux, v) - c) / r;
			float here = (1.0 - smoothstep(0.40, 1.0, length(o) + 0.5 * (n - 0.5))) * (1.12 - t) * 1.15;
			if (here > d) {
				d = here;
				lit = 0.52 + 0.16 * dot(o, vec2(-0.8 * way, 0.6)) + 0.25 * (n - 0.5);   // round side to the sun
			}
		}
	} else {
		float w = 0.05 + 0.20 * v;
		d = (1.0 - smoothstep(0.2, 1.0, abs(x) / w)) * (1.0 - v) * (0.42 + 1.1 * n) * smoothstep(0.0, 0.05, v);
	}
	if (d < 0.38 + bayer(FRAGCOORD.xy) * 0.62 || stage != 3) discard;
	ALBEDO = to_linear(mix(tint * vec3(0.62, 0.60, 0.74), tint, floor(smoothstep(0.42, 0.62, lit) * 3.0 + 0.5) / 3.0));
}
