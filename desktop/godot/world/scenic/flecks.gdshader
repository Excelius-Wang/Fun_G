shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Specks in the air, one or two pixels each. 0: dust and straw riding the wind. 1: moths round a lamp.
#include "common.gdshaderinc"
uniform int kind = 0;
uniform vec3 room = vec3(30.0, 4.6, 11.0);
varying flat vec4 ink;

void vertex() {
	float id = float(INSTANCE_ID);
	vec4 h = vec4(hash1(vec2(id, 1.7)), hash1(vec2(id, 5.3)), hash1(vec2(id, 9.1)), hash1(vec2(id, 13.9)));
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 px = vec2(1.0);
	vec3 p;
	ink = vec4(1.0, 0.86, 0.64, 1.0);
	if (kind == 0) {
		float run = blown * (0.55 + 0.6 * h.w) + clock * 0.12;
		p = vec3(fract(h.x + run * WAY.x / room.x), h.y * h.y, fract(h.z + run * WAY.y / room.z)) * room - room * vec3(0.5, 0.0, 0.5);
		float g = wind(o.xz + p.xz);
		p.y += 0.16 * sin(clock * (0.7 + h.w) + h.x * 40.0) + 0.35 * g * sin(run * 2.0 + h.y * 30.0) * h.y;
		bool straw = h.w > 0.90;
		ink.a = step(h.z * 0.86, 0.10 + 0.9 * g);
		if (straw) {
			px = vec2(3.0 + floor(h.x * 2.0), 1.0 + step(0.5, fract(run * 1.3 + h.x)));
			ink.rgb = vec3(0.86, 0.62, 0.32);
			ink.a = step(0.35, g);
			p.y *= 0.5;
		} else {
			px = vec2(1.0 + step(0.45, g) + step(0.75, g), 1.0);
			ink.rgb *= 0.72 + 0.45 * h.x;
		}
	} else {
		float a = clock * (2.2 + 2.4 * h.x) * (h.y > 0.5 ? 1.0 : -1.0) + h.z * 6.28;
		p = vec3(cos(a) * (0.16 + 0.22 * h.w), 0.16 * sin(a * 1.7 + h.x * 9.0), sin(a) * 0.18);
		px = vec2(1.0 + step(0.0, sin(clock * 31.0 + id)), 1.0);
		ink = vec4(1.0, 0.93, 0.74, 1.0);
	}
	vec4 v = VIEW_MATRIX * vec4(o + p, 1.0);
	v.xy = (floor(v.xy * DENSITY) + 0.5) / DENSITY + (VERTEX.xy + 0.5) * px / DENSITY;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	if (ink.a < 0.5 || stage != 3) discard;
	ALBEDO = to_linear(ink.rgb);
}
