shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Smoke, fire, sparks and light as cut-out pixels in a few flat tones. Solid, so the last pass shades their edges like everything else.
#include "res://world/scenic/common.gdshaderinc"
// 0 smoke, 1 star of blades, 2 streak, 3 arc of sound, 4 spark, 5 column of fire, 6 smoke rolling away from its foot,
// 7 tongue out of a muzzle, 8 claws snapping shut
uniform int kind = 0;
uniform float age = 0.0;              // 0 to 1
uniform float seed = 0.0;
uniform float low = 9.0;                    // of a star: how far down there is room, 1 is its own half
uniform vec2 size = vec2(1.0);        // metres
uniform vec3 lit : source_color = vec3(0.95, 0.90, 0.82);
uniform vec3 dim : source_color = vec3(0.55, 0.56, 0.68);
uniform float lean = 0.4067;
uniform float side = 1.0;             // of a ring of smoke: 1 the half before the fire, -1 the half behind it

const int BALLS = 24;

// A ball among others. Whichever is nearest at this pixel leaves its near side in best and its normal in n; next is the one behind it.
void ball(vec2 p, vec3 o, float wide, inout float best, inout float next, inout vec3 n, inout float which, float id) {
	vec2 d = p - o.xy;
	float in2 = wide * wide - dot(d, d);
	if (in2 <= 0.0) return;
	float z = o.z + sqrt(in2);
	if (z > best) { next = best; best = z; n = vec3(d, sqrt(in2)) / wide; which = id; } else next = max(next, z);
}

// Pushes a place about, so that nothing made of balls looks like balls.
vec2 bent(vec2 p, float fine, float by, float t) {
	return p + by * (vec2(vnoise(p * fine + vec2(seed, -t)), vnoise(p * fine + vec2(-t, seed + 7.0))) - 0.5) + by * 0.45 * (vec2(vnoise(p * fine * 2.7 + 3.0), vnoise(p * fine * 2.7 + 17.0)) - 0.5);
}

// Heat to one of six flat tones. a is how brightly it burns.
vec3 burning(float v, out float a) {
	a = v > 0.86 ? 1.5 : v > 0.62 ? 0.85 : v > 0.38 ? 0.45 : v > 0.18 ? 0.12 : 0.0;
	return v > 0.86 ? vec3(1.0, 0.965, 0.80) : v > 0.62 ? vec3(1.0, 0.80, 0.33) : v > 0.38 ? vec3(0.98, 0.50, 0.15) : v > 0.18 ? vec3(0.78, 0.22, 0.11) : v > -0.04 ? vec3(0.40, 0.09, 0.13) : vec3(0.17, 0.11, 0.18);
}

void fragment() {
	vec2 px = size * DENSITY;
	vec2 uv = (floor(UV * px) + 0.5) / px;
	vec2 p = uv * 2.0 - 1.0;
	p.y = -p.y;
	float r = length(p);
	float grain = bayer(floor(UV * px));
	vec3 c = lit;
	float hot = 0.0;
	float dull = 1.0;
	if (kind == 0) {
		dull = 0.86;
		float a = atan(p.y, p.x);
		float bumps = 0.62 + 0.30 * vnoise(vec2(a * 1.6 + seed * 7.0, seed * 3.0 + age * 0.8)) + 0.12 * vnoise(vec2(a * 4.3 + seed, age * 2.0));
		if (r > bumps) discard;
		float eaten = fbm(p * 2.2 + seed * 5.0 + vec2(0.0, age * 1.3));
		if (eaten < smoothstep(0.35, 1.0, age) * 0.86 + grain * 0.10) discard;
		float n = vnoise(p * 3.0 + seed * 9.0);
		float s = dot(p, vec2(0.62, 0.70)) * 0.9 + (n - 0.5) * 0.7 + 0.28 + age * 0.25;
		c = mix(dim, lit, clamp(floor(s * 3.0 + 1.2 + grain * 0.7) / 3.0, 0.0, 1.0));
	} else if (kind == 1) {               // blades fly out from the middle and leave it behind them
		float best = 0.0;
		for (int i = 0; i < 20; i++) {
			float h = hash1(vec2(float(i), seed)), h2 = hash1(vec2(float(i) + 40.0, seed));
			float a = 6.2832 * (float(i) + h * 0.9) / 20.0;
			vec2 way = vec2(cos(a), sin(a));
			float far = min(0.36 + 0.64 * h2 * h2, low / max(-way.y, 0.001));   // none runs into the ground
			float from = far * 0.90 * smoothstep(0.05, 1.0, age), to = far * min(1.0, 0.74 + 0.8 * age);
			float u = (dot(p, way) - from) / max(to - from, 0.001);
			if (u < 0.0 || u > 1.0) continue;
			float wide = (0.034 + 0.070 * h) * (1.0 - 0.75 * age) * (u < 0.30 ? 0.35 + 0.65 * u / 0.30 : (1.0 - u) / 0.70);
			best = max(best, 1.0 - abs(dot(p, vec2(-way.y, way.x))) / wide);
		}
		if (best <= 0.0) discard;
		c = best > 0.34 ? lit : dim;
		hot = (best > 0.34 ? 1.6 : 0.7) * (1.0 - age * 0.5);
	} else if (kind == 2) {
		if (abs(p.y) > min(uv.x * 1.15, 1.0 - smoothstep(0.93, 1.0, uv.x) * 0.7) * (1.0 - age * 0.5)) discard;
		c = uv.x > 0.62 && abs(p.y) < 0.55 ? vec3(1.0, 0.97, 0.84) : uv.x > 0.35 ? vec3(1.0, 0.78, 0.34) : vec3(0.95, 0.45, 0.16);
		hot = 1.7;
	} else if (kind == 3) {
		float d = length(vec2(p.x + 1.0, p.y * 1.15));
		float line = min(abs(d - 1.62), abs(d - 1.28) * 1.7);
		if (line > 0.085 || p.x < -0.4 || abs(p.y) > 0.86) discard;
		if (vnoise(vec2(p.y * 6.0 + seed, age * 9.0)) < 0.22 + age * 0.6) discard;
		c = d > 1.45 ? vec3(0.93, 1.0, 0.97) : vec3(0.56, 0.90, 0.93);
		hot = 1.0 * (1.0 - age);
	} else if (kind == 5) {               // a stem that twists upwards and a head of balls rolling over
		vec2 q = vec2((uv.x - 0.5) * size.x, (1.0 - uv.y) * size.y) / size.x * 1.15;
		float t = age;
		q.x += 0.16 * t * t * q.y;
		float high = 0.24 + 0.62 * (1.0 - exp(-t * 7.5));
		float wide = 0.13 + 0.17 * (1.0 - exp(-t * 9.0)) + 0.05 * t;
		vec2 mid = q - vec2(0.0, high);
		float turn = (0.15 + 0.95 * t) * smoothstep(0.30, 1.10, length(mid / vec2(1.15, 0.85)) / wide) * -clamp(mid.x / wide * 2.2 + 0.25 * sin(seed * 5.0), -1.0, 1.0) * 0.72;
		vec2 curled = vec2(0.0, high) + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * mid;
		vec2 b = bent(curled - vec2(0.0, t * 0.15), 9.0, 0.060, t * 2.0) + vec2(0.0, t * 0.15);
		float best = -9.0, next = -9.0, which = 0.0;
		vec3 n = vec3(0.0);
		for (int i = 0; i < BALLS; i++) {
			float h = hash1(vec2(float(i), seed + 2.0)), h2 = hash1(vec2(float(i) + 60.0, seed));
			float a = float(i) * 2.399 + seed, out_by = sqrt((float(i) + 0.4) / float(BALLS));
			vec2 o = vec2(cos(a) * out_by * 1.10, sin(a) * out_by * 0.74 + 0.10 * (1.0 - out_by)) * wide;
			o += vec2(sin(t * 7.0 + h * 6.3), cos(t * 6.0 + h * 6.3)) * 0.024;
			o.y += high;
			float broad = wide * mix(0.50, 0.17, out_by * h2 * h2 + 0.35 * out_by), eaten = smoothstep(0.0, 1.0, (t - 0.36 - 0.26 * h) / 0.36);
			if (eaten > 0.0) {                                                              // the same sickles as in the smoke, opened from below
				float from = -1.6 + (h2 - 0.5) * 2.6;
				if (length(b - o - vec2(cos(from), sin(from)) * broad * mix(1.5, 0.28, eaten)) < broad * mix(0.45, 1.30, eaten)) continue;
			}
			ball(b, vec3(o, (1.0 - out_by) * 0.13 + (h - 0.5) * 0.08 - (o.y - high) * 0.45), broad, best, next, n, which, float(i));
		}
		float v;
		bool head = best > -8.0;
		if (head) {
			v = 0.58 * dot(n, normalize(vec3(0.50, 0.62, 0.60))) + 0.44 + 0.20 * smoothstep(0.55, 0.92, n.z);
			v += (hash1(vec2(which, seed)) - 0.5) * 0.14;
			float lick = fract(length(n.xy) * 2.1 - atan(n.y, n.x) * 0.55 + which * 0.37 + 0.35 * vnoise(q * 15.0 + which));
			v -= (0.10 + 0.16 * smoothstep(0.1, 0.5, t)) * step(0.60, lick) * smoothstep(0.30, 0.55, length(n.xy));      // tongues that curl round each ball
			v -= 0.26 * smoothstep(0.045, 0.0, best - next) * step(-8.0, next);                                          // dark in the folds
			v += 0.24 - t * 1.12 - 0.30 * smoothstep(0.0, -wide, q.y - high);
		} else {                           // the twist: bands climb round the stem
			float half_wide = mix(0.20, 0.105, smoothstep(0.0, 0.30, q.y)) * smoothstep(0.0, 0.10, t) + 0.10 * smoothstep(high - wide * 1.4, high - wide * 0.3, q.y);
			half_wide *= 1.0 + 0.16 * sin(q.y * 26.0 - t * 30.0 + sign(q.x) * 0.8);
			float x = bent(q, 9.0, 0.055, t * 2.0).x;
			if (q.y > high || abs(x) > half_wide) discard;
			float round_it = asin(clamp(x / half_wide, -1.0, 1.0));
			float band = fract(q.y * 4.2 - round_it * 0.62 - t * 3.4 + 0.25 * vnoise(q * 9.0 + seed));
			float thin = fract(q.y * 12.6 - round_it * 1.86 - t * 10.2 + 0.5 * vnoise(q * 9.0 + seed));
			v = 0.94 - abs(band - 0.42) * 1.15 - 0.16 * step(0.62, thin) - 0.30 * abs(x / half_wide) + 0.16 * x / half_wide - t * 1.10 + 0.08;
		}
		if (!head) {
			float torn = fbm(vec2(q.x * 7.0, q.y * 6.0 - t * 4.5) + seed * 3.0), gone = smoothstep(0.34, 0.66, t + (0.30 - q.y) * 0.24);
			if (torn < gone * 0.86) discard;
			v -= 0.42 * (1.0 - smoothstep(0.0, 0.10, torn - gone * 0.86)) * step(0.02, gone);
		}
		c = burning(v + (grain - 0.5) * 0.07, hot);
	} else if (kind == 6) {               // dark balls run out over the ground, and the light eats each of them down to a sickle
		vec2 q = vec2(p.x * 0.5, p.y * 0.5 * size.y / size.x);
		float run = 0.08 + 0.25 * (1.0 - exp(-age * 4.5));
		vec2 b = bent(q, 14.0, 0.022, age);
		float best = -9.0, next = -9.0, which = 0.0;
		vec3 n = vec3(0.0);
		for (int i = 0; i < BALLS; i++) {
			float h = hash1(vec2(float(i), seed + 5.0)), h2 = hash1(vec2(float(i) + 20.0, seed));
			float a = 3.1416 * (float(i) + 0.2 + 0.6 * h) / float(BALLS);
			vec2 o = vec2(cos(a) * run * (0.55 + 0.65 * h2), -side * sin(a) * run * lean * (0.4 + 0.7 * h2) + (0.02 + 0.20 * age) * h);
			float wide = (0.024 + 0.050 * fract(h2 * 7.3)) * (0.60 + 0.80 * min(age * 4.0, 1.0));
			float eaten = smoothstep(0.0, 1.0, (age - 0.12 - 0.32 * h) / 0.40);          // each in its own time
			if (eaten > 0.0) {
				float from = 1.1 + (h2 - 0.5) * 2.4;                                      // from above, more or less
				vec2 bite = o + vec2(cos(from), sin(from)) * wide * mix(1.5, 0.28, eaten);
				if (length(b - bite) < wide * mix(0.45, 1.30, eaten)) continue;
			}
			ball(b, vec3(o, -o.y), wide, best, next, n, which, float(i));
		}
		if (best < -8.0) discard;
		float s = dot(n, normalize(vec3(0.55, 0.65, 0.5))) + (vnoise(q * 30.0) - 0.5) * 0.22 + (grain - 0.5) * 0.10 - 0.22 * smoothstep(0.010, 0.0, best - next) * step(-8.0, next);
		s += age * 0.30;
		c = s > 0.92 ? mix(lit, vec3(0.80, 0.70, 0.70), 0.45) : s > 0.58 ? lit : s > 0.12 ? mix(dim, lit, 0.45) : dim;
		float fire = dot(n, normalize(vec3(-q.x * 6.0, 0.8, 0.1))) - age * 2.6;   // the fire lights the side that is turned to it
		if (fire > 0.42) { c = vec3(0.98, 0.50, 0.15); hot = 0.4; } else if (fire > 0.16) { c = vec3(0.72, 0.21, 0.13); hot = 0.1; }
	} else if (kind == 7) {               // out of the barrel to the right
		float x = uv.x;
		float from = smoothstep(0.30, 1.0, age) * 0.72 + 0.10 * smoothstep(0.25, 0.5, age) * (vnoise(vec2(p.y * 7.0, seed)) - 0.2);
		float shape = pow(max(sin(3.1416 * pow(x, 0.62)), 0.0), 0.75) * (0.80 + 0.42 * (vnoise(vec2(x * 11.0 + seed * 3.0, sign(p.y) * 2.0 + floor(age * 5.0))) - 0.4));
		shape *= 1.0 - 0.45 * age;
		if (x < from || shape <= 0.0) discard;
		float d = abs(p.y) / shape;
		if (d > 1.0) discard;
		float torn = vnoise(vec2(x * 13.0 - age * 9.0, p.y * 3.0) + seed);
		if (torn < smoothstep(0.35, 1.0, age) * 0.95) discard;
		c = burning(1.42 - d * 0.85 - age * 1.05 - x * 0.18 + (torn - 0.5) * 0.30, hot);
	} else if (kind == 8) {               // two crescents that meet
		float open = 1.0 - min(age * 3.0, 1.0);
		float best = -1.0;
		for (float s = -1.0; s < 1.5; s += 2.0) {
			float a = -s * open * 0.85;
			vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (p + vec2(0.85, 0.0)) - vec2(0.85, 0.0);
			if (s * q.y > -0.04) best = max(best, min(0.90 - length(q * vec2(1.0, 1.25)), length((q - vec2(-0.06, -s * 0.30)) * vec2(1.0, 1.25)) - 0.96));
		}
		if (best <= 0.0 || p.x < age * 2.4 - 1.5) discard;
		c = best > 0.045 ? lit : dim;
		hot = best > 0.045 ? 1.3 : 0.6;
	} else {
		if (abs(p.x) + abs(p.y) > 1.0) discard;
		c = mix(lit, dim, age);
		hot = 1.8 * (1.0 - age);
	}
	ALBEDO = to_linear(c) * dull * (1.0 + hot);
}
