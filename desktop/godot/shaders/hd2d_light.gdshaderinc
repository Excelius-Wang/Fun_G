// Oldshore Unified HD-2D Physical Lighting, PBR Specular, Hemisphere GI & AgX Punchy Library
// Single Source of Truth (#include across buildings, facades, street, props, grass, actors & post-fx).
// Implements:
//   1. Hemisphere GI Ambient (UE5 Lumen-inspired warm ground bounce under eaves + sunset sky fill)
//   2. GGX Microfacet PBR Specular (silky metallic roof sheen, vehicle glints & wet puddle reflections)
//   3. Soft-compressed physical OmniLight3D response
//   4. Troy Sobotka / Benjamin Wrensch MIT AgX + Blender 4.0 "Punchy" Look

const vec3 HD2D_AMBIENT_SHADOW = vec3(0.185, 0.185, 0.255);
const vec3 HD2D_SUN_COLOR = vec3(1.16, 0.95, 0.72);

// Hemisphere GI: rich twilight sky fill + warm sand bounce (deep, grounded, never washed-out gray)
vec3 hd2d_hemisphere_ambient(vec3 n_w) {
	float up_w = clamp(n_w.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 ground_bounce = vec3(0.235, 0.185, 0.165);
	vec3 sky_fill = vec3(0.175, 0.185, 0.265);
	return mix(ground_bounce, sky_fill, up_w);
}

// Soft-compressed physical OmniLight3D diffuse contribution
vec3 hd2d_point_diffuse(vec3 n_w, vec3 light_w, vec3 light_col, float atten, float gain) {
	float ndl = max(dot(n_w, light_w), 0.0);
	float wrap = 0.26 + 0.74 * ndl;
	vec3 raw = light_col * atten * wrap * gain;
	return raw / (vec3(1.0) + raw * 0.45);
}

// Physically based GGX specular highlight (gives wet tarmac, puddles, metal roofs & armor real depth!)
vec3 hd2d_pbr_specular(vec3 n_w, vec3 light_w, vec3 view_w, float roughness, float f0, vec3 light_col, float atten) {
	float ndl = max(dot(n_w, light_w), 0.0);
	float ndv = max(dot(n_w, view_w), 0.001);
	if (ndl <= 0.0) {
		return vec3(0.0);
	}
	vec3 h = normalize(light_w + view_w);
	float ndh = max(dot(n_w, h), 0.0);
	float vdh = max(dot(view_w, h), 0.0);
	float a = max(0.06, roughness * roughness);
	float a2 = a * a;
	float denom = ndh * ndh * (a2 - 1.0) + 1.0;
	float d_term = a2 / (3.14159265 * denom * denom);
	float f_term = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);
	float k = (roughness + 1.0);
	k = (k * k) * 0.125;
	float g_v = ndv / (ndv * (1.0 - k) + k);
	float g_l = ndl / (ndl * (1.0 - k) + k);
	float spec = (d_term * f_term * g_v * g_l) / max(4.0 * ndv * ndl, 0.001);
	return light_col * atten * ndl * min(spec, 3.5);
}

// Troy Sobotka / Benjamin Wrensch MIT Minimal AgX + Blender 4.0 "Punchy" Look (Linear HDR -> Linear Display)
vec3 _agx_contrast_approx(vec3 x) {
	vec3 x2 = x * x;
	vec3 x4 = x2 * x2;
	return 15.5 * x4 * x2
		- 40.14 * x4 * x
		+ 31.96 * x4
		- 6.868 * x2 * x
		+ 0.4298 * x2
		+ 0.1191 * x
		- 0.00232;
}

vec3 hd2d_agx_filmic(vec3 val) {
	const mat3 agx_mat = mat3(
		vec3(0.842479062253094,  0.0423282422610123, 0.0423756549057051),
		vec3(0.0784335999999992, 0.878468636469772,  0.0784336000000000),
		vec3(0.0792237451477643, 0.0791661274605434, 0.8791429737931040)
	);
	const mat3 agx_mat_inv = mat3(
		vec3( 1.1968790051201700, -0.0528968517574562, -0.0529716355144438),
		vec3(-0.0980208811401368,  1.1519031299041700, -0.0980434501171241),
		vec3(-0.0990297440797205, -0.0989611768448433,  1.1510736726411600)
	);
	const float min_ev = -12.47393;
	const float max_ev = 4.026069;

	vec3 v = agx_mat * max(val, vec3(1e-6));
	v = clamp(log2(v), min_ev, max_ev);
	v = (v - min_ev) / (max_ev - min_ev);
	v = _agx_contrast_approx(v);

	// Keep crisp AgX shadow contrast (pow 1.22 -> deep rich darks, ZERO milky washout)
	// while pulling saturation multiplier back from 1.14 to 0.92 so reds/oranges stay rich without neon clipping.
	v = pow(max(v, vec3(0.0)), vec3(1.22));
	float luma_agx = dot(v, vec3(0.2126, 0.7152, 0.0722));
	v = luma_agx + 0.92 * (v - luma_agx);

	v = clamp(agx_mat_inv * v, vec3(0.0), vec3(1.0));
	return pow(v, vec3(2.2));
}
