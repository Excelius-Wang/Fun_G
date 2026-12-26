shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// The paving on the sea wall. Colour and slope of every spot come from studies/opening/art; sun, lamp and shadows fall on it live.
#include "res://world/scenic/common.gdshaderinc"
uniform sampler2D skin : source_color, filter_nearest, repeat_disable;
uniform sampler2D face : filter_nearest, repeat_disable;                     // leans to the right, towards us; how much sky it sees
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 per = vec2(DENSITY, DENSITY * 0.6157);
	vec2 g = floor(vec2(wp.x + 14.0, wp.z + 2.45) * per);
	ivec2 at = ivec2(clamp(g, vec2(0.0), vec2(textureSize(skin, 0)) - 1.0));
	vec3 c = texelFetch(skin, at, 0).rgb;
	vec3 f = texelFetch(face, at, 0).rgb;
	vec3 n = normalize(vec3((f.x - 0.5) * 1.9, 1.0, (f.y - 0.5) * 1.9));
	// Salt on the run over the stones
	vec2 q = g / per;
	float run = floor(sand_run(q - vec2(14.0, 2.45)) * 3.0 + 0.5) / 3.0;
	c = mix(c, to_linear(vec3(0.93, 0.84, 0.76)), run * 0.40);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c;
	EMISSION = ALBEDO * fill_light(n) * f.z;
}

void light() {
	float dither = bayer(FRAGCOORD.xy) * 0.7;
	if (LIGHT_IS_DIRECTIONAL) {
		float d = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
		DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * clamp(floor(d * 16.0 + 0.5 + dither) / 16.0, 0.0, 1.2);
	} else {
		float l = max(LIGHT_COLOR.r, 0.001);
		float k = ATTENUATION * (0.22 + 0.78 * max(dot(NORMAL, LIGHT), 0.0)) * l / PI;
		DIFFUSE_LIGHT += LIGHT_COLOR / l * floor(k * 22.0 + 0.5 + dither) / 22.0;
	}
}
