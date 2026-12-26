shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Last pass over the street at night and on the morning after. What is painted beyond the houses was painted for the evening:
// at night only how light it is counts, and that is put through the colours of a night sky.
#include "res://world/scenic/common.gdshaderinc"
#include "res://world/scenic/edges.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 look = vec2(0.0);
uniform float dawn = 0.0;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 e = 1.0 / VIEWPORT_SIZE;
	vec3 ink = textureLod(scene, uv, 0.0).rgb;
	float d = away(uv, INV_PROJECTION_MATRIX);
	vec4 v4 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v4.xyz / v4.w, 1.0)).xyz;
	if (d > 90.0) {
		float l = pow(dot(ink, vec3(0.3, 0.55, 0.15)), 0.4545);
		vec3 dark = mix(to_linear(vec3(0.055, 0.060, 0.155)), to_linear(vec3(0.33, 0.37, 0.58)), smoothstep(0.15, 0.95, l));
		ink = mix(dark, mix(ink, ink * vec3(0.86, 0.98, 1.16), 0.6), dawn);
	} else {
		ink = edges(ink, uv, e, INV_PROJECTION_MATRIX, d, FRAGCOORD.xy, mix(vec3(0.46, 0.56, 0.90), vec3(1.0, 0.78, 0.50), dawn), false);
		ink *= mix(vec3(1.0), vec3(0.52, 0.50, 0.70), smoothstep(7.8, 9.8, w.z));
	}
	ink = pow(max(ink, vec3(0.0)) / 0.20, vec3(1.12)) * 0.20;
	ink = ink * (1.0 + ink * 0.10) / (1.0 + ink * 0.42) * 1.22;
	float y = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = max(mix(vec3(y), ink, 1.04), vec3(0.0)) + vec3(0.0030, 0.0030, 0.0080);
	vec2 c = (uv - 0.5) * vec2(1.0, 0.92);
	ink *= 1.0 - mix(0.50, 0.38, dawn) * smoothstep(0.28, 0.76, length(c));
	ALBEDO = ink;
}
