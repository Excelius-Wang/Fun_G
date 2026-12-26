shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Behind and before the town in the title: the night sky with its stars, the salt, and the wet trail the leaking truck leaves on it.
// Sky, clouds and salt are painted by studies/opening/art/paint_air.py (night, moonlit). Shadows come later, in dusk.gdshader, from what really stands there.
#include "res://world/scenic/common.gdshaderinc"
uniform sampler2D sky_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D cloud_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D salt_tex : source_color, filter_nearest, repeat_disable;
uniform vec2 home = vec2(0.0, 8.0);
uniform float hor = 4.75;
uniform vec2 moon = vec2(-6.75, 6.35);     // from the middle, over the horizon
uniform float eye = 2.82;                  // how high one looks from
uniform float lens = 14.0;
uniform vec4 trail[16];                    // where the truck has been: metres aside and away, how wide it is wet, 1

vec4 sheet(sampler2D tex, float x, float row) {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 q = floor(vec2(x * DENSITY + size.x * 0.5, row));
	if (q.y < 0.0 || q.y >= size.y) return vec4(0.0);
	return texelFetch(tex, ivec2(vec2(clamp(q.x, 0.0, size.x - 1.0), q.y)), 0);
}

// A star is one pixel. The few great ones have four more round them, now and then
vec3 stars(vec2 q, float up, float away_) {
	vec3 c = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float side = k == 0 ? 17.0 : 53.0;
		vec2 cell = floor(q / side);
		vec2 at = floor(vec2(hash1(cell + 3.0 + 70.0 * float(k)), hash1(cell + 41.0 + 70.0 * float(k))) * (side - 6.0)) + 3.0;
		float r = hash1(cell + 97.0 + 70.0 * float(k));
		float bright = k == 0 ? 0.04 + 0.30 * pow(r, 5.0) : 0.10 + 0.85 * pow(r, 6.0);
		if (r < (k == 0 ? 0.40 + 0.62 * vnoise(cell * 0.21 + 5.0) : 0.25)) continue;
		vec2 d = abs(q - cell * side - at);
		float blink = 0.80 + 0.20 * sin(clock * (1.3 + 2.6 * r) + r * 91.0);
		vec3 hue = mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.88, 0.70), step(0.72, fract(r * 57.0)));
		if (d.x + d.y < 0.5) c += hue * bright * blink;
		else if (k == 1 && bright > 0.42 && d.x + d.y < 1.5) c += hue * bright * 0.22 * step(0.86, blink);
	}
	return c * smoothstep(1.4, 5.0, up) * smoothstep(1.2, 5.5, away_);
}

void fragment() {
	vec2 g = vec2(1.0 / DENSITY);
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * (VIEWPORT_SIZE / DENSITY) * 1.02 + home;
	p = (floor(p / g) + 0.5) * g;
	float x = p.x - home.x, up = p.y - hor;
	vec3 c;
	if (up >= 0.0) {
		float rows = float(textureSize(sky_tex, 0).y);
		c = sheet(sky_tex, x, rows - up * DENSITY).rgb;
		c += stars(floor(vec2(x, up) / g), up, length(vec2(x, up) - moon));
		vec4 k = sheet(cloud_tex, x - floor(clock * 0.03 * DENSITY) / DENSITY, rows - up * DENSITY);
		c = mix(c, k.rgb, k.a);
	} else {
		c = sheet(salt_tex, x, -up * DENSITY).rgb;
		float d = 0.16 - up;
		vec2 m = vec2(x * eye / d, lens * eye / d);
		float wet = 0.0, drops = 0.0, tread = 0.0, rim = 0.0, deep = 0.0;
		for (int i = 0; i < 15; i++) {
			if (trail[i + 1].w < 0.5) break;
			vec2 a = trail[i].xy, s = trail[i + 1].xy - a;
			float f = clamp((m.y - a.y) / max(s.y, 1e-4), 0.0, 1.0);
			if (m.y < a.y || m.y > a.y + s.y) continue;
			float off = m.x - a.x - s.x * f;                 // so far beside the middle of the truck
			// Its wheels have broken the crust. Every hand's breadth a bar of the tyre
			float wheel = abs(off) - 0.87;
			float broken = 0.13 + 0.05 * vnoise(vec2(m.y * 3.0, 8.0 + sign(off)));
			tread = step(abs(wheel), broken) * (0.45 + 0.55 * step(0.45, fract(m.y * 3.2 + abs(wheel) * 1.8)));
			tread *= smoothstep(0.34, 0.62, vnoise(vec2(m.y * 0.9, 14.0 + 5.0 * sign(off))));      // where the crust is thick it carries, and nothing is seen: two lines without a gap are rails
			rim = min(tread * 9.0, 1.0) * step(broken, wheel * sign(off)) * step(wheel * sign(off), broken + 0.045);      // the side that faces the moon
			// It runs out under the tap, on the left. It splashes, and here and there it has stood for a moment
			float run = off + 0.42 + 0.60 * (vnoise(vec2(m.y * 0.7, 21.0)) - 0.5) + 0.22 * (vnoise(vec2(m.y * 2.1, 5.0)) - 0.5);
			float wide = mix(trail[i].z, trail[i + 1].z, f) * (0.55 + 0.95 * vnoise(vec2(m.y * 1.3, 3.0)));
			float edge = 0.09 * (vnoise(m * vec2(7.0, 3.5)) - 0.5);
			wet = step(abs(run) + edge, wide);
			deep = step(abs(run) + edge, wide * 0.62);
			vec2 cell = floor(m * vec2(5.0, 2.2));
			vec2 in_cell = fract(m * vec2(5.0, 2.2)) - 0.3 - 0.4 * vec2(hash1(cell), hash1(cell + 7.0));
			drops = step(length(in_cell), 0.10 + 0.16 * hash1(cell + 19.0)) * step(abs(run), wide + 0.34) * step(0.42, hash1(cell + 31.0));
		}
		c *= mix(vec3(1.0), vec3(0.40, 0.42, 0.52), tread) * (1.0 + 0.55 * rim);
		if (max(wet, drops) > 0.0) {       // dark, and where it still stands the sky lies in it
			float film = deep * step(0.60, vnoise(vec2(m.x * 2.4, m.y * 1.9 + 9.0)));
			c = mix(c * vec3(0.24, 0.27, 0.38), to_linear(vec3(0.62, 0.71, 0.90)), film * (0.34 + 0.08 * sin(clock * 1.7 + m.y * 3.0)));
		}
	}
	ALBEDO = c;
}
