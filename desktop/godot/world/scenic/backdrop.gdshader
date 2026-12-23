shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Painted planes that slide at their own speed. The pan slides faster towards the viewer. Cloud drifts,
// loose salt runs over the pan in the gusts, and one beacon still answers.
#include "common.gdshaderinc"
uniform sampler2D sky : source_color, filter_nearest, repeat_disable;
uniform sampler2D cloud : filter_nearest, repeat_disable;
uniform sampler2D far : source_color, filter_nearest, repeat_disable;
uniform sampler2D pan : source_color, filter_nearest, repeat_disable;
uniform vec2 look = vec2(-0.6, 3.4);
uniform vec2 sun = vec2(-9.35, 9.02);
uniform vec2 beacon = vec2(0.0);
uniform float dusk = 1.0;                       // 0 as painted, 1 the far side falls into shade so the houses lead
const vec2 HOME = vec2(-0.6, 3.4);
const float X0 = -20.0;
const float SPAN = 39.0;
const float HOR = 8.45;

vec4 at(sampler2D tex, vec2 p, float top) {
	vec2 q = vec2(p.x - X0, top - p.y) * DENSITY;
	return textureLod(tex, (floor(q) + 0.5) / vec2(textureSize(tex, 0)), 0.0);
}

vec3 hex(int c) {
	return vec3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0;
}

void fragment() {
	vec2 s = (UV - 0.5) * vec2(1.0, -1.0) * (VIEWPORT_SIZE / DENSITY) * 1.02;
	vec2 move = look - HOME;
	float hor = HOR - move.y * 0.90;            // the horizon barely moves when the walker does
	vec2 p = s + HOME;
	vec2 g = vec2(1.0 / DENSITY);
	float u = p.y + HOR - hor;
	float grain = bayer(FRAGCOORD.xy);
	float near_sun = exp(-length((vec2(p.x, u) - sun) * vec2(0.62, 1.25)) * 0.42);
	vec3 c = at(sky, vec2(p.x + floor(move.x * 0.03 * DENSITY) * g.x, u), 14.0).rgb;
	c *= mix(vec3(1.0), mix(vec3(0.42, 0.40, 0.56), vec3(0.96, 0.86, 0.80), smoothstep(0.08, 0.62, near_sun)), dusk);
	// Cloud keeps its shape and takes the light of the place it is in
	float drift = floor((clock * 0.035 + blown * 0.010) * DENSITY) * g.x;
	float cx = mod(p.x + floor(move.x * 0.03 * DENSITY) * g.x + drift - X0, SPAN) + X0;
	vec4 k = at(cloud, vec2(cx, u), 14.0);
	if (u > HOR && k.a > 0.5) {
		float warm = clamp(0.25 + near_sun * 1.3 + (HOR + 2.2 - u) * 0.10, 0.0, 1.0);
		bool lit = k.r > 0.8;
		float v = clamp(floor((warm + (lit ? 0.2 : 0.0)) * 12.0 + 0.5 + grain * 0.85) / 12.0, 0.0, 1.0) * 3.0;
		vec3 a = lit ? hex(0xd69a86) : hex(0x6d6c86);
		a = mix(a, lit ? hex(0xf0a877) : hex(0x8f7384), clamp(v, 0.0, 1.0));
		a = mix(a, lit ? hex(0xffc27a) : hex(0xb67f7b), clamp(v - 1.0, 0.0, 1.0));
		a = mix(a, lit ? hex(0xffe0a0) : hex(0xdd9a72), clamp(v - 2.0, 0.0, 1.0));
		if (!lit) a *= 0.92 + 0.36 * k.r;
		c = to_linear(a) * mix(vec3(1.0), mix(vec3(0.50, 0.46, 0.62), vec3(1.0, 0.90, 0.84), smoothstep(0.08, 0.6, near_sun)), dusk);
	}
	if (u < HOR) {
		float drop = HOR - u;
		float slide = clamp(0.10 + 0.55 * drop / 4.0, 0.0, 1.0);
		vec2 q = vec2(p.x + floor(move.x * slide * DENSITY) * g.x, max(u, 3.45));
		c = at(pan, q, HOR).rgb;
		// The sun lays one road of light over the crust. The rest is already in shade
		float path = exp(-pow((q.x - sun.x - 0.55 * drop) / (0.9 + drop * 1.0), 2.0));
		vec3 shade = mix(vec3(0.36, 0.29, 0.40), vec3(0.92, 0.74, 0.62), path);
		shade = mix(shade, vec3(0.80, 0.58, 0.50), 0.55 * exp(-drop * 3.2));
		c *= mix(vec3(1.0), shade, dusk);
		// Salt on the run, in the pan's own perspective
		float z = 5.2 / (drop + 0.16);
		float gust = wind(vec2(q.x * (1.0 + 0.12 * z), -7.0 - z));
		float lane = (q.x + 1.5) * z * 0.26;
		float row = z * 3.9 + 0.35 * sin(lane * 1.7);
		float n = 0.6 * vnoise(vec2((lane + blown * 0.24) * 0.9, row * 1.5)) + 0.4 * vnoise(vec2((lane + blown * 0.34) * 2.2, row * 3.6));
		float run = smoothstep(0.78 - 0.42 * gust, 0.94 - 0.40 * gust, n) * smoothstep(0.10, 0.45, gust) * smoothstep(0.08, 0.5, drop);
		run = floor(run * 3.0 + 0.5 + grain) / 3.0;
		c = mix(c, to_linear(vec3(0.98, 0.80, 0.64)) * mix(1.0, 0.50 + 0.50 * path, dusk), run * 0.70);
		// A few crystals catch the sun, each for a moment
		vec2 cell = floor(q * DENSITY / 3.0);
		float spark = step(0.985, hash1(cell)) * step(0.93, sin(clock * (0.6 + hash1(cell + 7.0)) + hash1(cell + 3.0) * 6.28));
		if (all(lessThan(mod(floor(q * DENSITY), 3.0), vec2(1.0)))) c += vec3(0.9, 0.62, 0.34) * spark * (0.25 + path) * smoothstep(0.2, 0.8, drop);
	}
	vec2 fp = vec2(p.x + floor(move.x * (u < 8.2 ? 0.20 : 0.10) * DENSITY) * g.x, u);
	vec4 f = at(far, fp, 11.4);
	float blink = beacon == vec2(0.0) ? 0.0 : smoothstep(0.86, 0.97, sin(clock * 1.45));
	vec2 b = abs(fp - beacon);
	if (u > 6.25 && u < 11.35 && f.a > 0.5) {
		c = f.rgb * mix(vec3(1.0), mix(vec3(0.62, 0.55, 0.68), vec3(1.0), smoothstep(0.05, 0.5, near_sun)), dusk);
		if (beacon != vec2(0.0) && b.x < 0.07 && b.y < 0.07) c = mix(to_linear(vec3(0.62, 0.40, 0.34)), vec3(1.7, 1.15, 0.55), blink);
	}
	c += vec3(0.75, 0.40, 0.16) * blink * exp(-length(fp - beacon) * 6.0) * 0.8;
	if (stage == 0 || stage == 2) c = to_linear(vec3(0.72));
	ALBEDO = c;
}
