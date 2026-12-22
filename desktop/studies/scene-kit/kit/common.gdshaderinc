// Shared by every surface in the set. One screen pixel is 1/57 metre.
const float DENSITY = 57.0;
uniform int stage = 3; // 0 grey model, 1 colour only, 2 light only, 3 finished
uniform vec3 sun_col : source_color = vec3(1.0, 0.875, 0.68);
uniform vec3 sky_col : source_color = vec3(0.50, 0.55, 0.76);
uniform vec3 side_col : source_color = vec3(0.53, 0.50, 0.66);
uniform vec3 bounce_col : source_color = vec3(0.70, 0.50, 0.42);
uniform float sun_gain = 2.35;
uniform float fill_gain = 0.76;

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1, 0)), f.x), mix(hash1(i + vec2(0, 1)), hash1(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.13 + 7.1) * 0.29 + vnoise(p * 4.41 + 3.7) * 0.16;
}

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	const float m[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (m[q.y * 4 + q.x] + 0.5) / 16.0 - 0.5;
}

// Shade steps lean blue-violet, light steps lean straw.
vec3 ramp(vec3 c, float t) {
	t = clamp(t, -1.0, 1.0);
	return t < 0.0 ? mix(c, c * vec3(0.44, 0.40, 0.56), -t) : mix(c, min(c * vec3(1.32, 1.28, 1.16) + vec3(0.10, 0.075, 0.03), vec3(1.0)), t);
}

vec3 to_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

vec3 fill_light(vec3 n) {
	vec3 a = to_linear(side_col);
	a = mix(a, to_linear(sky_col), max(n.y, 0.0));
	a = mix(a, to_linear(bounce_col), max(-n.y, 0.0));
	return a * fill_gain * 2.2;
}
