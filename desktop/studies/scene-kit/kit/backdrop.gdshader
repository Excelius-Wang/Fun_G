shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Three painted planes that slide at their own speed. The pan slides faster towards the viewer.
#include "common.gdshaderinc"
uniform sampler2D sky : source_color, filter_nearest, repeat_disable;
uniform sampler2D far : source_color, filter_nearest, repeat_disable;
uniform sampler2D pan : source_color, filter_nearest, repeat_disable;
uniform vec2 look = vec2(-0.6, 3.4);
const vec2 HOME = vec2(-0.6, 3.4);
const float X0 = -20.0;
const float HOR = 8.45;

vec4 at(sampler2D tex, vec2 p, float top) {
	vec2 q = vec2(p.x - X0, top - p.y) * DENSITY;
	return textureLod(tex, (floor(q) + 0.5) / vec2(textureSize(tex, 0)), 0.0);
}

void fragment() {
	vec2 s = (UV - 0.5) * vec2(1.0, -1.0) * (VIEWPORT_SIZE / DENSITY) * 1.02;
	vec2 move = look - HOME;
	float hor = HOR - move.y * 0.90;            // the horizon barely moves when the walker does
	vec2 p = s + HOME;
	vec2 g = vec2(1.0 / DENSITY);
	float u = p.y + HOR - hor;
	vec3 c = at(sky, vec2(p.x + floor(move.x * 0.03 * DENSITY) * g.x, u), 14.0).rgb;
	if (u < HOR) {
		float drop = HOR - u;
		float k = clamp(0.10 + 0.55 * drop / 4.0, 0.0, 1.0);
		c = at(pan, vec2(p.x + floor(move.x * k * DENSITY) * g.x, max(u, 3.45)), HOR).rgb;
	}
	vec4 f = at(far, vec2(p.x + floor(move.x * (u < 8.2 ? 0.20 : 0.10) * DENSITY) * g.x, u), 11.4);
	if (u > 6.25 && u < 11.35 && f.a > 0.5) c = f.rgb;
	if (stage == 0 || stage == 2) c = to_linear(vec3(0.72));
	ALBEDO = c;
}
