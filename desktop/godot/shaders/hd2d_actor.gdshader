shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

// Oldshore Scheme W-1: PBR-Calibrated & Sunset-Immersed Unified HD-2D Actor Shader
// - Uses single-source lighting library (hd2d_light.gdshaderinc) shared with all world shaders
// - Eliminates studio-white washout & bleached dark outlines via PBR Albedo Calibration:
//   * Keeps crisp dark #19172B ink weight matching the Truck & Garage (no grey/lavender outline lift!)
//   * Matches painterly tonal density & saturation weight to the 3D diorama
//   * Glazes neutral bright fabrics (white coats/scarves) with physical golden-hour sunset air
// - Soft-compressed OmniLight3D response prevents face over-exposure under stacked shopfront lamps!
#include "res://shaders/hd2d_light.gdshaderinc"

uniform sampler2D atlas_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool flip = false;
uniform bool stall_lamp = false;

varying vec3 wp;
varying vec3 wn;
varying float local_h;
varying float v_rim_mask;
varying float v_foot_bounce;
varying float v_brass;
varying float v_skin_guard;
varying float v_ground_ao;
varying float v_outline;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_h = VERTEX.y;
}

void fragment() {
	vec2 local_uv = vec2(flip ? 1.0 - UV.x : UV.x, UV.y);
	vec2 tile_min = uv_rect.xy + vec2(0.0001);
	vec2 tile_max = uv_rect.xy + uv_rect.zw - vec2(0.0001);
	vec2 q = clamp(uv_rect.xy + local_uv * uv_rect.zw, tile_min, tile_max);
	vec4 ink = texture(atlas_tex, q);
	if (ink.a < 0.46) {
		discard;
	}

	// 1. Decode per-frame 2D cylindrical+dome normal map in world space (mirror X when flipped)
	vec3 n_raw = texture(normal_tex, q).rgb * 2.0 - 1.0;
	if (flip) {
		n_raw.x = -n_raw.x;
	}
	vec3 n3d = normalize(vec3(n_raw.x, n_raw.y, max(0.24, n_raw.z)));
	wn = n3d;

	// 2. PBR Albedo Calibration (paired cleanly with open-source AgX Filmic — ZERO extra saturation inflation!)
	// Step A: Gentle painterly contrast weight matching 3D diorama (natural chroma, sat = 1.00)
	vec3 col = pow(max(ink.rgb, vec3(0.0001)), vec3(1.12));
	float luma_c = dot(col, vec3(0.27, 0.63, 0.10));
	// Step B: Calibrate studio-bright white fabrics into physical sunlit ivory-white cloth (never neon-white, never orange!)
	float hi_white = smoothstep(0.22, 0.75, luma_c);
	col = mix(col, col * vec3(0.88, 0.80, 0.70), hi_white * 0.65);
	// Step C: Subtle neutral-warm coastal air alignment
	col *= vec3(1.01, 0.98, 0.94);
	// Step D: Preserve deep crisp #19172B outline ink weight matching Truck & Garage (p10 ~ 16-24!)
	float is_outline = 1.0 - smoothstep(0.008, 0.042, luma_c);
	v_outline = is_outline;
	vec3 base_albedo = mix(col, max(col, vec3(0.016, 0.015, 0.025)), is_outline * 0.45);
	ALBEDO = base_albedo;

	// 3. Ground contact AO & lower-body warm street bounce masks
	float ground_ao = mix(0.66, 1.02, smoothstep(0.0, 0.88, local_h));
	float upper_body = smoothstep(0.38, 1.32, local_h);
	v_ground_ao = ground_ao;
	v_foot_bounce = (1.0 - smoothstep(0.0, 0.85, local_h)) * smoothstep(-0.35, 0.45, -n3d.y + 0.35);
	v_skin_guard = 1.0 - 0.42 * smoothstep(0.48, 0.82, ink.r) * smoothstep(0.42, 0.76, ink.g);

	// 4. TRUE 1-native-art-pixel backlit golden rim mask (clamped safely inside current atlas tile!)
	vec2 art_px = 2.0 / vec2(textureSize(atlas_tex, 0));
	float dir_x = flip ? 1.0 : -1.0;
	float a_up = texture(atlas_tex, clamp(q + vec2(0.0, -art_px.y), tile_min, tile_max)).a;
	float a_sun = texture(atlas_tex, clamp(q + vec2(dir_x * art_px.x, -art_px.y), tile_min, tile_max)).a;
	float px_edge = clamp((1.0 - smoothstep(0.35, 0.55, a_up)) * 0.58 + (1.0 - smoothstep(0.35, 0.55, a_sun)) * 0.74, 0.0, 1.0);
	float curve_edge = pow(clamp(1.0 - n3d.z, 0.0, 1.0), 2.1) * smoothstep(-0.15, 0.52, -n3d.x + n3d.y * 0.55);
	v_rim_mask = clamp(px_edge * 0.78 + curve_edge * 0.50, 0.0, 1.0) * (0.30 + 0.70 * upper_body) * (0.48 + 0.52 * v_skin_guard);

	// 5. Metallic brass & cyan tech-tablet catchlights
	v_brass = smoothstep(0.18, 0.45, ink.r - ink.b) * smoothstep(0.35, 0.62, ink.g) * smoothstep(0.45, 0.80, ink.r);
	float is_cyan_glow = smoothstep(0.28, 0.55, ink.b - ink.r) * smoothstep(0.45, 0.78, ink.g);

	// 6. Single-source unified warm-dusk shadow ambient (EXACT match with buildings & street!)
	float sky_up = clamp(n3d.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 twilight_amb = (HD2D_AMBIENT_SHADOW + sky_up * vec3(0.035, 0.030, 0.055)) * ground_ao;
	vec3 warm_ground_amb = vec3(0.045, 0.028, 0.018) * v_foot_bounce;

	vec3 tech_glow = vec3(0.08, 0.34, 0.44) * is_cyan_glow * 0.42;
	EMISSION = base_albedo * (twilight_amb + warm_ground_amb) + tech_glow;
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);

	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = dot(wn, light_w);
		float sun_graze = smoothstep(-0.28, 0.48, ndl);
		float sun_hi = smoothstep(0.22, 0.72, ndl);

		// Natural warm coastal-sand bounce on camera-facing chest + authentic golden-hour sun key
		vec3 sand_bounce_fill = vec3(0.42, 0.31, 0.21) * (0.68 + 0.32 * v_ground_ao);
		vec3 sun_key = HD2D_SUN_COLOR * (0.14 + 0.88 * sun_graze) * v_ground_ao;
		vec3 sun_diffuse = mix(sand_bounce_fill, sun_key, sun_graze);
		vec3 sun_kick = vec3(0.14, 0.10, 0.06) * sun_hi * v_ground_ao * v_skin_guard;
		vec3 warm_foot_bounce = vec3(0.22, 0.14, 0.08) * v_foot_bounce * (0.65 + 0.35 * v_skin_guard);

		vec3 rim_light = vec3(1.12, 0.82, 0.48) * v_rim_mask * 0.54;
		vec3 outline_warm = vec3(0.32, 0.22, 0.12) * v_outline * sun_graze * 0.45;

		vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 half_v = normalize(light_w + view_w);
		float spec = pow(max(0.0, dot(wn, half_v)), 18.0) * v_brass * 0.14;

		DIFFUSE_LIGHT += ATTENUATION * (sun_diffuse + sun_kick + warm_foot_bounce + rim_light + outline_warm + vec3(1.0, 0.80, 0.42) * spec);
	} else {
		// Soft-compressed physical OmniLight3D (never blows out faces when 2 shop lamps overlap!)
		DIFFUSE_LIGHT += hd2d_point_diffuse(wn, light_w, LIGHT_COLOR, ATTENUATION, 0.78 * (0.72 + 0.28 * v_ground_ao));
	}
}
