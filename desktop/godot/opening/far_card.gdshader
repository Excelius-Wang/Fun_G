shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Somebody far away under a lamp: warm from its side, the night's colour on the other.
#include "res://world/scenic/common.gdshaderinc"
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform float count = 1.0;
uniform float now = 0.0;
uniform vec3 flame = vec3(0.2, 0.0, 1.0);  // where the lamp is on the card, from the left and from the top, and how bright

void fragment() {
	vec4 c = texture(tex, vec2((UV.x + now) / count, UV.y));
	if (c.a < 0.5) discard;
	float l = 1.0 - clamp(length((UV - flame.xy) * vec2(0.9, 0.75)), 0.0, 1.0);
	l = floor(l * 5.0 + 0.5) / 5.0;
	ALBEDO = c.rgb * mix(to_linear(vec3(0.46, 0.50, 0.68)), to_linear(vec3(1.0, 0.86, 0.62)) * 1.5, l * flame.z);
}
