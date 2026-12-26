shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
// What boots and wheels leave in loose salt: a dent, dark towards the light, and behind a boot a pale lip on the far side. The wind fills it in again.
// Not blend_mul: the renderer halves what it writes, and so a mark would lie in a grey box.
#include "res://world/scenic/common.gdshaderinc"

uniform float now = 0.0;
uniform vec3 by = vec3(0.0);         // the lamp one sees them by: x, z, how far it reaches. They are drawn after the dust and have to know where it lies over them
uniform float clear = 0.0;           // 1: one sees the whole flat
uniform float late = 0.0;            // 1 night: the lip has no light to catch
varying flat vec4 mark;      // when it was made, 0 a boot 1 a wheel, chance, how deep
varying vec2 at;

void vertex() {
	mark = INSTANCE_CUSTOM;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float shape(vec2 p) {
	if (mark.y > 0.5) return abs(p.x) - 0.60 + 0.34 * (vnoise(at * 4.0 + p.x) - 0.5);
	return length(p * vec2(mix(1.12, 1.45, smoothstep(-0.2, 0.7, p.y)), 1.0)) - 0.86 + 0.13 * exp(-pow((p.y - 0.22) * 4.5, 2.0));      // broad in front, narrow at the heel, in one piece: two dots in a row would look like a pause in a sentence
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	bool wheel = mark.y > 0.5;
	float d = shape(p);
	float dent = 1.0 - smoothstep(-0.16, 0.05, d);
	float edge = wheel ? 0.0 : (1.0 - smoothstep(0.0, 0.22, abs(d - 0.14))) * step(0.05, d) * step(0.0, p.x * 0.7 + p.y * 0.5);      // a rut has none: drawn out so long it looked like a scratch in the shade
	float age = now - mark.x;
	float stay = (1.0 - smoothstep(wheel ? 12.0 : 4.0, wheel ? 38.0 : 15.0, age + mark.z * 4.0)) * mark.w * step(0.0, age);
	stay *= max(clear, 1.0 - smoothstep(by.z * 0.35, by.z, length((at - by.xy) * vec2(0.8, 1.0))));
	if (wheel) {       // the crust is hard: a wheel shows best where salt lies loose on it. Never nothing at all, or what is left looks like footprints
		vec2 g = floor(at * DENSITY * 0.5) / DENSITY * 2.0;
		stay *= mix(0.50, 1.0, smoothstep(0.36, 0.62, 0.65 * vnoise(g * 0.9 + 7.0) + 0.35 * vnoise(g * 4.2)));
		dent *= 0.72 + 0.28 * step(0.45, fract(at.x * 3.1 + at.y * 3.1));
	}
	vec3 lip = to_linear(mix(vec3(1.0, 0.93, 0.84), vec3(0.42, 0.44, 0.56), late));
	float a = clamp(dent + edge * 0.55, 0.0, 1.0);
	ALBEDO = mix(lip, vec3(0.020, 0.014, 0.022), dent / max(a, 0.001) * step(0.001, dent));
	ALPHA = (dent > 0.02 ? dent * 0.42 : edge * 0.34) * stay;
}
