shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

// Oldshore Scheme T-1: Outline-Free Painterly HD-2D Foliage & Trailing Vine Shader
// Inspired by Threads of Time:
//   - Zero black outlines; soft coastal-breeze sway (top-anchored for hanging vines, base-anchored for shrubs)
//   - Unified Hemisphere GI + directional warm sunset subsurface translucency + real OmniLight3D support
#include "res://shaders/hd2d_light.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform float sway_amp = 0.055;
uniform float sway_phase = 0.0;
// 1.0 = hanging vine (top UV.y=0 pinned, bottom tendrils sway), 0.0 = ground shrub (bottom UV.y=1 pinned, top leaves sway)
uniform float hang_mode = 1.0;

varying vec3 wn;
varying float sway_w;

void vertex() {
	float flex = mix(1.0 - UV.y, UV.y, hang_mode);
	sway_w = flex;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.65 + wp.x * 0.72 + wp.z * 0.55 + sway_phase)
		+ 0.38 * sin(TIME * 3.10 + wp.x * 1.45 - sway_phase);
	VERTEX.x += wave * sway_amp * flex * flex;
	VERTEX.z += wave * sway_amp * 0.45 * flex * flex;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < 0.48) {
		discard;
	}
	vec3 n_raw = texture(normal_tex, UV).rgb * 2.0 - 1.0;
	wn = normalize(vec3(n_raw.x, n_raw.y, max(0.28, n_raw.z)));

	// Subtle ambient occlusion near wall attachment / ground contact
	float ao = mix(0.76, 1.04, clamp(sway_w * 1.15, 0.0, 1.0));
	ALBEDO = tex.rgb;
	EMISSION = tex.rgb * hd2d_hemisphere_ambient(wn) * ao;
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = dot(wn, light_w);
		float wrap = smoothstep(-0.35, 0.65, ndl);
		// Warm sunset leaf subsurface scatter so coastal ivy glows golden-olive along backlit edges
		vec3 sss = vec3(0.46, 0.42, 0.16) * (0.28 + 0.42 * (1.0 - wrap));
		DIFFUSE_LIGHT += ATTENUATION * (HD2D_SUN_COLOR * (0.14 + 0.86 * wrap) + sss * 0.35);
	} else {
		DIFFUSE_LIGHT += hd2d_point_diffuse(wn, light_w, LIGHT_COLOR, ATTENUATION, 0.82);
	}
}
