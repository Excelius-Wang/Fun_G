shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

// Oldshore Scheme T-2: Threads-of-Time Style Miniature-Diorama HD-2D Post-Processing
// 1. REMOVES all 3D environment cartoon black outlines & crunchy sharpening (ONLY 2D characters have pixel outlines!)
// 2. ADDS true 12-tap Golden-Angle Vogel Disk Tilt-Shift Bokeh Depth of Field (DoF):
//    - Razor-sharp playable mid-plane around Cal, party, street & north storefronts
//    - Soft creamy optical bokeh on near south-street foreground roofs & distant horizon/harbor
// 3. Keeps velvety broad contact AO + warm golden sunbeams + selective lamp bloom + Blender AgX Punchy!
#include "res://shaders/hd2d_light.gdshaderinc"

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float age = 0.0;
uniform float focus_dist = 36.0;
uniform bool stall_lamp = false;
uniform vec2 cal_boots = vec2(0.0, 0.0);
uniform vec2 partner_boots = vec2(90.0, 90.0);
uniform vec2 nora_boots = vec2(4.65, 1.31);
uniform vec2 resident_a = vec2(-5.05, 1.32);
uniform vec2 resident_b = vec2(16.4, 0.99);

const vec3 UP = vec3(0.0, 0.7880108, -0.6156615);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float soft_light(vec2 p, vec3 v, float r) {
	float d = length(p - vec2(v.x, dot(UP, v))) / r;
	return exp(-d * 2.5);
}

float god_ray_mask(vec2 uv, float t) {
	vec2 origin = vec2(0.38, 0.08);
	vec2 rel = uv - origin;
	float dist = length(rel * vec2(1.0, 1.45));
	float angle = atan(rel.y, rel.x);
	float fan = smoothstep(0.24, 0.58, angle) * (1.0 - smoothstep(1.36, 1.76, angle));
	float s1 = max(0.0, sin(angle * 14.0 - t * 0.14 + 0.35));
	float s2 = max(0.0, sin(angle * 25.0 + t * 0.09 + 1.80));
	float beams = pow(s1 * 0.68 + s2 * 0.32, 4.4);
	float falloff = exp(-dist * 1.65) * smoothstep(0.04, 0.18, dist);
	float vfade = 1.0 - smoothstep(0.46, 0.80, uv.y);
	return fan * beams * falloff * vfade;
}

vec3 filmic_grade(vec3 c, float exposure) {
	vec3 x = max(c, vec3(0.0)) * exposure;
	return clamp(hd2d_agx_filmic(x), vec3(0.0), vec3(1.0));
}

float actor_dist(vec2 plane, vec2 xz, float y_mid, vec2 scale_xy) {
	vec2 ap = vec2(xz.x, dot(UP, vec3(xz.x, y_mid, xz.y)));
	return length((plane - ap) * scale_xy);
}

// 12-tap Golden-Angle Vogel Disk optical Bokeh DoF (creamy miniature-diorama blur, zero boxy artifacts!)
vec3 bokeh_dof(vec2 uv, vec2 pix, float radius_px) {
	if (radius_px < 0.25) {
		return textureLod(scene, uv, 0.0).rgb;
	}
	vec3 acc = vec3(0.0);
	float w_sum = 0.0;
	const float GOLDEN = 2.39996323;
	for (int i = 0; i < 12; i++) {
		float fi = float(i);
		float r = sqrt((fi + 0.5) / 12.0) * radius_px;
		float a = fi * GOLDEN;
		vec2 off = vec2(cos(a), sin(a)) * r * pix;
		vec3 s = textureLod(scene, clamp(uv + off, vec2(0.001), vec2(0.999)), 0.0).rgb;
		// Optical bokeh highlight weighting: bright warm lamps bloom into creamy circular bokeh!
		float lum = dot(s, vec3(0.27, 0.63, 0.10));
		float w = 1.0 + smoothstep(0.65, 1.35, lum) * 1.4;
		acc += s * w;
		w_sum += w;
	}
	return acc / max(w_sum, 0.001);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pix = 1.0 / VIEWPORT_SIZE;
	float depth = texture(depths, uv).r;
	vec4 pos = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, depth, 1.0);
	vec3 p = (INV_VIEW_MATRIX * vec4(pos.xyz / pos.w, 1.0)).xyz;
	float dist = -pos.z / pos.w;
	vec2 plane = vec2(p.x, dot(p, UP));
	float edge = smoothstep(0.42, 0.90, length((uv - 0.5) * vec2(1.06, 0.96)));

	if (dist > 74.0) {
		// Distant harbor, channel beacons & flooded skyline: creamy diorama bokeh + warm dusk air!
		float bg_blur = mix(3.8, 2.2, smoothstep(0.0, 0.42, uv.y));
		vec3 ink = bokeh_dof(uv, pix, bg_blur);
		float rays = god_ray_mask(uv, age);
		ink += vec3(1.00, 0.78, 0.50) * rays * 0.10;
		ink *= 1.0 - 0.11 * edge;
		ALBEDO = filmic_grade(ink, 1.22);
	} else {
		// Protect all 5 2D characters from DoF blur & 3D contact AO!
		float d_actor = actor_dist(plane, cal_boots, 1.05, vec2(1.08, 0.78));
		d_actor = min(d_actor, actor_dist(plane, partner_boots, 0.96, vec2(1.16, 0.84)));
		d_actor = min(d_actor, actor_dist(plane, nora_boots, 1.00, vec2(1.14, 0.82)));
		d_actor = min(d_actor, actor_dist(plane, resident_a, 1.00, vec2(1.16, 0.84)));
		d_actor = min(d_actor, actor_dist(plane, resident_b, 1.00, vec2(1.16, 0.84)));
		float actor_guard = smoothstep(0.84, 1.48, d_actor);

		// Compute depth-driven Tilt-Shift Circle of Confusion:
		// Playable mid-plane [focus_dist - 4.8 .. focus_dist + 6.8] stays 100% RAZOR-SHARP!
		// Foreground south roofs (< focus_dist - 4.8) & far back ridges (> focus_dist + 6.8) get creamy Bokeh DoF!
		float near_coc = smoothstep(4.8, 10.6, focus_dist - dist);
		float far_coc = smoothstep(6.8, 16.5, dist - focus_dist);
		float blur_px = max(near_coc * 4.8, far_coc * 3.4) * actor_guard;
		vec3 ink = bokeh_dof(uv, pix, blur_px);

		// Soft broad architectural Contact AO ONLY (ZERO hard cartoon black outlines or crunchy sharpen!)
		float arch_mask = actor_guard * smoothstep(0.10, 0.42, p.y);
		float hollow = 0.0;
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 2.400;
			float r = 0.024 + 0.014 * float(i);
			float n = texture(depths, uv + vec2(sin(a), cos(a)) * r * vec2(1.0, 1.7778) * PROJECTION_MATRIX[0].x * 0.5).r;
			float d = INV_PROJECTION_MATRIX[2].z * (n - depth);
			hollow += smoothstep(0.022, r * 1.6, d) * (1.0 - smoothstep(0.28, 1.25, d));
		}
		hollow *= mix(0.03, 0.68, arch_mask);
		float ao_w = clamp(hollow * 0.052, 0.0, 0.34);
		ink = mix(ink, ink * vec3(0.42, 0.38, 0.48), ao_w);

		// Restrained warm-dust aerial perspective on far-back hills/cliffs
		float aerial = smoothstep(7.5, 22.0, dist - focus_dist) * 0.15;
		ink = mix(ink, vec3(0.50, 0.40, 0.34), aerial);

		// Clean warm-sun / cool-indigo coastal dusk balance
		float luma = dot(ink, vec3(0.27, 0.63, 0.10));
		float shadow = 1.0 - smoothstep(0.03, 0.36, luma);
		vec3 warm_hi = vec3(1.01, 0.99, 0.96);
		vec3 cool_sh = vec3(0.93, 0.94, 1.04);
		ink *= mix(warm_hi, cool_sh, shadow * 0.36);

		// Restrained atmospheric dust halo & selective lamp bloom (>= 0.94 -> zero milky wall wash)
		float air_halo = soft_light(plane, vec3(4.35, 1.85, 0.95), 2.15) * 0.018
			+ soft_light(plane, vec3(-4.55, 2.20, -0.70), 2.50) * 0.016;
		if (stall_lamp) {
			air_halo += soft_light(plane, vec3(5.42, 1.95, 1.05), 2.15) * 0.040;
		}
		ink += vec3(0.96, 0.66, 0.34) * air_halo;

		float rays = god_ray_mask(uv, age);
		ink += vec3(1.00, 0.78, 0.50) * rays * (0.20 + 0.48 * smoothstep(0.4, 3.8, p.y)) * 0.060;

		vec3 soft_tight = textureLod(scene, uv, 2.20).rgb;
		vec3 soft_wide = textureLod(scene, uv, 3.55).rgb;
		vec3 bloom = max(vec3(0.0), soft_tight - vec3(0.94, 0.88, 0.78)) * 0.24
			+ max(vec3(0.0), soft_wide - vec3(0.92, 0.86, 0.76)) * 0.15;
		ink += bloom * vec3(1.06, 0.94, 0.78);

		ink *= 1.0 - 0.15 * edge * smoothstep(0.75, 1.35, d_actor);
		ALBEDO = filmic_grade(ink, 1.22);
	}
}
