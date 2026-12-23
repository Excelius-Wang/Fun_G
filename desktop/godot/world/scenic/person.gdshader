shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Approved sprites, unchanged pixels. They only take the light of the place they stand in.
#include "common.gdshaderinc"
uniform sampler2D atlas_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_nearest, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool flip = false;
uniform bool stall_lamp = false;
uniform float edge = 1.0;   // how strongly the low sun draws the outline
uniform vec3 air = vec3(0.66, 0.63, 0.84);   // the colour of the light he stands in
uniform float bright = 1.0;   // what the pale parts of him gain: scarf, face, lining
varying float rim;

float ink_at(vec2 q) {
	vec2 a = step(uv_rect.xy, q) * step(q, uv_rect.xy + uv_rect.zw);
	return texture(atlas_tex, q).a * a.x * a.y;
}

void fragment() {
	vec2 q = uv_rect.xy + vec2(flip ? 1.0 - UV.x : UV.x, UV.y) * uv_rect.zw;
	vec4 ink = texture(atlas_tex, clamp(q, uv_rect.xy + 1e-4, uv_rect.xy + uv_rect.zw - 1e-4));
	if (ink.a < 0.46) discard;
	vec2 t = 2.0 / vec2(textureSize(atlas_tex, 0));
	float side = flip ? -1.0 : 1.0;
	rim = 1.0 - min(ink_at(q + vec2(-side * t.x, 0.0)), ink_at(q + vec2(-side * t.x, -t.y)));
	ALBEDO = ink.rgb;
	EMISSION = ink.rgb * air * mix(1.0, bright, smoothstep(0.10, 0.42, max(ink.r, max(ink.g, ink.b))));
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += (vec3(0.62, 0.44, 0.22) + rim * edge * vec3(1.9, 1.25, 0.62)) * ATTENUATION;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * 0.5;
	}
}
