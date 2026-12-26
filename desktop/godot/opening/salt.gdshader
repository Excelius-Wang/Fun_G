shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// The salt crust from the exploring camera, dry all over. studies/opening/art/crust.cpp has worked out how it lies; here the lamps fall on it, and what stands up in it throws its shadow.
#include "res://world/scenic/common.gdshaderinc"
uniform sampler2D crust : filter_nearest, repeat_enable;
uniform sampler2D crust_face : filter_nearest, repeat_enable;      // red and green: which way it faces, blue: how high it lies
uniform sampler2D crust_plate : filter_nearest, repeat_enable;     // red and green: the way to the middle of the plate it belongs to, 3.6 metres wide, blue: which one
uniform vec4 pools[12];                    // where it is thin, and damp from the brine below: x, z, half width, half depth
uniform vec4 drops[40];                    // water that ran out of the tank: x, z, how wide, how wet
uniform vec2 stakes[22];                   // along them it has been trodden down
uniform vec4 shine = vec4(0.0);            // a lamp far off that glints on what is damp: x, z, strength
uniform float moon = 0.0;
uniform float murk = 0.0;                  // how thick the dust is. Lit, it throws light into every crack
varying vec3 wp;
const ivec2 TILE = ivec2(2048, 1024);
const vec2 SPOT = vec2(1.0 / 57.0, 1.0 / 57.0 / 0.6157);

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

ivec2 at(vec2 p) { return ivec2(mod(floor(p / SPOT) + vec2(581.0, 990.0), vec2(TILE))); }      // moved so that the small fight and the talk have calm ground behind them
float high(vec2 p) { return texelFetch(crust_face, at(p), 0).b * 0.50; }

void fragment() {
	vec2 p = (floor(wp.xz / SPOT) + 0.5) * SPOT;
	float d0 = hash1(floor(wp.xz / SPOT));
	vec3 c = texelFetch(crust, at(p), 0).rgb, f = texelFetch(crust_face, at(p), 0).rgb;
	vec3 n = vec3(f.r * 2.0 - 1.0, 0.0, f.g * 2.0 - 1.0);
	// Boots have ground it to powder along the stakes
	float way = 99.0;
	for (int i = 0; i < 21; i++) {
		vec2 a = stakes[i], b = stakes[i + 1] - a;
		float l = dot(b, b);
		if (l < 160.0) way = min(way, length(p - a - vec2(0.0, 0.55) - b * clamp(dot(p - a - vec2(0.0, 0.55), b) / l, 0.0, 1.0)));      // a longer gap is one nobody has marked
	}
	float worn = exp(-pow((way + 0.35 * (vnoise(p * 1.3) - 0.5)) / 0.62, 4.0)) * (0.55 + 0.45 * vnoise(p * 2.7 + 5.0));
	c = mix(c, vec3(0.830, 0.780, 0.735) * (0.92 + 0.10 * vnoise(p * 5.0) + 0.07 * (d0 - 0.5)), worn * 0.80);
	n.xz *= 1.0 - 0.72 * worn;
	// Damp: whole plates of it, up to the cracks, some deeper than others. No rim and no level surface, there is no water up here
	vec3 plate = texelFetch(crust_plate, at(p) / 2, 0).rgb;
	vec2 middle = p + (plate.rg - 0.5) * 3.6;
	float damp = 0.0;
	for (int i = 0; i < 12; i++) {
		if (pools[i].z <= 0.0) continue;
		float r = length((middle - pools[i].xy) / pools[i].zw) + 0.35 * (plate.b - 0.5);
		float rim = smoothstep(0.10, 0.42, length((plate.rg - 0.5) * vec2(1.0, 1.2)) + 0.16 * (vnoise(p * 2.3) - 0.5));      // it comes up through the cracks, and dries in the middle first
		damp = max(damp, smoothstep(1.12, 0.92, r) * (0.62 + 0.38 * plate.b) * mix(0.66, 1.0, rim));
	}
	float spilt = 0.0;
	for (int i = 0; i < 40; i++) {
		if (drops[i].w <= 0.0) continue;
		vec2 a = p - drops[i].xy, b = i < 39 && drops[i + 1].w > 0.0 ? drops[i + 1].xy - drops[i].xy : vec2(0.0);      // it runs without a break, wider here and there
		float l = dot(b, b);
		b *= clamp(dot(a, b) / max(l, 0.001), 0.0, 1.0) * step(l, 1.6);
		float r = min(length(a * vec2(1.0, 1.25)) / max(drops[i].z * 0.8, 0.001), length((a - b) * vec2(1.0, 1.25)) / 0.15) + 0.6 * (vnoise(p * 6.0) - 0.5);
		spilt = max(spilt, drops[i].w * smoothstep(1.05, 0.70, r));
	}
	damp = max(damp, spilt * 0.5);
	damp *= 1.0 - 0.55 * smoothstep(0.34, 0.52, f.b + 0.10 * (vnoise(p * 3.1) - 0.5));      // the edges that stand up have dried white again
	damp = floor(damp * 5.0 + 0.5 + 0.8 * (d0 - 0.5)) / 5.0;
	c = mix(c, c * vec3(0.44, 0.40, 0.40), damp);
	n.y = sqrt(max(1.0 - dot(n.xz, n.xz), 0.04));
	n = normalize(n);
	if (stage == 0 || stage == 2) c = vec3(0.60);
	vec3 ink = to_linear(c);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = stage == 1 ? vec3(0.0) : ink;
	EMISSION = stage == 1 ? ink : ink * fill_light(n) * (1.0 + 0.55 * dot(n.xz, vec2(-0.78, -0.45)));
	EMISSION += vec3(0.30, 0.36, 0.48) * step(0.45, spilt) * moon * (0.05 + 0.55 * step(0.97, d0 + 0.10 * sin(clock * 2.0 + d0 * 60.0)));      // still wet: the moon is in it
	if (damp > 0.0 && shine.z > 0.0) {     // a facet here and there throws the far lamp back
		vec3 to = normalize(vec3(shine.x - p.x, 3.0, shine.y - p.y)), half_ = normalize(to + vec3(0.0, 0.6157, 0.788));
		float glint = smoothstep(0.90, 0.985, dot(normalize(vec3(n.x * 1.5, n.y, n.z * 1.5)), half_)) * step(0.55, d0 + 0.35 * sin(clock * 1.3 + d0 * 40.0));
		EMISSION += to_linear(vec3(1.0, 0.72, 0.40)) * damp * shine.z * (0.035 + 0.85 * glint);
	}
	EMISSION += vec3(0.20, 0.19, 0.17) * moon * step(0.9988, d0) * step(0.55, sin(clock * 1.1 + d0 * 9000.0)) * (1.0 - damp);      // crystals, a few: many white dots are snow
}

// Few tones, and as many of them in the dark as in the light
float tones(float k, float grit) { float v = floor(sqrt(max(k, 0.0)) * 15.0 + 0.5 + grit * 0.75) / 15.0; return v * v; }

void light() {
	if (stage != 1) {
		vec2 p = (floor(wp.xz / SPOT) + 0.5) * SPOT;
		float grit = hash1(floor(wp.xz / SPOT) + 17.0) - 0.5;              // the steps between the tones break up into grains of salt, not into a net
		vec3 to = mat3(INV_VIEW_MATRIX) * LIGHT;
		float flat_ = max(length(to.xz), 0.001), here = high(p), open = 1.0;
		vec2 way = to.xz / flat_;
		float reach = 0.045;
		for (int i = 0; i < 6; i++) { open = min(open, 1.0 - clamp((high(p + way * reach) - here - reach * to.y / flat_ - 0.004) * 60.0, 0.0, 1.0)); reach *= 1.62; }
		float l = max(LIGHT_COLOR.r, 0.001), face = max(dot(NORMAL, LIGHT), 0.0) * open;
		if (!LIGHT_IS_DIRECTIONAL) face = mix(face, max(to.y, 0.0), 0.42 * murk);
		float k = ATTENUATION * face;
		if (LIGHT_IS_DIRECTIONAL && shine.z > 0.0) k *= mix(1.0, 1.7 * exp(-length(p - shine.xy) * 0.015), shine.z);      // it is a lamp and not the sun: nearer home there is more of it
		if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * 1.35 * tones(k, grit);
		else {
			k *= l / PI;
			vec3 col = LIGHT_COLOR / l;
			col *= mix(vec3(1.0, 0.74, 0.56), vec3(1.0), smoothstep(0.02, 0.22, ATTENUATION));      // the farther it has come through the dust the redder it is
			DIFFUSE_LIGHT += col * tones(k, grit);
		}
	}
}
