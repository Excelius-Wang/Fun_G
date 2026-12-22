shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Loose ground: 0 the road, 1 packed sand, 2 the dry salt pan below the old sea wall.
#include "common.gdshaderinc"
uniform int zone = 0;
uniform float kerb_z = 3.0;
uniform vec2 ruts = vec2(0.0);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 cells(vec2 p) { // nearest edge distance, id
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = g + vec2(hash1(i + g), hash1(i + g + 31.7)) * 0.8 + 0.1 - f;
		float d = dot(o, o);
		if (d < a) { b = a; a = d; id = hash1(i + g + 11.0); } else if (d < b) b = d;
	}
	return vec3(sqrt(b) - sqrt(a), id, a);
}

void fragment() {
	vec2 g = vec2(1.0 / DENSITY, 1.0 / DENSITY / 0.6157);
	vec2 p = (floor(wp.xz / g) + 0.5) * g;
	float d0 = hash1(floor(wp.xz / g));
	float n = fbm(p * 0.9);
	float n2 = fbm(p * 3.1 + 4.0);
	vec3 sand = mix(vec3(0.66, 0.43, 0.34), vec3(0.86, 0.66, 0.48), floor(n2 * 5.0) / 5.0);
	vec3 c = sand;
	float t = 0.0;
	if (zone == 0) {
		vec3 slab = mix(vec3(0.38, 0.35, 0.42), vec3(0.53, 0.47, 0.50), floor(n * 6.0) / 6.0);
		c = slab;
		t = (d0 - 0.5) * 0.16 + step(0.95, d0) * 0.3 - step(d0, 0.05) * 0.3;
		vec3 k = cells(p * vec2(0.42, 0.62) + n * 0.5);
		float crack = step(k.x, 0.022 + 0.02 * n2) * step(0.34, k.y);
		t -= crack * 0.75;
		if (step(k.x, 0.05) > 0.5 && crack < 0.5 && k.y > 0.34) t += 0.16;
		if (k.y > 0.80) { c *= vec3(0.84, 0.83, 0.92); t -= 0.05; }
		float z = p.y - kerb_z;
		// Lane line, half worn away
		if (abs(z - 3.55) < 0.075 && mod(p.x + 0.7, 2.6) < 1.45 && n2 > 0.42 && d0 > 0.2) c = vec3(0.90, 0.80, 0.60);
		float track = min(abs(z - 1.55 - 0.1 * sin(p.x * 0.4)), abs(z - 2.62 - 0.1 * sin(p.x * 0.4)));
		float bed = smoothstep(0.42, 0.72, n + 0.18 * n2 - 0.10 * step(track, 0.16));
		bed = max(bed, 1.0 - smoothstep(0.05, 0.75, z + 0.55 * (n2 - 0.4)));
		c = mix(c, sand, floor(bed * 4.0 + bayer(FRAGCOORD.xy) * 0.8) / 4.0);
		if (track < 0.13 && mod(p.x * 9.0 + step(0.0, mod(p.y * 19.0, 2.0) - 1.0), 2.0) < 1.0) t -= 0.18 * bed;
	} else if (zone == 1) {
		t = (n2 - 0.5) * 0.5 + step(0.94, d0) * 0.35 - step(d0, 0.05) * 0.35;
		c = mix(c, vec3(0.55, 0.39, 0.36), smoothstep(0.55, 0.7, n) * 0.6);
		// The way out to the pan: trodden pale, with salt spilt from the baskets
		float way = abs(p.x - 8.35 - 0.35 * sin(p.y * 0.7)) - 0.55 - 0.35 * n2 + 1.6 * smoothstep(0.2, 2.2, p.y + n2);
		c = mix(c, vec3(0.62, 0.44, 0.38), smoothstep(0.9, 2.4, p.y + 0.9 * (n2 - 0.5)) * 0.5);
		c = mix(c, vec3(0.90, 0.74, 0.58), floor((1.0 - smoothstep(-0.3, 0.5, way)) * 3.0 + bayer(FRAGCOORD.xy)) / 3.0 * 0.8);
		if (way < 0.25 && vnoise(p * 7.0) > 0.70 && d0 > 0.35) { c = vec3(0.96, 0.92, 0.84); t = 0.3; }
		if (abs(abs(p.x - 8.35 - 0.35 * sin(p.y * 0.7)) - 0.42) < 0.07) t -= 0.22;
	} else {
		vec3 k = cells(p * vec2(0.62, 0.86) + vec2(0.0, n * 0.3));
		vec3 pan = mix(vec3(0.74, 0.66, 0.66), vec3(0.96, 0.90, 0.80), floor((0.3 + 0.7 * k.y) * 4.0) / 4.0);
		c = mix(pan, vec3(0.80, 0.60, 0.50), smoothstep(0.58, 0.8, n) * 0.6);
		t = -step(k.x, 0.045) * 0.55 + step(0.045, k.x) * step(k.x, 0.10) * 0.45 + (d0 - 0.5) * 0.10;
	}
	float run = floor(sand_run(p) * 2.0 + 0.6) / 2.0;
	c = mix(c, vec3(0.97, 0.79, 0.61), run * 0.50);
	t = mix(t, 0.25, run * 0.6);
	if (stage == 0 || stage == 2) {
		c = vec3(0.60);
		t = 0.0;
	}
	vec3 ink = to_linear(ramp(c, floor(t * 7.0 + 0.5) / 7.0));
	ALBEDO = stage == 1 ? vec3(0.0) : ink;
	EMISSION = stage == 1 ? ink : ink * fill_light(wn);
}

void light() {
	if (stage != 1) {
		float dither = bayer(FRAGCOORD.xy) * 0.7;
		if (LIGHT_IS_DIRECTIONAL) {
			float d = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
			DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * floor(d * 6.0 + 0.5 + dither) / 6.0;
		} else {
			float l = max(LIGHT_COLOR.r, 0.001);
			float k = ATTENUATION * (0.3 + 0.7 * max(dot(NORMAL, LIGHT), 0.0)) * l / PI;
			DIFFUSE_LIGHT += LIGHT_COLOR / l * floor(k * 9.0 + 0.5 + dither) / 9.0;
		}
	}
}
