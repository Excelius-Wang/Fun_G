shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Last pass over the flat. The air is full of salt: whatever burns lights the air first and the ground second.
// studies/opening/art/billow.cpp has worked out the dust, lit from each side in turn. Here the sides are mixed by where the lamps stand, and so it glows from inside.
#include "res://world/scenic/common.gdshaderinc"
#include "res://world/scenic/edges.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D billow_a : filter_linear, repeat_enable;         // light from the right, from the left, from above
uniform sampler2D billow_b : filter_linear, repeat_enable;         // from below, from us, how thick
uniform sampler2D strokes : filter_nearest, repeat_enable;         // even numbers in short strokes along the wind, as on the sea wall
uniform vec2 look = vec2(0.0);
uniform float thick = 1.0;                 // 1 one sees the hand before one's face, 0 a clear night
uniform float late = 1.0;                  // 0 the last of the evening, 1 night
uniform vec4 lee = vec4(0.0);              // where the tug keeps the wind off: from x to x, z, how much
uniform vec4 lantern = vec4(0.0);          // carried or standing somewhere: x, z, reach, strength
uniform vec4 crab_lamp = vec4(0.0);        // the same for the lamp that walks. Below 0: a bulb behind panes, what it hangs in throws no shadow
uniform vec4 cloak = vec4(0.0);            // what carries that lamp stays in the dust: how much, how many legs, how far they have walked
uniform vec4 beams[6];                     // lamps of a car: x, z, heading, strength (below 0 the cold white ones)
uniform vec4 far[2];                       // lamps far away: place on the picture, size, strength
uniform vec4 pane = vec4(0.0);             // the round window it shines through: place, size, strength
uniform vec4 flash = vec4(0.0);            // a gun: place, how wide it lights the dust, strength
uniform float close = 0.0;                 // how near the big crab is
uniform float eyes = 0.0;                  // 1 they are used to the dark
uniform vec4 wake = vec4(0.0);             // what the wheels of the white cars throw up: from x, to x, their lane, strength
uniform vec2 slant = vec2(0.0);            // their lane passes that x, and falls away so much for each metre to the right of it
uniform float hush = 0.0;                  // the picture closes in while something is near
uniform float moon = 0.0;
uniform vec4 mine = vec4(0.0);             // whoever the player moves is never lost altogether: x, z, how far, 1

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

const vec3 WARM = vec3(1.0, 0.70, 0.38);
const vec3 HEAD = vec3(1.0, 0.925, 0.80);        // dimmed, a yellow light goes green in blue dust
const vec3 COLD = vec3(0.72, 0.90, 1.0);
const vec2 FIELD = vec2(26.947, 13.474);   // metres that one picture of dust covers

// Few tones, and as many of them in the dark as in the light: with even steps the dark would be full of specks
float steps(float v, float n, float dither) { n *= 1.35; float q = floor(sqrt(max(v, 0.0)) * n + 0.5 + dither * 0.9) / n; return q * q; }

struct Air { vec4 side; float front; float body; };      // side: how it looks lit from the right, the left, above, below

// The wind carries it by, and on the way every spot of it turns over. Before one has gone too far it starts afresh, while a second one, half a life behind, takes over
Air air(vec2 s, float size, float pace, vec2 from) {
	vec2 q = (s + vec2((blown * 0.55 + clock * 1.6) * pace, 0.0)) / size * vec2(0.68, 1.0) + from;      // the wind draws every head of dust out
	float turn = 5.0 * (vnoise(q * 0.27 + vec2(0.0, clock * 0.06)) - 0.5);
	vec2 v = vec2(-0.6, 0.35) + 1.1 * vec2(cos(turn), sin(turn));
	float at = clock * 0.17 * pace + 1.6 * vnoise(q * 0.21 + 5.0), a = fract(at), b = fract(at + 0.5), w = smoothstep(0.12, 0.88, 1.0 - abs(2.0 * a - 1.0));
	vec2 x = (q - v * (a - 0.5)) / FIELD * vec2(1.0, -1.0), y = (q - v * (b - 0.5)) / FIELD * vec2(1.0, -1.0);
	vec3 e = mix(texture(billow_a, y).rgb, texture(billow_a, x).rgb, w), f = mix(texture(billow_b, y).rgb, texture(billow_b, x).rgb, w);
	float more = 1.0 / mix(1.0, sqrt(w * w + (1.0 - w) * (1.0 - w)), 0.7);      // two pictures over one another are flatter than one
	e = 0.5 + (e - 0.5) * more; f = 0.5 + (f - 0.5) * more;
	return Air(clamp(vec4(e, f.r), 0.0, 1.0), clamp(f.g, 0.0, 1.0), clamp(f.b, 0.0, 1.0));
}

// How much of a lamp that stands that way a spot of dust hands on to us
float lit(Air a, vec2 to) {
	float d = dot(to, to);
	vec2 w = to * to / max(d, 1e-4);
	return mix(w.x * (to.x > 0.0 ? a.side.x : a.side.y) + w.y * (to.y > 0.0 ? a.side.z : a.side.w), a.front, exp(-d * 0.6));
}

// What is left of the evening, or of the moon. The sun went down on the left: there it stays light longest, and behind him, where the lamp hangs, it is dark first
vec3 day(Air a, float left) {
	vec3 sky = mix(mix(mix(vec3(0.215, 0.200, 0.245), vec3(0.840, 0.700, 0.605), left), vec3(0.050, 0.055, 0.082), late), vec3(0.232, 0.245, 0.335), moon);
	vec3 west = mix(vec3(0.120, 0.082, 0.080), vec3(1.180, 0.800, 0.540), left) * (1.0 - late) * (1.0 - moon);
	return sky * (0.34 + 0.40 * a.front + 0.30 * a.side.z) + west * a.side.y * a.side.y;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 e = 1.0 / VIEWPORT_SIZE;
	float dither = bayer(FRAGCOORD.xy) * 0.5;      // a whole step of it lies over everything like a net
	vec3 ink = textureLod(scene, uv, 0.0).rgb;
	float d = away(uv, INV_PROJECTION_MATRIX);
	mat4 out_ = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX;
	vec3 w = (out_ * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0)).xyz;
	ink = edges(ink, uv, e, INV_PROJECTION_MATRIX, d, FRAGCOORD.xy, vec3(0.75, 0.70, 0.80) * 0.6, false);
	vec2 s = look + (uv - 0.5) * vec2(1.0, -1.0) * VIEWPORT_SIZE / DENSITY;    // metres on the picture
	vec2 spot = floor(s * DENSITY);
	vec2 g = vec2(s.x, (0.45 - s.y) / 0.6157);                                 // the ground there, at the height of a knee
	float grain = texelFetch(strokes, ivec2(mod(spot + vec2(floor(clock * DENSITY * 2.4), 0.0), 256.0)), 0).r - 0.5;
	float left = smoothstep(1.02, 0.04, uv.x);
	Air a = air(s, 1.0, 1.0, vec2(0.0)), b = air(s, 1.75, 1.7, vec2(9.0, 5.0));
	float stands = smoothstep(0.03, 0.34, w.y);                                // what stands up shows a little through the dust, as a dark shape
	float ground = 1.0 - smoothstep(0.03, 0.16, w.y);
	float own = mine.w * exp(-pow(length((g - mine.xy) * vec2(1.0, 1.1)) / max(mine.z, 0.1), 4.0));
	float dark = max(eyes, 1.0 - clamp(lantern.w * 2.0, 0.0, 1.0)) * (1.0 - step(0.01, abs(beams[0].w)));      // no lamp of one's own
	float veil = thick * mix(0.14, 0.96, smoothstep(0.22, 0.80, a.body)), before = thick * 0.62 * smoothstep(0.35, 0.95, b.body);
	veil *= (1.0 - 0.86 * own) * mix(1.0, mix(0.30, 0.52, smoothstep(4.0, 10.0, length(w.xz - mine.xy)) * (1.0 - max(eyes, wake.w))) - 0.06 * max(eyes, min(pane.w, 1.0) * close), stands) * (1.0 - 0.42 * eyes);      // with one's own lamp out the flat comes up out of the dust
	before *= (1.0 - 0.94 * own) * (1.0 - 0.35 * eyes);
	float lane = wake.z - (s.x - slant.x) * slant.y;
	if (wake.w > 0.0) {                                                        // the white cars light the ground beside them, all along the column
		float beside = smoothstep(wake.x - 6.5, wake.x - 3.5, g.x) * (1.0 - smoothstep(wake.y - 1.0, wake.y + 2.5, g.x)) * exp(-pow((g.y - lane - 1.5) / 2.6, 4.0)) * wake.w;
		veil *= 1.0 - 0.78 * beside;
		before *= 1.0 - 0.85 * beside;
	}
	float ship = 0.0;
	if (lee.w > 0.0) {                                                         // close under her side the dust is thin
		vec2 h = mix(g, w.xz, stands);                                         // of what stands, where it stands and not what lies behind it
		float under = smoothstep(lee.x - 3.0, lee.x + 2.0, h.x) * (1.0 - smoothstep(lee.y - 1.0, lee.y + 3.5, h.x)) * exp(-pow((h.y - lee.z) / 4.2, 4.0)) * lee.w;
		ship = stands * step(lee.x - 1.6, w.x) * step(w.x, lee.y + 3.0) * step(lee.z - 4.4, w.z) * step(w.z, lee.z + 1.2) * step(0.25, w.y);
		under *= mix(0.55, 1.0 - 0.55 * smoothstep(3.2, 8.5, w.y), stands);      // her mast and funnel reach up into it again
		veil *= 1.0 - 0.80 * under;
		before *= 1.0 - 0.78 * under;
		ink *= mix(vec3(1.0), mix(vec3(1.95, 1.80, 1.62), vec3(1.30), moon), ship);      // what is left of the evening gets at her too
		ink *= mix(vec3(1.0), vec3(1.10, 1.00, 0.84), under * ground);         // thin as it is, it still warms what lies under it. Violet, cracked and pale would be ice
	}
	vec3 air_ = day(a, left), front = day(b, left) * 0.92;
	// Small lamps: a ball of lit dust. Inside it one sees, and what stands in the light throws its shadow through the dust
	vec3 shed = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec4 l = i == 0 ? lantern : crab_lamp;
		if (l.w == 0.0) continue;
		bool panes = l.w < 0.0;
		l.w = abs(l.w);
		vec2 at = vec2(l.x, (i == 0 ? 0.66 : 0.95) - l.y * 0.6157), to = at - s;
		float r = length(to) / max(l.z, 0.1), open = 1.0;
		vec2 there = (at - look) * vec2(1.0, -1.0) * DENSITY / VIEWPORT_SIZE + 0.5;
		if (r < 3.2 && !panes) for (int k = 0; k < 9; k++) {
			float t = (float(k) + 0.5 + grain) / 9.0;
			vec2 q = mix(uv, there, t);
			if (length((there - q) * VIEWPORT_SIZE) < 20.0) break;
			if ((out_ * vec4(q * 2.0 - 1.0, textureLod(depths, q, 0.0).r, 1.0)).y > 0.30) open -= 0.13;
		}
		vec3 col = mix(vec3(1.0, 0.70, 0.38), vec3(0.74, 0.32, 0.14), smoothstep(0.2, 2.2, r)) * (i == 0 ? 1.0 : 0.9);      // the farther it has come through the dust the redder it is
		float fall = (0.75 * exp(-r * r * 1.2) + 0.42 * exp(-r * 1.25)) * l.w * max(open, 0.25);
		air_ += col * fall * steps(0.06 + 0.94 * lit(a, to), 9.0, grain) * 1.45;
		front += col * fall * steps(lit(b, to), 9.0, grain) * 0.55;
		shed += col * fall;
		float clear_ = clamp(exp(-r * r * 1.15) * l.w, 0.0, 1.0);
		float bare = i == 1 ? 1.0 - cloak.x : 1.0;
		veil *= 1.0 - 0.74 * clear_ * bare;
		before *= 1.0 - 0.70 * clear_ * bare;
		if (i == 1 && cloak.x > 0.0) {                                         // it sits low on somebody's back: every leg below it throws a shadow as long as a mast
			vec2 o = (s - at + vec2(0.0, 0.55)) * vec2(1.0, 1.62);
			float far_ = length(o), way = atan(o.y, o.x), dark_ = 0.0;
			for (int k = 0; k < 6; k++) {
				float n = float(k), there_ = clamp(cloak.y - n, 0.0, 1.0);
				if (there_ <= 0.0) break;
				float side = mod(n, 2.0) < 0.5 ? -1.0 : 1.0;
				float to_ = -0.62 + side * (0.20 + 0.34 * floor(n * 0.5)) + 0.15 * sin(cloak.z * 2.0 + n * 2.4);      // down and towards him who comes
				float bend = 2.3 + 0.5 * hash1(vec2(n, 3.0));                       // straight from joint to joint, or they would be tentacles
				float knee = side * (0.40 * min(far_ / bend, 1.0) - 0.62 * clamp((far_ - bend) / 5.0, 0.0, 1.0));
				float off = abs(way - to_ - knee) * far_, wide = far_ < bend ? 0.17 + 0.07 * far_ : (0.17 + 0.07 * bend) * (1.0 - 0.88 * clamp((far_ - bend) / 5.0, 0.0, 1.0)) + 0.10 * step(far_, bend + 0.25);
				dark_ = max(dark_, smoothstep(wide * 1.25, wide * 0.75, off) * there_);
			}
			dark_ *= smoothstep(0.75, 1.3, far_) * smoothstep(9.5, 4.0, far_) * cloak.x;
			float pool = exp(-far_ * far_ / 26.0) * cloak.x * (1.0 - stands);      // the ground it lights, wide enough to see them on
			ink += (ink + 0.015) * to_linear(vec3(1.0, 0.80, 0.52)) * steps(pool * (1.0 - dark_), 9.0, grain) * 2.3;
			ink *= 1.0 - 0.66 * steps(dark_, 5.0, grain) * (1.0 - stands);
			air_ *= 1.0 - 0.60 * steps(dark_, 5.0, grain);
			shed *= 1.0 - 0.6 * dark_;
			vec2 c_ = s - at - vec2(-0.1, 0.25);
			float near_ = smoothstep(1.30, 0.62, length(c_ * vec2(0.50, 0.56)) + (a.body - 0.5) * 0.55) * cloak.x;      // a head of dust with a light in it
			air_ += to_linear(vec3(1.0, 0.76, 0.42)) * exp(-dot(c_ - vec2(0.0, 0.25), c_ - vec2(0.0, 0.25)) * 1.5) * (0.5 + 0.8 * a.front) * cloak.x;
			veil = mix(veil, 1.0, near_);
		}
	}
	// Salt runs over the ground in snakes, down the wind, thin enough to see the cracks through it. With torn bright edges it would be surf
	if (ground > 0.0) {
		vec2 p = vec2(-dot(w.xz, WAY), dot(w.xz, vec2(WAY.y, -WAY.x)));
		p.y += 0.70 * vnoise(vec2(p.x * 0.36 + clock * 0.5, p.y * 0.35)) + 0.20 * sin(p.x * 1.3 + clock * 1.9 + 2.0 * vnoise(p * 0.3));
		float run = 0.60 * vnoise(vec2(p.x * 0.20 + clock * 2.0, p.y * 2.6)) + 0.40 * vnoise(vec2(p.x * 0.62 + clock * 4.4, p.y * 6.5));
		run = smoothstep(0.48, 0.86, run) * smoothstep(0.25, 0.70, vnoise(vec2(p.x * 0.10 + clock * 0.7, p.y * 0.22 + 7.0)));
		ink = mix(ink, day(a, left) * 0.8 + shed * 0.62, clamp(steps(run * 0.62, 10.0, grain * 1.6), 0.0, 1.0) * ground * min(thick * 1.6, 1.0));
	}
	// Headlamps: the beam is a white wall, and behind it there is nothing
	for (int i = 0; i < 6; i++) {
		float on = abs(beams[i].w);
		if (on <= 0.0) continue;
		vec2 way = vec2(cos(beams[i].z), -sin(beams[i].z));
		vec2 o = g - beams[i].xy;
		float along = dot(o, way);
		float side = abs(dot(o, vec2(-way.y, way.x)));
		float wide = 0.55 + max(along, 0.0) * 0.46;
		float cone = smoothstep(1.0, 0.45, side / wide) * smoothstep(-0.1, 0.8, along) * exp(-max(along, 0.0) * 0.085);
		float bloom = exp(-dot(o, o) * 0.35) * 0.9;
		float puff = lit(a, vec2(-way.x, way.y));
		if (beams[i].y < lee.z - 3.0) on *= 1.0 - 0.92 * ship;                  // a car behind her lights the dust behind her
		float now = (cone * (0.34 + 1.05 * puff) * mix(0.72, 1.0, a.body) + bloom) * on * mix(0.16, 1.0, thick);
		now = steps(now, 16.0, grain * 0.8);
		vec3 col = to_linear(beams[i].w < 0.0 ? COLD : HEAD);
		air_ = mix(air_, col, clamp(now * 0.95, 0.0, 1.0)) + col * now * 0.12;
		front += col * now * 0.30 * lit(b, vec2(-way.x, way.y));
		float wall = clamp(now * smoothstep(-0.4, 5.5, along) * 1.25, 0.0, 0.96) * thick * mix(1.0, beams[i].w < 0.0 ? 0.08 : 0.45, stands);      // near the lamps one still sees the ground
		veil = max(veil * (1.0 - 0.45 * cone * on * smoothstep(6.0, 1.0, along)), wall * (1.0 - 0.75 * own * step(along, 0.0)));
	}
	// With one's own lamps out the light from home comes through: every head of dust has a warm side, and it is the one that looks home
	if (far[0].w > 0.0) {
		vec2 to = look + (far[0].xy - 0.5) * vec2(1.0, -1.0) * VIEWPORT_SIZE / DENSITY - s;
		float much = far[0].w * mix(0.35, 1.0, eyes) * exp(-length(to) * 0.070);
		air_ += vec3(0.62, 0.385, 0.205) * much * steps(lit(a, to) * lit(a, to), 18.0, grain) * 0.75;
		front += vec3(0.62, 0.385, 0.205) * much * steps(lit(b, to) * lit(b, to), 18.0, grain) * 0.40;
	}
	float all_ = max(air_.r, max(air_.g, air_.b));                             // few tones, in strokes along the wind, or it would be smoke from a spray can
	air_ *= steps(all_, 15.0, grain * 1.3) / max(all_, 0.001);
	ink = mix(ink, air_, clamp(steps(veil, 15.0, grain), 0.0, 1.0));
	// Behind the white cars the salt rolls up low and torn, lit by whoever comes next
	if (wake.w > 0.0) {
		float up = (lane + 1.15 - g.y) * 0.6157;
		vec2 r = vec2(s.x - clock * 3.4, s.y);
		float big = fbm(vec2(r.x * 0.62, r.y * 1.1 - clock * 0.5) + 31.0);
		float small = fbm(vec2(r.x * 1.7 + big * 1.5, r.y * 3.0 - clock * 1.1) + 47.0);
		float body = 0.62 * big + 0.38 * small;
		float there = smoothstep(wake.x, wake.x + 2.5, s.x) * exp(-max(s.x - wake.y, 0.0) * 0.28) * wake.w;
		float behind = fract((s.x - wake.x - 5.6) / 10.5);                     // thrown up by the wheels, sinking until the next car comes
		float tall = mix(0.10, 1.0, exp(-behind * 2.6) * smoothstep(0.0, 0.10, behind));
		float cover = smoothstep(0.02, 0.30, body * (1.35 + 1.15 * tall) * there - 0.42 - abs(up - 0.10 - 0.20 * tall) * (up > 0.10 + 0.20 * tall ? 1.25 - 0.60 * tall : 2.2));
		vec3 salt = to_linear(mix(vec3(0.34, 0.42, 0.56), vec3(0.80, 0.90, 0.98), steps(clamp(small * 1.7 - 0.42 + up * 0.22, 0.0, 1.0), 6.0, dither)));
		ink = mix(ink, salt * mix(0.45, 1.0, there), steps(cover, 5.0, grain) * (0.45 + 0.37 * tall) * (1.0 - 0.72 * stands));      // not over the cars, or they would look like ghosts
	}
	// The lamp at home. Dust between makes it a soft ball with a hard small heart, and draws a warm way over the salt
	vec2 pic = uv * VIEWPORT_SIZE / DENSITY;
	for (int i = 0; i < 2; i++) {
		vec4 home = far[i];
		if (home.w <= 0.0) continue;
		vec2 o = pic - home.xy * VIEWPORT_SIZE / DENSITY;
		float r = length(o * vec2(1.0, 1.1));
		float flick = 1.0 + 0.05 * sin(clock * 9.0 + float(i) * 2.0) + 0.05 * sin(clock * 14.3 + 1.0);
		float halo = 0.62 * exp(-r * 0.95 / home.z) + 0.20 * exp(-r * 0.24 / home.z);
		halo *= 0.66 + 0.62 * lit(a, home.xy * VIEWPORT_SIZE / DENSITY * vec2(1.0, -1.0) - pic * vec2(1.0, -1.0));
		ink += to_linear(i == 0 ? WARM : vec3(1.0, 0.72, 0.30)) * steps(halo, 22.0, grain) * home.w * flick;
		float heart = exp(-r * r / (0.012 * home.z * home.z)) + 0.30 * exp(-r * r / (0.10 * home.z * home.z));      // a small hard flame, and the light close round it
		ink += to_linear(mix(vec3(1.0, 0.74, 0.40), vec3(1.0, 0.95, 0.78), min(heart, 1.0))) * steps(heart, 7.0, grain) * 1.5 * clamp(home.w * 1.6, 0.0, 1.0) * flick;
	}
	if (pane.w > 0.0) {
		vec2 o = pic - pane.xy * VIEWPORT_SIZE / DENSITY;
		float r = length(o);
		float disc = step(r, pane.z);
		float halo = 0.5 * exp(-max(r - pane.z, 0.0) * 2.4) + 0.16 * exp(-r * 0.5);
		ink += to_linear(WARM) * steps(halo, 16.0, grain) * pane.w * (0.6 + 0.8 * a.front);
		float rim = step(pane.z * 0.80, r);
		float hot = step(length(o - vec2(0.05, 0.06)), pane.z * 0.46);
		vec3 glass = mix(mix(vec3(1.0, 0.70, 0.33), vec3(1.0, 0.90, 0.62), hot), vec3(0.86, 0.42, 0.17), rim);
		glass *= 1.0 - 0.45 * step(abs(o.y + 0.10), 0.018) * (1.0 - rim);      // a bar across it
		ink = mix(ink, to_linear(glass) * 1.7, disc * pane.w * 0.92);
	}
	if (flash.w > 0.0) {                   // the whole air burns, whatever stands before it is a cut-out
		vec2 o = (pic - flash.xy * VIEWPORT_SIZE / DENSITY) * vec2(0.8, 1.25);
		float r = length(o) / flash.z;
		float fire = clamp(1.25 * exp(-r * r * 0.9) + 0.55 * exp(-r * 0.7), 0.0, 1.6) * (0.55 + 0.75 * lit(a, (flash.xy - uv) * vec2(1.0, -1.0)));
		fire = steps(fire, 12.0, grain) * flash.w;
		vec3 hot = mix(to_linear(vec3(0.62, 0.16, 0.12)), to_linear(vec3(1.0, 0.56, 0.20)), smoothstep(0.10, 0.55, fire));
		hot = mix(hot, vec3(1.0, 0.93, 0.74), smoothstep(0.62, 1.15, fire));
		stands = smoothstep(0.35, 0.9, w.y);            // things keep their dark side to us
		ink = mix(ink + hot * fire * 0.30, hot * (0.35 + fire), clamp(fire, 0.0, 1.0) * mix(0.86, 0.10, stands));
	}
	ink = mix(ink, front, clamp(steps(before, 24.0, grain), 0.0, 1.0));      // and some of it goes by before our eyes
	// Grains that fly through the light: each on its own way, some near and large, most of them small, and in a gust so many that they run together to streaks
	float squall = smoothstep(0.50, 0.80, vnoise(vec2(s.x * 0.16 + clock * 1.5, s.y * 0.55 + clock * 0.13)));
	for (int k = 0; k < 3; k++) {
		vec2 cell = k == 0 ? vec2(54.0, 34.0) : (k == 1 ? vec2(131.0, 87.0) : vec2(61.0, 13.0)), at = vec2(spot.x + floor(clock * DENSITY * (k == 0 ? 5.2 : (k == 1 ? 8.0 : 6.6))), spot.y + floor(clock * DENSITY * (k == 0 ? 0.6 : (k == 1 ? 1.4 : 0.5))));
		vec2 n = floor(at / cell), o = at - n * cell;
		vec3 r = vec3(hash1(n + 3.1), hash1(n + 17.7), hash1(n + 41.3));
		vec2 c = floor(vec2(8.0 + r.x * (cell.x - 18.0), k == 2 ? r.y * 11.0 : 5.0 + r.y * (cell.y - 10.0) + 3.0 * sin(clock * (2.0 + 3.0 * r.z) + r.x * 6.0)));
		float long_ = k == 0 ? 2.0 + floor(r.z * 5.0) : (k == 1 ? 6.0 + floor(r.z * 9.0) : 4.0 + floor(r.z * r.z * 34.0)), tall = 1.0;      // drawn out, or they would be snow
		if (k == 2) c.y += floor((c.x - o.x) * 0.085);      // down the wind, not level like a line on a screen
		float is_ = step(abs(o.x - c.x), long_ * 0.5) * step(c.y, o.y) * step(o.y, c.y + tall - 0.5) * step(k == 2 ? 1.02 - 0.70 * squall * vnoise(n * vec2(0.55, 0.23)) * 1.6 : 0.74 - 0.30 * squall, hash1(n + 71.9));
		ink += is_ * thick * (shed * (k == 0 ? 0.9 : (k == 1 ? 0.5 : 0.32)) + vec3(0.72, 0.58, 0.44) * clamp(dot(ink, vec3(0.3, 0.5, 0.2)) - 0.06, 0.0, 0.4) * (k == 2 ? 0.50 : 1.0)) * mix(0.35, 1.0, hash1(n + 5.7));
	}
	ink *= mix(vec3(1.0), vec3(0.34, 0.36, 0.46), hush * smoothstep(0.18, 0.62, length((uv - vec2(0.5)) * vec2(1.0, 0.85))));
	ink = pow(max(ink, vec3(0.0)) / 0.20, vec3(1.10)) * 0.20;
	ink = ink * (1.0 + ink * 0.10) / (1.0 + ink * 0.42) * 1.20;
	float y = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = max(mix(vec3(y), ink, 1.05), vec3(0.0)) + vec3(0.003, 0.0035, 0.006);
	vec2 c = (uv - 0.5) * vec2(1.0, 0.92);
	ink *= 1.0 - 0.46 * smoothstep(0.28, 0.76, length(c));
	float top = max(ink.r, max(ink.g, ink.b));       // where the lamp is brightest the salt stays cream. Cut off, it would be a white hole
	if (top > 0.62) ink *= (0.62 + 0.38 * (1.0 - exp(-(top - 0.62) / 0.55))) / top;
	ALBEDO = ink;
}
