shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// One pass over the finished pixels: contact shade, lit rims, salt haze, low shafts of sun, final colour.
#include "common.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 look = vec2(-0.6, 3.4);

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float away(vec2 uv, mat4 inv) {
	vec4 p = inv * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	return -p.z / p.w;
}

float band(float x, float c, float w) {
	float d = (x - c) / w;
	return exp(-d * d);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 e = 1.0 / VIEWPORT_SIZE;
	vec3 ink = textureLod(scene, uv, 0.0).rgb;
	float d = away(uv, INV_PROJECTION_MATRIX);
	vec4 v4 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v4.xyz / v4.w, 1.0)).xyz;
	vec2 plane = vec2(w.x, w.y * 0.788 - w.z * 0.6157);
	bool open_air = d > 90.0;
	if (stage != 1) {
		float l = away(uv - vec2(e.x, 0.0), INV_PROJECTION_MATRIX);
		float r = away(uv + vec2(e.x, 0.0), INV_PROJECTION_MATRIX);
		float t = away(uv - vec2(0.0, e.y), INV_PROJECTION_MATRIX);
		float b = away(uv + vec2(0.0, e.y), INV_PROJECTION_MATRIX);
		if (!open_air) {
			// Surface tilt from the nearer neighbour on each axis
			float gx = abs(r - d) < abs(d - l) ? r - d : d - l;
			float gy = abs(b - d) < abs(d - t) ? b - d : d - t;
			float occ = 0.0;
			float turn = hash1(floor(FRAGCOORD.xy)) * 6.283;
			for (int i = 0; i < 12; i++) {
				float a = turn + float(i) * 2.399;
				float rad = 2.0 + float(i) * 2.4;
				vec2 o = vec2(cos(a), sin(a)) * rad;
				float here = away(uv + o * e, INV_PROJECTION_MATRIX);
				float rise = (d + gx * o.x + gy * o.y) - here; // how far it stands proud of this plane
				occ += smoothstep(0.03, 0.22, rise) * (1.0 - smoothstep(0.7, 1.9, rise));
			}
			occ = floor(occ / 12.0 * 6.0 + 0.5 + bayer(FRAGCOORD.xy) * 0.8) / 6.0;
			ink *= mix(vec3(1.0), vec3(0.40, 0.36, 0.50), clamp(occ * 1.05, 0.0, 0.76));
			// Rims: one warm pixel on the sunward outline, one dark pixel under an overhang
			float lum = dot(ink, vec3(0.3, 0.55, 0.15));
			float rim = smoothstep(0.25, 0.9, l - d) + 0.8 * smoothstep(0.30, 1.0, t - d);
			ink += vec3(1.0, 0.62, 0.30) * min(rim, 1.0) * (0.05 + 0.55 * lum);
			float under = smoothstep(0.18, 0.6, d - t) + smoothstep(0.25, 0.8, d - l);
			ink *= 1.0 - 0.30 * min(under, 1.0);
			// Salt haze swallows the pan before the horizon does
			float haze = smoothstep(-6.8, -21.0, w.z);
			ink = mix(ink, to_linear(vec3(0.90, 0.70, 0.62)), haze * 0.75);
		}
	}
	if (stage == 3 || stage == 2) {
		// Low sun through gaps in the cloud, tied to the ground so it does not follow the camera
		float k = plane.x + 0.95 * plane.y + 0.25 * sin(clock * 0.21);
		float shaft = 0.75 * band(k, -5.6, 1.25) + 0.40 * band(k, -2.9, 0.45) + 0.60 * band(k, 9.9, 1.5) + 0.50 * band(k, 12.8, 0.8) + 0.30 * band(k, 4.6, 0.6);
		shaft *= 0.80 + 0.20 * sin(k * 9.0 + clock * 0.3);
		// Dust turning over inside the beams, and cloud passing in front of the sun
		float dust = fbm(vec2(plane.x * 0.75 + blown * 0.16, plane.y * 1.05 + clock * 0.06));
		shaft *= mix(0.30, 2.10, smoothstep(0.34, 0.70, dust)) * (1.0 + 0.28 * sin(clock * 0.37));
		float air = open_air ? 0.35 : smoothstep(-3.0, 6.0, plane.y);
		ink += vec3(0.085, 0.048, 0.022) * shaft * air;
		float glow = exp(-length((uv - vec2(0.13, 0.12)) * vec2(1.5, 1.1)) * 3.2);
		ink += vec3(0.17, 0.085, 0.035) * glow;
		// Dust the gust picks up: a thin sheet along the ground, torn by the wind
		if (!open_air) {
			// Worked out on the picture, not on each surface, so it lies over things as one sheet
			vec2 foot = vec2(plane.x, -plane.y / 0.6157);
			float g = wind(foot);
			float along = -plane.x * 0.971 - plane.y * 0.238;
			float torn = fbm(vec2((along - blown * 0.80) * 0.30, (plane.y * 0.971 - plane.x * 0.238) * 1.15));
			float sheet = smoothstep(0.42, 0.80, torn + 0.10 * g) * smoothstep(0.20, 0.80, g) * (1.0 - smoothstep(0.4, 3.0, w.y)) * smoothstep(-7.5, -5.0, w.z);
			ink = mix(ink, vec3(0.66, 0.37, 0.22), sheet * 0.24);
		}
		// Near things fall into evening
		float close = smoothstep(4.3, 7.6, w.z);
		ink *= mix(vec3(1.0), vec3(0.46, 0.43, 0.62), close);
	}
	// Weight in the darks, gentle shoulder, cool blacks
	ink = pow(max(ink, vec3(0.0)) / 0.20, vec3(1.13)) * 0.20;
	ink = ink * (1.0 + ink * 0.10) / (1.0 + ink * 0.42) * 1.22;
	float y = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = max(mix(vec3(y), ink, 1.04), vec3(0.0)) + vec3(0.0035, 0.0025, 0.0075);
	vec2 q = (uv - 0.5) * vec2(1.0, 0.92);
	ink *= 1.0 - 0.42 * smoothstep(0.28, 0.74, length(q));
	ALBEDO = ink;
}
