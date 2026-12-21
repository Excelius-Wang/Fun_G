shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

// Oldshore Scheme S-1: 1:1 Human-Scale 2.5D Street Prop Shader
// Shares single-source lighting library (hd2d_light.gdshaderinc) with all architecture & characters
// so 2.5D pixel props cast/receive real 3D shadows and share identical warm OmniLight3D & AgX Punchy light!
#include "res://shaders/hd2d_light.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;

varying vec3 wn;
varying float local_h;

void vertex() {
	local_h = VERTEX.y;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < 0.45) {
		discard;
	}
	vec3 n_raw = texture(normal_tex, UV).rgb * 2.0 - 1.0;
	wn = normalize(vec3(n_raw.x, n_raw.y, max(0.24, n_raw.z)));

	// Subtle ground-contact AO at prop base so every stool, drum, pump & planter feels firmly grounded
	float g_ao = mix(0.72, 1.02, smoothstep(0.0, 0.38, local_h));
	ALBEDO = tex.rgb;
	EMISSION = tex.rgb * hd2d_hemisphere_ambient(wn) * g_ao;
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = dot(wn, light_w);
		float sun_graze = smoothstep(-0.26, 0.52, ndl);
		vec3 bounce = vec3(0.38, 0.28, 0.19);
		vec3 key = HD2D_SUN_COLOR * (0.14 + 0.88 * sun_graze);
		DIFFUSE_LIGHT += ATTENUATION * mix(bounce, key, sun_graze);
	} else {
		DIFFUSE_LIGHT += hd2d_point_diffuse(wn, light_w, LIGHT_COLOR, ATTENUATION, 0.84);
	}
}
