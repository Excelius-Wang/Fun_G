shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// What one sees over the sea wall at dusk. The sky, its clouds, the far shore with all that stands on it and the salt are painted by studies/opening/art, each on its own
// sheet so that they pass one another when the camera moves; the dust comes over all of it from the right.
#include "res://world/scenic/common.gdshaderinc"
#include "air.gdshaderinc"
uniform sampler2D sky_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D cloud_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D shore_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D salt_tex : source_color, filter_nearest, repeat_disable;
uniform vec2 look = vec2(0.0);
uniform vec2 home = vec2(0.0);
uniform float hor = 4.95;                  // height of the horizon in the picture
uniform vec4 first = vec4(99.0, 0.3, 0.05, 1.0);        // the wall of dust: its tip, how far under the horizon it stands there, how much lower with every metre behind it. wall.gd, _walls()
uniform vec2 sun_at = vec2(-8.7, 0.95);
uniform vec4 birds[11];                    // place, wing beat, size
const float SHORE_FOOT = 40.0;             // rows of the far shore that lie below the horizon

// A sheet whose middle column is the middle of the picture. row counts down from its top
vec4 sheet(sampler2D tex, float x, float row) {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 q = floor(vec2(x * DENSITY + size.x * 0.5, row));
	if (q.y < 0.0 || q.y >= size.y) return vec4(0.0);
	return texelFetch(tex, ivec2(vec2(clamp(q.x, 0.0, size.x - 1.0), q.y)), 0);
}

float snap(float v) { return floor(v * DENSITY) / DENSITY; }

void fragment() {
	vec2 g = vec2(1.0 / DENSITY);
	vec2 move = look - home;
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * (VIEWPORT_SIZE / DENSITY) * 1.02 + home + vec2(0.0, move.y);
	p = (floor(p / g) + 0.5) * g;
	float x = p.x - home.x, up = p.y - hor, drop = -up;
	float dither = bayer(FRAGCOORD.xy);
	vec3 c;
	if (up >= 0.0) {
		float rows = float(textureSize(sky_tex, 0).y);
		c = sheet(sky_tex, x + snap(move.x * 0.02), rows - up * DENSITY).rgb;
		vec4 k = sheet(cloud_tex, x + snap(move.x * 0.035) + snap(clock * 0.022), rows - up * DENSITY);
		c = mix(c, k.rgb, k.a);
	} else {
		float slide = clamp(0.05 + 0.62 * drop / 4.0, 0.0, 1.0);
		float sx = x + snap(move.x * slide);
		vec4 crust = sheet(salt_tex, sx, drop * DENSITY);
		c = crust.rgb * mix(vec3(1.0), vec3(0.33, 0.30, 0.50), (1.0 - crust.a) * (1.0 - gloom));      // alpha: where no sun gets to
		// Crystals: now this one catches the sun, now that
		float road = exp(-pow((x - sun_at.x) / (1.5 + 0.8 * drop), 2.0)) * exp(-drop * 0.30);
		vec2 cell = floor(vec2(sx, p.y) / g);
		float wink = step(0.993, hash1(cell + floor(clock * 5.0 + 9.0 * hash1(cell + 3.0)) * 17.0));
		c += to_linear(vec3(1.0, 0.88, 0.62)) * wink * road * 0.55 * smoothstep(0.9, 1.8, drop);      // only close by: far off they would glitter like the sea
		// Loose salt on the run: a low veil that snakes over the ground. Nothing hard-edged and nothing white in it, or it reads as light on water
		float z = 5.2 / (drop + 0.16);
		vec2 w = vec2(sx * z * 0.26 + blown * 0.30, z * 1.87);
		float gust = wind(vec2(x * (1.0 + 0.12 * z), -7.0 - z));
		float deep = log(z) * 3.4;             // so that a strand is as many rows high far off as it is close by
		float strand = abs(vnoise(vec2(w.x * 0.22 + 0.5 * vnoise(vec2(w.x * 0.8, deep * 1.3)), deep + 0.35 * vnoise(vec2(w.x * 0.6, 3.0)))) - 0.5) / (0.020 + 0.040 * vnoise(vec2(w.x * 1.7, deep * 2.0)));
		float torn = smoothstep(0.56, 0.70, vnoise(vec2(w.x * 0.28 + 7.0, deep * 0.8)) + 0.16 * vnoise(vec2(w.x * 2.6, deep * 4.0)) - 0.08);
		float run = (1.0 - smoothstep(0.2, 1.1, strand)) * torn * smoothstep(0.12, 0.45, gust) * smoothstep(0.45, 1.05, drop);
		c = mix(c, to_linear(vec3(0.90, 0.75, 0.67)), 0.26 * step(0.30 + 0.42 * (dither + 0.5), run));      // grains, not a film: a band with straight edges would be shallow water
	}
	float behind = x - first.x + home.x - snap(move.x * 0.10);
	vec4 f = sheet(shore_tex, x + snap(move.x * 0.05), 200.0 - SHORE_FOOT - up * DENSITY);
	c = mix(c, f.rgb, f.a);
	float ball = exp(-pow(length(vec2(x, up) - sun_at) / 1.3, 2.0)) * step(0.0, up);      // the sun goes red behind it, not grey
	c *= mix(vec3(1.0), mix(vec3(0.34, 0.31, 0.44), vec3(0.98, 0.46, 0.25), ball), gloom * (up < 0.0 ? 1.0 - 0.42 * day : 1.0 - 0.16 * day));
	// The storm. Fine dust hangs in the air over its crest and before its tip; it stands in its own shade, and is warmer the nearer to the sun
	float sunward = exp(-abs(x - sun_at.x) * 0.085);
	float crest = ridge(FAR, behind);
	float hangs = 0.64 * exp(-max(up - crest, 0.0) / (0.8 + 2.0 * vnoise(vec2(x * 0.40 + clock * 0.12, 4.0)))) * smoothstep(-4.8, 2.0, behind) * step(0.0, up);      // in the sky only: over the ground it would hide the cracks, and a smooth lake bed is water
	c = airy(c, floor(hangs * 14.0 + 0.5 + dither) / 14.0, sunward);
	float foot = floor(stands(FAR, behind, first.y, first.z) * DENSITY + 0.5) / DENSITY, under = drop - foot;
	if (up < 0.0) c *= in_its_shade(under, behind);
	vec2 d = dust_seen(dust_far, FAR, vec2(behind, up + foot), 0.85, mix(NEAR_BY, 0.80, smoothstep(-1.5, 6.0, first.x)));
	vec3 ink = airy(dust_ink(d.x, x, 0.9), 0.15 + 0.12 * exp(-max(behind, 0.0) / 4.0) + 0.30 * smoothstep(-1.5, 6.0, first.x), sunward);      // the air between: a great deal of it while the wall is still far off
	c = mix(c, ink, d.y * over_ground(p, under, 0.4 * fold(FAR, behind)));
	c = mix(c, airy(dust_ink(0.56, x, 0.9), 0.24, sunward), skirts(p, -under, behind, 0.8 * fold(FAR, behind)));
	if (up < 0.0 && under > 0.0) c = mix(c, airy(dust_ink(0.60, x, 0.9), 0.22, sunward), 0.62 * whipped(p, under, behind));
	for (int i = 0; i < 11; i++) {
		vec4 b = birds[i];
		if (b.w <= 0.0) continue;
		vec2 o = (vec2(x, p.y) - b.xy) * DENSITY;
		float a = abs(o.x) / b.w, elbow = 0.42 * (0.42 + 0.62 * b.z);      // up to the elbow, and from there the tip hangs back
		float wing = b.w * (a < 0.42 ? a * elbow / 0.42 : elbow + (a - 0.42) * (0.55 * b.z - 0.62));
		bool body = abs(o.x - 0.5) < 1.6 && abs(o.y + 0.4) < 0.9;
		if (body || (a < 1.0 && abs(o.y - wing) < mix(0.95, 0.45, a))) c = to_linear(vec3(0.20, 0.16, 0.24));
	}
	ALBEDO = c;
}
