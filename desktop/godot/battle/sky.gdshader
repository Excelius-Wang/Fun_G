shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The painted far side of the salt flat, see studies/first-fight/paint_basin.py. Cloud drifts, each plane slides at its own speed.
#include "res://world/scenic/common.gdshaderinc"
uniform sampler2D sky : source_color, filter_nearest, repeat_disable;
uniform sampler2D cloud : source_color, filter_nearest, repeat_disable;
uniform sampler2D far : source_color, filter_nearest, repeat_disable;
uniform sampler2D pan : source_color, filter_nearest, repeat_disable;
uniform vec2 look = vec2(0.0);
uniform vec2 home = vec2(0.0);
const float X0 = -16.0;
const float SPAN = 32.0;
const float HOR = 4.65;

vec4 at(sampler2D tex, vec2 p, float top) {
	vec2 q = vec2(p.x - X0, top - p.y) * DENSITY;
	return textureLod(tex, (floor(q) + 0.5) / vec2(textureSize(tex, 0)), 0.0);
}

void fragment() {
	vec2 s = (UV - 0.5) * vec2(1.0, -1.0) * (VIEWPORT_SIZE / DENSITY) * 1.02;
	vec2 move = look - home;
	vec2 p = s + home + vec2(0.0, move.y);      // everything goes up and down together, the horizon is far but the set is not deep
	float px = 1.0 / DENSITY;
	vec3 c = at(sky, vec2(p.x, p.y), 9.6).rgb;
	float drift = floor((clock * 0.045 + blown * 0.008) * DENSITY) * px;
	float cx = mod(p.x + floor(move.x * 0.05 * DENSITY) * px + drift - X0, SPAN) + X0;
	vec4 k = at(cloud, vec2(cx, p.y), 9.6);
	if (k.a > 0.5) c = mix(k.rgb, c, 0.30 * smoothstep(1.6, 0.2, p.y - HOR));
	if (p.y < HOR) {
		float drop = HOR - p.y;
		float slide = clamp(0.10 + 0.62 * drop / 1.4, 0.0, 1.0);
		vec2 q = vec2(p.x + floor(move.x * slide * DENSITY) * px, max(p.y, 3.02));
		c = at(pan, q, HOR).rgb;
		float z = 3.1 / (drop + 0.10);
		float gust = wind(vec2(q.x * (1.0 + 0.12 * z), -7.0 - z));
		float lane = (q.x + 2.0) * z * 0.20;
		float n = 0.6 * vnoise(vec2((lane + blown * 0.24) * 0.9, z * 5.1)) + 0.4 * vnoise(vec2((lane + blown * 0.34) * 2.2, z * 12.0));
		float run = smoothstep(0.78 - 0.42 * gust, 0.94 - 0.40 * gust, n) * smoothstep(0.10, 0.45, gust) * smoothstep(0.04, 0.3, drop);
		c = mix(c, vec3(0.95, 0.90, 0.80), floor(run * 3.0 + 0.5 + bayer(FRAGCOORD.xy)) / 3.0 * 0.7);
	}
	float slow = p.y < 4.9 && p.x < 0.0 ? 0.34 : 0.16;       // the tug stands nearer than the ridge
	vec4 f = at(far, vec2(p.x + floor(move.x * slow * DENSITY) * px, p.y), 9.4);
	if (f.a > 0.5 && p.y > 2.95 && p.y < 9.35) c = f.rgb;
	c *= vec3(0.80, 0.80, 0.82);
	if (stage == 0 || stage == 2) c = to_linear(vec3(0.72));
	ALBEDO = c;
}
