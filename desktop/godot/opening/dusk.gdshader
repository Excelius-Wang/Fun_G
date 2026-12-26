shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Last pass over the sea wall at dusk and over the title: contact shade, lit rims, grains in the wind, and the dust when it comes over the wall.
#include "res://world/scenic/common.gdshaderinc"
#include "res://world/scenic/edges.gdshaderinc"
#include "air.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D soft : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 look = vec2(0.0);
uniform vec3 ember : source_color = vec3(1.0, 0.62, 0.30);
uniform float over = -99.0;                // toe of the dust that comes over the wall
uniform vec4 second = vec4(99.0, 1.2, 0.05, 0.85);      // the dust that has come nearer: its tip, how far under the horizon it stands there, how slantwise, how bright. wall.gd, _walls()
uniform vec4 first = vec4(99.0, 0.3, 0.05, 1.0);        // the same of the wall behind them, see shore.gdshader
uniform vec4 third = vec4(99.0, 1.8, 0.05, 0.72);       // and what is close by
uniform float hor = 4.95;
uniform float wall_z = -2.9;               // what stands behind this is swallowed first
uniform float grains = 0.0;
uniform bool mirrored = false;             // the dust comes from the right and the sun from the left
uniform vec4 lamp = vec4(0.0);             // a flame: place in metres of the picture, size, strength
uniform vec4 moon = vec4(0.0);             // in the title: where it stands, from the middle and over the line the eye is level with, how long the lens is, 1 = there
uniform vec3 eye = vec3(2.82, 0.16, 36.2);  // metres up, how far that line is over the horizon, metres to the wall
uniform vec4 car = vec4(0.0);              // the truck: metres aside and away, where it is heading, 1 = there
uniform vec4 posts[8];                     // metres aside and away, how high, 1 = there

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

// Light in even steps to the eye, not in even amounts: in the dark the first step would be a ring of dots
float steps(float v, float dither) {
	float s = floor(sqrt(max(v, 0.0)) * 30.0 + 0.5 + dither) / 30.0;
	return s * s;
}

// What of a colour is brighter than this. All three together, or only the red would be left of an orange
vec3 above(vec3 c, float least) {
	float m = max(c.r, max(c.g, c.b));
	return c * max(m - least, 0.0) / max(m, 0.001);
}

// Dust that rolls through the light of a flame, o metres from it. Either half has its light from the middle
float round_flame(vec2 o) {
	vec2 a = dust(dust_mid, MID, o + vec2(5.2, 2.1), 1.0), b = dust(dust_mid, MID, vec2(13.9 - o.x, o.y + 2.3), 0.9);
	return mix(mix(0.30, b.x, b.y), mix(0.30, a.x, a.y), smoothstep(-0.5, 0.5, o.x + 0.8 * (vnoise(o * 2.0 + 7.0) - 0.5)));
}

bool box(vec3 o, vec3 w, vec3 low, vec3 high) {
	vec3 a = (low - o) / w, b = (high - o) / w, n = min(a, b), f = max(a, b);
	return max(max(n.x, n.y), max(n.z, 0.0)) < min(f.x, min(f.y, f.z));
}

// What stands between a spot on the salt and the moon. The town is asked for its outline as one sees it, the rest is worked out in metres
float shaded(vec2 p, mat4 inv, mat4 view, vec2 size) {
	float d = hor + eye.y - p.y, wall = eye.x * moon.z / eye.z;
	if (d > wall) {
		vec2 q = vec2(moon.x + (p.x - look.x - moon.x) * wall / d, hor + eye.y - wall + moon.y * (1.0 - wall / d));
		vec2 uv = (q - vec2(0.0, look.y)) * vec2(1.0, -1.0) * DENSITY / size + 0.5;
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0) {
			vec4 v = inv * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
			float z = (view * vec4(v.xyz / v.w, 1.0)).z;
			if (z < -8.4 && z > -60.0) return 1.0;
		}
	}
	vec2 m = vec2((p.x - look.x) * eye.x / d, moon.z * eye.x / d);
	vec3 way = vec3(moon.x, moon.y, moon.z) / moon.z;      // for every metre away: so much aside, so much up
	for (int i = 0; i < 8; i++) {
		if (posts[i].w < 0.5) break;
		float t = posts[i].y - m.y;
		if (t > -0.05 && t * way.y < posts[i].z && abs(m.x + t * way.x - posts[i].x) < 0.055 + 0.004 * m.y) return 1.0;
	}
	if (car.w > 0.5) {                     // the truck: its frame and wheels, the cab, the bonnet, and the barrel of the tank
		mat2 turn = mat2(vec2(cos(car.z), sin(car.z)), vec2(-sin(car.z), cos(car.z)));
		vec3 o = vec3(turn * (m - car.xy), 0.0).xzy, w = vec3(turn * way.xz, way.y).xzy;
		if (box(o, w, vec3(-1.1, 0.0, -2.7), vec3(1.1, 0.95, 2.6)) || box(o, w, vec3(-0.97, 0.7, 0.0), vec3(0.97, 2.2, 1.05)) || box(o, w, vec3(-0.70, 0.7, 1.0), vec3(0.70, 1.55, 2.5))) return 1.0;
		vec2 e = vec2(1.16, 0.90), c = (o.xy - vec2(0.0, 1.70)) / e, r = w.xy / e;
		float a = dot(r, r), b = dot(c, r), q = b * b - a * (dot(c, c) - 1.0);
		if (q > 0.0) {
			float t = -b / a, z = o.z + w.z * t, half_ = sqrt(q) / a;
			if (t > 0.0 && z + w.z * half_ > -2.66 && z - w.z * half_ < -0.05) return 1.0;
		}
	}
	return 0.0;
}

// Under the truck there is hardly any light at all, and none where a wheel stands: without that it would float, above all in the shade of the town
float under_it(vec2 p) {
	float d = hor + eye.y - p.y;
	vec2 m = vec2((p.x - look.x) * eye.x / d, moon.z * eye.x / d) - car.xy;
	m = mat2(vec2(cos(car.z), sin(car.z)), vec2(-sin(car.z), cos(car.z))) * m;
	float dark = 0.62 * smoothstep(1.45, 0.80, abs(m.x)) * smoothstep(2.75, 1.75, abs(m.y));
	for (int i = 0; i < 4; i++) {
		vec2 o = (m - vec2(i < 2 ? 0.92 : -0.92, i % 2 == 0 ? 1.62 : -1.42)) / vec2(0.44, 0.62);
		dark = max(dark, 0.86 * smoothstep(1.25, 0.45, length(o)));
	}
	return floor(dark * 5.0 + 0.5) / 5.0 * car.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 e = 1.0 / VIEWPORT_SIZE;
	float dither = bayer(FRAGCOORD.xy);
	vec3 ink = textureLod(scene, uv, 0.0).rgb;
	float d = away(uv, INV_PROJECTION_MATRIX);
	vec4 v4 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v4.xyz / v4.w, 1.0)).xyz;
	vec2 p = look + (uv - 0.5) * vec2(1.0, -1.0) * VIEWPORT_SIZE / DENSITY;
	bool open_air = d > 90.0;
	if (!open_air) {
		if (w.z > -6.4 || moon.w > 0.0) ink = edges(ink, uv, e, INV_PROJECTION_MATRIX, d, FRAGCOORD.xy, ember, !mirrored);      // a thin thing far out would be nothing but its own outline
		ink *= mix(vec3(1.0), vec3(0.60, 0.55, 0.66), smoothstep(1.4, 4.6, w.z));      // near things fall into evening
	}
	if (moon.w > 0.0 && open_air && p.y < hor) ink *= mix(vec3(1.0), vec3(0.42, 0.46, 0.62), shaded(p, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, VIEWPORT_SIZE)) * (1.0 - under_it(p));
	// Out there the depth of a thing says how far below the horizon it stands (wall.gd, _out_there): the dust takes what is behind its foot
	float stood = open_air ? -1.0 : w.z < -5.0 ? 10.2 + w.z : 99.0;
	bool ground = open_air && p.y < hor - stands(FAR, p.x - look.x - first.x, first.y, first.z);      // only that lies in the shade, not the dust behind it
	if (first.x < 90.0) for (int i = 0; i < 2; i++) {      // what has come nearer than the wall in shore.gdshader, and what is close by
		vec4 kind = i == 0 ? MID : LOW;
		vec4 way = i == 0 ? second : third;      // its tip, how far under the horizon it stands there, how slantwise, how bright
		float behind = p.x - way.x, foot = floor(stands(kind, behind, way.y, way.z) * DENSITY + 0.5) / DENSITY, under = hor - foot - p.y;
		if (stood > foot || behind < -6.5) continue;
		float x = p.x - look.x;
		if (ground) ink *= in_its_shade(under, behind);
		vec2 b = i == 0 ? dust(dust_mid, kind, vec2(behind, -under), 1.0) : dust(dust_low, kind, vec2(behind, -under), 1.15);
		ink = mix(ink, airy(dust_ink(b.x * way.w, x, i == 0 ? 0.7 : 0.5), i == 0 ? 0.08 : 0.0, exp(-abs(x + 8.7) * 0.085)), b.y * over_ground(p, under, 0.7 * fold(kind, behind)));
		ground = ground && (under > 0.0 || b.y < 0.5);
		if (open_air) ink = mix(ink, dust_ink(0.54 * way.w, x, 0.6), skirts(p, -under, behind, 0.7 * fold(kind, behind)));
		if (under > 0.0 && ground) ink = mix(ink, dust_ink(0.58 * way.w, x, 0.6), 0.66 * whipped(p, under, behind));
	}
	vec2 veil = vec2(0.0);                  // of the dust before the lamp: how bright, how thick
	if (over > -90.0) {
		if (open_air) {                        // right behind the wall
			vec2 b = dust(dust_far, FAR, vec2(p.x + over + 4.0, p.y - look.y + 7.5), 1.3);
			ink = mix(ink, dust_ink(b.x * 0.80, p.x - look.x, 0.25), b.y);
		}
		// On this side of it the air itself turns thick, from the right to the left, and has no front one could point at: a bank that ran out over the stones would be the wash of a wave.
		// Whoever stands in it pales as a whole, or they would be cut to pieces
		float in_it = p.x + over;
		float puff = 0.56 * vnoise(vec2(p.x * 0.38 + clock * 0.50, p.y * 0.50 - clock * 0.10)) + 0.30 * vnoise(vec2(p.x * 0.95 + clock * 1.1, p.y * 1.15 + 4.0)) + (open_air ? 0.14 * vnoise(vec2(p.x * 2.4 + clock * 2.2, p.y * 2.8 + 9.0)) : 0.07);
		float murk = smoothstep(0.0, 1.0, (in_it - 0.4) / 8.0 + 1.10 * (puff - 0.5));
		murk = floor(murk * 10.0 + 0.5 + 0.8 * (grain(p * DENSITY, 1.4) - 0.5)) / 10.0;
		// Heads in it as well, but faint ones: everything in here has the same light from all sides
		vec2 q = vec2(p.x * 0.30 + clock * 0.42, p.y * 0.42 - clock * 0.06);
		float w0 = vnoise(q + 3.0), w1 = abs(2.0 * vnoise(q * 1.9 + 1.4 * w0 + vec2(clock * 0.20, 7.0)) - 1.0), w2 = abs(2.0 * vnoise(q * 4.3 + 1.6 * w1 + vec2(clock * 0.45, 1.0)) - 1.0);
		float tone = 0.40 + 0.30 * w0 + 0.20 * w1 + 0.10 * w2;
		tone *= mix(1.0, 0.56, smoothstep(1.5, 14.0, in_it));      // what light is left comes from where the sun went down. The deeper in, the darker, and the lamp stands out
		tone = floor(tone * 14.0 + 0.5 + 0.7 * (grain(p * DENSITY, 1.4) - 0.5)) / 14.0;
		ink = mix(min(ink, vec3(mix(3.0, 0.16, murk))), dust_ink(tone * 0.80, p.x - look.x, 0.15), murk);      // the storm itself stands before the last light: what is on this side of it is dark
		veil = vec2(tone, murk);
	}
	// Grains, more of them and lower down as the wind gets up
	float drift = blown * 0.9 + clock * 2.2;
	vec2 fly = vec2(p.x + drift * 3.0, p.y - 0.10 * p.x + 0.4 * vnoise(vec2(p.x * 0.6 + drift, 3.0)));
	float near_dust = max(smoothstep(hor + 1.6, hor - 1.0, p.y), 0.35 * gloom);              // it flies low, not in the sky
	float lit = lamp.w > 0.0 ? min(1.0, 1.3 * lamp.w * exp(-length(p - lamp.xy) * 0.8 / lamp.z)) : 0.0;
	float seen = max(lit, smoothstep(0.008, 0.075, dot(ink, vec3(0.3, 0.5, 0.2))));       // one sees them where there is light. In the dark heaps they would be stars
	vec3 grit = mix(mix(vec3(1.0, 0.82, 0.60), vec3(0.64, 0.52, 0.40), gloom), vec3(1.0, 0.78, 0.44), lit);
	for (int i = 0; i < 3; i++) {           // specks far off, grains, and a few close by that are only a streak
		float k = float(i);
		float r = hash1(floor((fly + vec2(drift * 1.3 * k, 0.37 * k)) * vec2(k < 0.5 ? 24.0 : k < 1.5 ? 16.0 : 9.0, DENSITY)) + 31.0 * k);
		float grain = step(1.0 - grains * near_dust * (0.0020 - 0.0005 * k), r)      /* each a short stroke along the wind: a single dot looks like dirt on the picture */;
		ink = mix(ink, to_linear(grit), grain * seen * mix(0.18, 0.46, fract(r * 9973.0)));
	}
	vec3 glow = vec3(0.0);                 // light in the air. It fills what is dark; what is bright already keeps its colour
	if (lamp.w > 0.0) {
		vec2 o = p - lamp.xy;
		float r = length(o);
		float flick = 1.0 + 0.05 * sin(clock * 9.0) + 0.05 * sin(clock * 14.3 + 1.0);
		float halo = 0.34 * exp(-r * 1.9 / lamp.z) + 0.11 * exp(-r * 0.75 / lamp.z);
		halo *= mix(1.0, 0.55 + 1.9 * veil.x, veil.y);      // in the dust the heads catch it and the hollows stay dark
		if (veil.y > 0.0 && r < 5.0) halo *= mix(1.0, 0.22 + 1.75 * round_flame(o), veil.y * smoothstep(0.10, 0.55, r) * smoothstep(-2.1, -1.2, o.y));
		glow += to_linear(vec3(1.0, 0.64, 0.28)) * steps(halo - 0.004, dither) * lamp.w * flick;
	}
	// What is very bright runs over a little into what lies next to it
	glow += (above(textureLod(soft, uv, 3.0).rgb, 0.62) * 0.16 + above(textureLod(soft, uv, 5.0).rgb, 0.50) * 0.20 + above(textureLod(soft, uv, 6.5).rgb, 0.42) * 0.16) * vec3(1.0, 0.86, 0.66);
	ink += glow * (1.0 - 0.9 * clamp(max(ink.r, max(ink.g, ink.b)), 0.0, 1.0));
	// However thick it gets, the flame itself can be seen
	if (lamp.w > 0.0) ink = mix(ink, to_linear(vec3(1.0, 0.93, 0.66)) * 1.5, veil.y * clamp(lamp.w, 0.0, 1.0) * step(length((p - lamp.xy) * vec2(1.35, 0.95)), 0.062));
	ink = pow(max(ink, vec3(0.0)) / 0.20, vec3(1.12)) * 0.20;
	ink = ink * (1.0 + ink * 0.10) / (1.0 + ink * 0.42) * 1.22;
	float y = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = max(mix(vec3(y), ink, 1.04), vec3(0.0)) + vec3(0.0035, 0.0025, 0.0075);
	vec2 c = (uv - 0.5) * vec2(1.0, 0.92);
	ink *= 1.0 - 0.36 * smoothstep(0.30, 0.76, length(c));
	ALBEDO = ink;
}
