shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Last pass over a fight on the salt: contact shade, edges lit from the right, haze, cool shade near the viewer.
#include "res://world/scenic/common.gdshaderinc"
#include "res://world/scenic/edges.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float hush = 0.0;                  // 1 while everything but the one who acts falls back
uniform vec2 spot = vec2(0.5);             // where on the screen that one is
uniform float flash = 0.0;                 // a shot lights the whole pan
uniform vec4 glow = vec4(0.5, 0.5, 0.2, 0.0);   // light thrown by a blow: where on the screen, how far, how strong
uniform vec3 glow_col : source_color = vec3(1.0, 0.62, 0.26);
uniform float stark = 0.0;                 // 1 for the one instant that a heavy blow is only dark and light

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 e = 1.0 / VIEWPORT_SIZE;
	vec3 ink = textureLod(scene, uv, 0.0).rgb;
	float raw = textureLod(depths, uv, 0.0).r;
	float d = away(uv, INV_PROJECTION_MATRIX);
	vec4 v4 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, raw, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v4.xyz / v4.w, 1.0)).xyz;
	bool open_air = d > 90.0;
	if (!open_air) {
		ink = edges(ink, uv, e, INV_PROJECTION_MATRIX, d, FRAGCOORD.xy, vec3(1.0, 0.80, 0.52), true);
		float far = smoothstep(-3.4, -8.6, w.z) * (1.0 - smoothstep(0.4, 2.2, w.y));
		ink = mix(ink, mix(to_linear(vec3(0.76, 0.79, 0.84)), to_linear(vec3(0.95, 0.90, 0.78)), smoothstep(0.15, 0.95, uv.x)) * 0.86, floor(far * 0.82 * 40.0 + 0.5 + bayer(FRAGCOORD.xy)) / 40.0);
	}
	float east = exp(-length((uv - vec2(1.02, 0.26)) * vec2(1.25, 1.5)) * 2.6);
	ink += vec3(0.20, 0.135, 0.06) * east;
	float torn = fbm(vec2(uv.x * 7.0 + blown * 0.05, uv.y * 13.0));
	ink += vec3(0.075, 0.055, 0.03) * smoothstep(0.40, 0.72, torn) * smoothstep(0.15, 0.95, uv.x) * smoothstep(0.75, 0.30, uv.y);
	// The near ground lies in the shade of a cloud, so that the words down there have something quiet behind them
	float near = open_air ? 0.0 : smoothstep(3.6, 9.5, w.z);
	ink *= mix(vec3(1.0), vec3(0.30, 0.34, 0.50), floor(near * 14.0 + 0.5 + bayer(FRAGCOORD.xy)) / 14.0);
	ink = pow(max(ink, vec3(0.0)) / 0.20, vec3(1.16)) * 0.20;
	ink = ink * (1.0 + ink * 0.10) / (1.0 + ink * 0.46) * 1.16;
	float y = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = max(mix(vec3(y), ink, 1.06), vec3(0.0)) + vec3(0.002, 0.003, 0.008);
	vec2 q = (uv - 0.5) * vec2(1.0, 0.92);
	ink *= 1.0 - 0.44 * smoothstep(0.28, 0.74, length(q));
	vec2 off = (uv - spot) * vec2(1.0, 0.75);
	ink *= mix(1.0, mix(1.0, 0.42, smoothstep(0.10, 0.45, length(off))), hush);
	ink = ink * (1.0 + flash * 0.9) + vec3(0.30, 0.22, 0.12) * flash;
	if (glow.w > 0.0) {
		float g = 1.0 - smoothstep(0.0, glow.z, length((uv - glow.xy) * vec2(1.0, 0.72)));
		g = min(floor(g * glow.w * 9.0 + bayer(FRAGCOORD.xy)) / 9.0, 1.0);
		ink *= mix(vec3(1.0), to_linear(glow_col) * 2.3 + 0.12, g * (1.0 - smoothstep(0.9, 1.6, dot(ink, vec3(0.33)))));   // fire keeps its own colour
	}
	if (stark > 0.0) {
		float light = dot(ink, vec3(0.3, 0.5, 0.2));
		ink = mix(ink, light > 0.95 ? ink : light + (bayer(FRAGCOORD.xy) - 0.5) * 0.05 > 0.30 ? to_linear(vec3(0.98, 0.80, 0.52)) : light > 0.10 ? to_linear(vec3(0.56, 0.24, 0.28)) : to_linear(vec3(0.10, 0.06, 0.15)), stark);
	}
	ALBEDO = ink;
}
