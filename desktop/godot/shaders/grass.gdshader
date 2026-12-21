shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://shaders/hd2d_light.gdshaderinc"

uniform vec2 walker;
uniform vec2 truck;
uniform float vehicle_scale;
uniform float angle;
uniform float clock;
varying float tip;

void vertex() {
	tip = UV.y;
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	vec2 diff = (p - truck) / vehicle_scale;
	vec2 forward = vec2(cos(angle), -sin(angle));
	vec2 v = diff - forward * clamp(dot(diff, forward), -1.4, 1.4);
	vec2 h = p - walker;
	vec2 bend = v * (1. - smoothstep(.6, 1.5, length(v))) + h * (1. - smoothstep(.1, .8, length(h)));
	float wind = sin(p.x * 1.32 + p.y * 1.45 - clock * 2.8) + .48 * sin(p.y * 4.1 - clock * 4.0);
	VERTEX.xz += vec2(wind * .081 + .06, wind * .016) * tip + tip * bend * .68;
	VERTEX.y -= tip * min(.36, length(bend) * .6);
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.05)) * mix(.50, 1.24, tip);
	EMISSION = ALBEDO * HD2D_AMBIENT_SHADOW;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += HD2D_SUN_COLOR * 0.80 * ATTENUATION;
	} else {
		vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
		DIFFUSE_LIGHT += hd2d_point_diffuse(vec3(0.0, 1.0, 0.0), light_w, LIGHT_COLOR, ATTENUATION, 0.65);
	}
}
