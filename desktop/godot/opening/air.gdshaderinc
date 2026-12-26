// The salt storm. studies/opening/art/storm.cpp has worked out one picture for each of three walls of dust that stand one before the other: red says how bright a place is,
// alpha how thick the dust. Here they are set in motion, stood on the ground and given their colours, for those change when the dust covers the sun.
uniform float gloom = 0.0;                 // how dark it has made the sky, 0 to 1
uniform float day = 1.0;                   // the sun itself, gone when the dust has swallowed it
uniform sampler2D dust_far : filter_nearest, repeat_disable;     // the wall
uniform sampler2D dust_mid : filter_nearest, repeat_disable;     // what has come nearer
uniform sampler2D dust_low : filter_nearest, repeat_disable;     // and what is close by
uniform sampler2D strokes : filter_nearest, repeat_enable;       // even numbers, in short strokes along the wind: grains of salt. Round dots would look like dirt, a pattern like cloth
const vec4 FAR = vec4(1792.0, 832.0, 0.46, 0.105);        // size of the picture, and how broad a fold is at the tip and how much broader with every metre behind it (storm.cpp, A and B)
const vec4 MID = vec4(1792.0, 640.0, 1.05, 0.110);
const vec4 LOW = vec4(1792.0, 640.0, 1.55, 0.120);
const float TONES = 8.0;
const float NEAR_BY = 0.34;

float grain(vec2 q, float pace) { return texelFetch(strokes, ivec2(mod(floor(q + vec2(clock * DENSITY * pace, 0.0)), 256.0)), 0).r; }

float fold(vec4 kind, float behind) { return kind.z + kind.w * clamp(behind, 0.0, 15.0); }

// How high it is there. It goes ahead with a blunt nose, storm.cpp has the same numbers
float ridge(vec4 kind, float behind) {
	vec2 k = kind.z < 0.5 ? vec2(0.80, 0.49) : kind.z < 1.2 ? vec2(0.75, 0.31) : vec2(0.70, 0.29);
	float b = max(behind, 0.0);
	return 0.4 + k.x * (1.0 - exp(-b / 0.8)) + k.y * b * (1.0 - 0.0075 * b);
}

// How far under the horizon it stands on the ground. It does not come straight at us but slantwise: the farther behind its tip, the nearer to us and the lower in the picture.
// Broad flat bulges, no scallops: those would look like surf. wall.gd reckons the same without the bulges
float stands(vec4 kind, float behind, float low, float slant) {
	float b = fold(kind, behind);
	return low + slant * max(behind, 0.0) + 0.16 * b * (vnoise(vec2(behind / b * 0.7 + clock * 0.10, kind.z)) - 0.5);
}

// One picture is enough, for the wind in the dust carries every spot along: forward on the ground, up the face and back over the crest, here with a turn to one side, there
// to the other. Before a spot has gone too far it starts afresh. A second one is half a life behind and takes over meanwhile, and not everywhere at the same moment.
// m: metres behind the tip and over the ground. matt: how far its tones run into one another. Gives how bright, and whether there is dust at all
vec2 dust_seen(sampler2D sheet, vec4 kind, vec2 m, float pace, float matt) {
	vec2 q = floor(vec2((m.x + 2.3) * DENSITY, kind.y - m.y * DENSITY));
	if (q.x < 0.0 || q.y >= kind.y || q.y < 0.0) return vec2(0.0);
	float b = fold(kind, m.x);
	vec2 k = m / b;
	float turn = 1.5 * (vnoise(k * 0.62 + vec2(kind.z * 7.0, clock * 0.05)) - 0.5);
	vec2 v = mix(vec2(-0.50, 0.10), vec2(0.20, 0.46), smoothstep(0.0, 1.8, k.y));
	float crest = ridge(kind, m.x);
	v *= 1.0 - 0.72 * smoothstep(0.45, 0.95, m.y / crest);      // up there it only heaves: carried far, the crest would come apart in flakes
	v = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v * vec2(1.0, -1.0) * b * DENSITY;
	float at = clock * 0.60 * pace + 1.7 * vnoise(k * 0.40 + 11.0), s = fract(at), t = fract(at + 0.5);
	vec2 far = kind.xy - 1.0, x = q - v * (s - 0.5) * 1.05, y = q - v * (t - 0.5) * 1.05;      // any farther, and the heads would be drawn out into long streaks: that is what the face of a wave looks like
	x.x = far.x - abs(far.x - x.x); y.x = far.x - abs(far.x - y.x);      // past its right edge it goes on mirrored
	vec2 e = texelFetch(sheet, ivec2(clamp(x, vec2(0.0), far)), 0).ra, f = texelFetch(sheet, ivec2(clamp(y, vec2(0.0), far)), 0).ra;
	float w = smoothstep(0.1, 0.9, 1.0 - abs(2.0 * s - 1.0));
	float thick = mix(f.y, e.y, w), l = mix(f.x * f.y, e.x * e.y, w) / max(thick, 0.02);      // where one of them has no dust yet it has no say in the tone either
	l = 0.42 + (l - 0.42) / mix(1.0, sqrt(w * w + (1.0 - w) * (1.0 - w)), 0.7);      // two pictures over one another are flatter than one
	// Where it thins out it is no lighter than the rest: a white fringe against the sky would be the foam on a wave. Nor is it darker than the wall behind it: those flakes would look like dirt
	l = mix(kind.z < 0.5 ? min(l, 0.57) : 0.64, l, smoothstep(0.35, 0.95, thick));
	// Where a gust sweeps over it, and along its edge, it comes loose in fine strokes; the rest of it keeps its shapes. The same amount everywhere would be dirt on the picture, none at all a mountain
	float gust = 0.62 * vnoise(vec2(m.x * 0.45 + clock * 1.1, m.y * 0.85 + 3.0 * kind.z)) + 0.38 * vnoise(vec2(m.x * 1.4 + clock * 1.9, m.y * 2.3));
	matt = mix(matt, 1.0, max(smoothstep(0.46, 0.66, gust), 0.8 * smoothstep(1.0, 0.55, thick)));
	float g = grain(q, 0.9) - 0.5;         // where one life takes over from the other the edge goes in patches, or all of it would flicker in stripes
	// It has no edge that one could cut along. Torn off in flocks, large ones and small ones, and they are on the run
	float rag = 0.46 * vnoise(q * vec2(0.036, 0.050) + vec2(clock * 0.6, clock * 0.25)) + 0.32 * vnoise(q * vec2(0.10, 0.15) + vec2(clock * 1.2, 5.0 + clock * 0.4)) + 0.22 * vnoise(q * vec2(0.22, 0.44) + vec2(clock * 2.4, 9.0));
	// And its top melts into the sky. A crest that ends in bright torn bits is the foam on a wave
	float high = clamp((crest - m.y) / min(b, 1.1) + 0.7 * (rag - 0.5), 0.0, 1.0);
	float body = floor(mix(0.34, 1.0, smoothstep(-0.05, 0.42, high)) * 6.0 + 0.5 + 0.9 * g) / 6.0;
	return vec2(clamp(floor(l * (TONES - 1.0) + 0.5 + matt * g), 0.0, TONES - 1.0) / (TONES - 1.0), step(clamp(0.46 + 1.25 * (rag - 0.5) + 0.10 * g, 0.07, 0.92), thick) * clamp(body, 0.0, 1.0));
}

// Far off it is matt, its tones run into one another in strokes. Close by one sees shapes, and too many specks would only be dirt on them
vec2 dust(sampler2D sheet, vec4 kind, vec2 m, float pace) { return dust_seen(sheet, kind, m, pace, NEAR_BY); }

// What the wind whips off the ground before it: flat strokes on the run, thinner and thinner ahead of it and below. under: metres below its foot
float whipped(vec2 p, float under, float behind) {
	float much = exp(-max(under, 0.0) / 0.34) * smoothstep(-6.0, 0.6, behind);
	float s = 0.62 * vnoise(vec2(p.x * 0.85 + clock * 2.3, floor(p.y * DENSITY / 2.0) * 0.83)) + 0.38 * vnoise(vec2(p.x * 2.7 + clock * 3.9, floor(p.y * DENSITY) * 0.71));
	return step(1.0 - 0.72 * much, s);
}

// The lowest of it, and what runs along the ground before it: paler than the folds behind it and without any. above: metres over its foot, less than nothing below it
float skirts(vec2 p, float above, float behind, float b) {
	float s = 0.55 * vnoise(vec2(p.x * 0.75 + clock * 2.4, floor(p.y * DENSITY / 2.0) * 0.31)) + 0.45 * grain(p * DENSITY, 2.2);
	float high = b * (0.16 + 0.50 * vnoise(vec2(p.x * 0.55 / b + clock * 0.5, 2.0 + b)));
	float t = above > 0.0 ? 1.0 - above / high : 1.0 + above / (0.16 + 0.16 * b);
	t *= smoothstep(-2.2, 0.6, behind);
	return t <= 0.0 ? 0.0 : clamp(floor((t + 1.1 * (s - 0.5)) * 4.0 + 0.5) / 4.0, 0.0, 0.85);
}

// Whether a spot belongs to the dust or to the ground before it. Its foot is no line: the lowest of it is torn off and runs along the ground in strokes
float over_ground(vec2 p, float under, float b) {
	float torn = 0.6 * vnoise(vec2(p.x * 1.4 + clock * 1.7, floor(p.y * DENSITY / 2.0) * 0.77)) + 0.4 * grain(p * DENSITY, 1.6);
	return step(under + 0.22 * min(b, 1.6) * (torn - 0.42), 0.0);
}

// The ground right before it lies in its shade
float in_its_shade(float under, float behind) { return 1.0 - 0.34 * exp(-max(under, 0.0) / 0.42) * smoothstep(-1.0, 1.6, behind); }

// v: how bright, x: where it is, counted from the middle of the picture. The nearer to the sun, the longer it keeps its light
vec3 dust_ink(float v, float x, float keep) {
	const vec3 lit[9] = {vec3(0.475, 0.375, 0.339), vec3(0.557, 0.459, 0.410), vec3(0.626, 0.530, 0.469), vec3(0.692, 0.599, 0.526), vec3(0.755, 0.664, 0.581), vec3(0.815, 0.727, 0.635), vec3(0.872, 0.788, 0.689), vec3(0.925, 0.848, 0.743), vec3(0.976, 0.906, 0.798)};
	const vec3 dim[9] = {vec3(0.262, 0.212, 0.226), vec3(0.364, 0.306, 0.303), vec3(0.447, 0.383, 0.365), vec3(0.524, 0.454, 0.423), vec3(0.598, 0.522, 0.479), vec3(0.669, 0.588, 0.532), vec3(0.738, 0.652, 0.584), vec3(0.806, 0.714, 0.635), vec3(0.872, 0.775, 0.685)};      // white in the shade takes the colour of the evening sky. A plain grey would be smoke
	v = mix(v, 0.46, 0.62 * gloom * (1.0 - 0.8 * exp(-abs(x + 8.7) * 0.16)));      // no sun, no hard light and shade: with a bright crest over a dark hollow it would be a wave
	float t = clamp(v, 0.0, 1.0) * 8.0, sunward = exp(-abs(x + 8.7) * 0.085);
	int i = int(min(t, 7.0));
	return mix(to_linear(mix(lit[i], lit[i + 1], t - float(i))) * mix(vec3(1.004, 0.948, 0.940), vec3(1.146, 0.984, 0.810), sunward), to_linear(mix(dim[i], dim[i + 1], t - float(i))), gloom * (1.0 - keep * exp(-abs(x + 8.7) * 0.075)));
}

// The light in the air that lies before a thing far off
vec3 airy(vec3 c, float much, float sunward) {
	return mix(c, to_linear(mix(vec3(0.888, 0.705, 0.525), vec3(0.534, 0.470, 0.456), gloom * (1.0 - 0.9 * sunward))), much);
}
