shader_type spatial;
render_mode ambient_light_disabled;
// Oldshore Scheme T-2: PBR-Lit HD-2D Street, Flagstone Sidewalk & Mirror-Reflecting Wet Puddle Shader
// Adds real GGX PBR wet specular + warm mirrored shopfront reflections on puddle & damp tarmac rim!
#include "res://shaders/hd2d_light.gdshaderinc"
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D tex_road : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_road : filter_nearest, repeat_enable;
uniform sampler2D tex_sidewalk : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_sidewalk : filter_nearest, repeat_enable;
uniform vec2 puddle;
uniform vec2 radii;
uniform vec3 car;
uniform float vehicle_scale;
uniform vec2 feet;
uniform vec2 residents[3];
uniform vec4 wakes[10];
uniform vec4 tracks[64];
uniform float clock;

varying vec2 ground;
varying vec3 detail_n;
varying float surf_rough;
varying float surf_f0;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

// Wind runs diagonally along the kerb. At ground level sand reaches further
// down the dark joints than across the faces of the paving blocks.
float drift(vec2 p, float distance_to_edge, float joint, float grit) {
	vec2 q = vec2(p.x - 1.45 * p.y, p.y);
	float wind = noise(q * vec2(.65, 1.32)) * .62 + noise(q * vec2(2.43, 3.1)) * .38;
	float reach = max(.0, wind - .36) * 1.34 + .105 * joint + .13 * (grit - .5);
	return smoothstep(-.055, .07, reach - distance_to_edge) * smoothstep(.28, .56, wind);
}

void fragment() {
	vec2 p = floor(ground * 40.0) / 40.0;
	float m = noise(p * 1.45) * .60 + noise(p * .44) * .40;
	float patch_n = noise(p * 0.85);
	float grit = noise(p * 4.6);
	float shore = length((p - puddle) / radii) + (m - .5) * .68;

	if (p.y < -7.45 - m * .96) discard;

	float frontage = abs(p.y - 2.75);
	float side = abs(p.y - 20.);
	float cross_street = (p.y > 1.8 && p.y < 21.) ? abs(abs(p.x) - 25.) : 64.;
	float alley = (p.y > 4.3 && p.y < 19.) ? abs(p.x - 10.5) + 1.36 : 64.;
	float lane = min(min(frontage, side), min(cross_street, alley));
	float edge = lane - .44 - (m - .5) * 1.02;
	float track = abs(lane - .86);

	// Align the two 128 px materials with the same 40 px/m grid as the ground mask.
	vec2 street_uv = ground / 3.2;
	vec3 road_tex = texture(tex_road, street_uv).rgb;
	vec3 road_nrm = texture(nrm_road, street_uv).rgb * 2.0 - 1.0;
	vec3 walk_tex = texture(tex_sidewalk, street_uv).rgb;
	vec3 walk_nrm = texture(nrm_sidewalk, street_uv).rgb * 2.0 - 1.0;

	vec3 road_mul = mix(vec3(1.0), road_tex / 0.84, 0.82);
	vec3 walk_mul = mix(vec3(1.0), walk_tex / 0.84, 0.70);
	vec3 n_local = road_nrm * 0.55;
	surf_rough = 0.90;
	surf_f0 = 0.022;
	vec3 extra_refl = vec3(0.0);

	float m_step = floor(m * 5.0 + 0.25) / 5.0;
	vec3 sand = mix(vec3(.49, .35, .27), vec3(.74, .57, .40), clamp(m_step, 0.0, 1.0));
	float ripple = sin(p.x * 2.2 + p.y * 4.8 + m * 3.5);
	if (ripple > 0.55) sand *= 1.06;
	if (patch_n > .67) sand = mix(sand, vec3(.78, .66, .49), .44);
	if (patch_n < .32) sand *= vec3(.79, .78, .82);
	if (grit > 0.78) sand *= 1.09;
	else if (grit < 0.22) sand *= 0.85;
	sand *= mix(vec3(1.0), road_tex / 0.85, 0.42);

	vec3 c = mix(sand, vec3(.43, .37, .28) * road_mul, step(.56, m) * smoothstep(2.6, 3.3, edge) * .74);

	if (edge < 2.38) {
		float a_step = floor(m * 5.0 + 0.25) / 5.0;
		vec3 tarmac = mix(vec3(.29, .28, .33), vec3(.42, .38, .38), clamp(a_step, 0.0, 1.0)) * road_mul;
		tarmac += vec3(.038, .034, .030) * (1. - smoothstep(.04, .34, track));
		c = mix(tarmac, sand, smoothstep(1.38, 2.52, edge) * .92);
		n_local = mix(road_nrm * 0.92, road_nrm * 0.45, smoothstep(1.38, 2.52, edge));
		surf_rough = mix(0.84, 0.92, smoothstep(1.38, 2.52, edge));
		surf_f0 = 0.025;

		// Broken seams and cold asphalt repairs stop at the wet margin.
		if (abs(p.x) < 23.0 && p.y >= 1.88 && p.y < 5.25 && shore >= 1.24) {
			vec2 q = (p + vec2(.27 * p.y, -.08 * p.x)) * vec2(.34, .76);
			float age = hash(floor(q));
			vec2 patch = abs(fract(q) - .5) - vec2(.21 + .13 * age, .31);
			float rim = max(patch.x, patch.y) + .09 * (grit - .5);
			if (age > .68 && rim < .0) {
				c = mix(c, vec3(.24, .23, .26) * road_mul, rim < -.033 ? .34 : .49);
			}
			float seam = noise(p * vec2(.83, 1.59)) + .19 * (grit - .5);
			if (patch_n > .53 && abs(seam - .48) < .013) c *= .75;
			float margin = min(p.y - 1.88, abs(p.y - 5.19));
			c = mix(c, sand * vec3(1.0, .91, .85), .65 * drift(p, margin, .0, grit));
			float crust = abs(p.y - 1.972 - .095 * grit - .10 * (m - .5));
			float salt = (1.0 - smoothstep(.012, .052, crust)) * smoothstep(.45, .72, patch_n + .21 * (grit - .5));
			c = mix(c, vec3(.82, .79, .72), .43 * salt);
		}

		if (
			abs(abs(p.x) - 25.) > 3.0
			&& (frontage < .058 && mod(p.x + .3, 3.) < 1.44 || abs(frontage - 2.29) < .052)
			&& patch_n > .24
			&& grit > 0.24
		) {
			c = vec3(.82, .68, .44) * mix(vec3(1.0), road_tex / 0.85, 0.45);
		}
		if (patch_n > .80 && frontage > 1.25) {
			c = mix(c, sand, .58);
		}
	}

	bool on_sidewalk = (p.y > 0.08 && p.y < 1.88 && abs(p.x) < 23.0);
	if (on_sidewalk) {
		vec3 slab = mix(vec3(.46, .44, .45), vec3(.58, .53, .48), clamp(m_step, 0.0, 1.0)) * walk_mul;
		float joint = 1.0 - smoothstep(.18, .57, walk_tex.r);
		float edge_sand = drift(p, min(p.y - .08, 1.88 - p.y), joint, grit);
		slab = mix(slab, sand * vec3(.99, .91, .86), (.61 + .26 * joint) * edge_sand);
		float oil_d = length((p - vec2(-4.85, 1.05)) * vec2(0.75, 1.45)) + (m - 0.5) * 0.32;
		if (oil_d < 0.88) {
			float oil_w = (1.0 - smoothstep(0.32, 0.88, oil_d)) * 0.62;
			slab = mix(slab, vec3(0.18, 0.17, 0.22) * walk_mul, oil_w);
			surf_rough = mix(0.82, 0.24, oil_w);
			surf_f0 = mix(0.028, 0.12, oil_w);
		} else {
			surf_rough = 0.82;
			surf_f0 = 0.028;
		}
		c = mix(c, slab, 0.88);
		n_local = walk_nrm * 0.90;

		// Only the old mortar bed shows through gaps in the physical curb.
		if (p.y > 1.72 && p.y < 1.88) {
			c = mix(c, vec3(.35, .32, .33) * road_mul, .62 * (1.0 - edge_sand));
		}

		for (int g_i = 0; g_i < 2; g_i++) {
			float gx = (g_i == 0) ? -1.45 : 7.35;
			vec2 dg = p - vec2(gx, 1.56);
			if (abs(dg.x) < 0.34 && abs(dg.y) < 0.18) {
				bool border = abs(dg.x) > 0.29 || abs(dg.y) > 0.14;
				bool slot = mod(floor((dg.x + 0.34) * 16.0), 2.0) < 1.0;
				c = border ? vec3(0.28, 0.26, 0.31) : (slot ? vec3(0.11, 0.11, 0.15) : vec3(0.34, 0.31, 0.35));
				n_local = vec3(0.0, 0.0, 1.0);
				surf_rough = 0.38;
				surf_f0 = 0.18;
			}
		}
	}

	// Wet damp asphalt rim & crisp dark mirror puddle (Threads of Time takoyaki-stand rain physics!)
	// Key physical rule: wet surfaces are DARKER than dry tarmac, with crisp shorelines & stretched warm shop reflections!
	if (shore < 1.24 && shore >= 1.0) {
		float damp = 1.0 - smoothstep(1.0, 1.24, shore);
		c *= mix(1.0, 0.56, damp);
		surf_rough = mix(surf_rough, 0.36, damp);
		surf_f0 = mix(surf_f0, 0.075, damp);
	}
	for (int i = 0; i < 64; i++) {
		vec4 t = tracks[i];
		vec2 off = p - t.xy;
		if (t.w > 0. && dot(off, off) < .078) {
			float k = abs(dot(off, vec2(sin(t.z), cos(t.z))));
			if (k < .116 * vehicle_scale) c *= 1. - .18 * t.w;
		}
	}
	if (shore < 1.0) {
		vec2 q = p * vec2(2.6, 15.5);
		float w1 = noise(q + vec2(clock * .42, 0.));
		float w2 = noise(q * .58 - vec2(clock * .26, clock * .12));
		float wave = w1 * .64 + w2 * .36;
		float wave_q = floor(wave * 6.0) / 6.0;
		// Crisp wet shoreline edge (no milky 32% cloud feather!)
		float depth_w = 1.0 - smoothstep(0.90, 1.0, shore);
		float rim_ring = smoothstep(0.84, 0.96, shore) * depth_w;

		// Deep coastal-twilight water mirror base (darker than asphalt so reflections POP!)
		vec3 water_base = mix(vec3(.13, .20, .27), vec3(.34, .47, .52), smoothstep(0.32, 0.85, wave_q));
		// Subtle warm shoreline meniscus highlight
		water_base = mix(water_base, vec3(.48, .44, .40), rim_ring * 0.45);

		// Vertically stretched warm amber reflection of Last Bus Noodles counter (x: 3.0..7.2) & lantern!
		float stall_bar = (1.0 - smoothstep(1.2, 2.5, abs(p.x - 5.15))) * smoothstep(3.0, 4.9, p.y);
		float lantern_bar = (1.0 - smoothstep(0.18, 0.65, abs(p.x - 6.75))) * smoothstep(3.2, 4.8, p.y);
		float ripple_chop = smoothstep(0.34, 0.72, wave + sin(p.y * 18.0 + clock * 1.4) * 0.14);
		vec3 noodle_refl = vec3(0.95, 0.56, 0.22) * stall_bar * (0.14 + 0.34 * ripple_chop);
		vec3 lantern_refl = vec3(1.00, 0.64, 0.26) * lantern_bar * (0.18 + 0.38 * ripple_chop);
		// Tiny crisp sunset glint only on wave crests (never blowing out into bloom mush!)
		vec3 crest_glint = vec3(0.96, 0.82, 0.58) * smoothstep(0.76, 0.88, wave) * 0.22;

		c = mix(c * 0.54, water_base, depth_w * 0.92);
		extra_refl = (noodle_refl + lantern_refl + crest_glint) * depth_w;
		n_local = vec3((w1 - 0.5) * 0.34, (w2 - 0.5) * 0.34, 1.0);
		surf_rough = mix(0.32, 0.24, depth_w);
		surf_f0 = mix(0.06, 0.10, depth_w);

		for (int i = 0; i < 10; i++) {
			vec4 a = wakes[i];
			float d = length(p - a.xy);
			if (abs(d - a.z) < .055 && a.w > 0.) {
				c = mix(c, vec3(1., .98, .85), a.w);
			}
		}
	}

	vec2 arm = vec2(cos(car.z), -sin(car.z));
	vec2 delta = p - car.xy - vec2(.16, .08);
	vec2 sd = abs(vec2(dot(delta, arm), dot(delta, vec2(-arm.y, arm.x)))) - vec2(2.33, 1.09) * vehicle_scale;
	float ao = 1. - smoothstep(.0, .48, max(sd.x, sd.y));
	ao = max(ao, 1. - smoothstep(.22, .41, length((p - feet) * vec2(1., 1.38))));
	for (int i = 0; i < 3; i++) {
		ao = max(ao, 1. - smoothstep(.22, .46, length((p - residents[i]) * vec2(1., 1.38))));
	}
	ao = max(ao, (1. - smoothstep(.0, 1., p.y + 1.)) * (1. - smoothstep(3.6, 5.3, abs(p.x + 6.4))));
	c = mix(c, c * vec3(.40, .42, .56), ao);

	detail_n = n_local;
	ALBEDO = pow(max(c, vec3(0.)), vec3(2.05));
	EMISSION = ALBEDO * hd2d_hemisphere_ambient(vec3(0.0, 1.0, 0.0)) + extra_refl;
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n_w = normalize(vec3(detail_n.x * 0.28, 1.0, detail_n.y * 0.28));

	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = max(dot(n_w, light_w), 0.0);
		DIFFUSE_LIGHT += HD2D_SUN_COLOR * ATTENUATION * (0.14 + 0.88 * ndl);
		SPECULAR_LIGHT += min(hd2d_pbr_specular(n_w, light_w, view_w, surf_rough, surf_f0, HD2D_SUN_COLOR, ATTENUATION) * 0.36, vec3(0.28));
	} else {
		DIFFUSE_LIGHT += hd2d_point_diffuse(n_w, light_w, LIGHT_COLOR, ATTENUATION, 0.88);
		SPECULAR_LIGHT += min(hd2d_pbr_specular(n_w, light_w, view_w, surf_rough, surf_f0, LIGHT_COLOR, ATTENUATION) * 0.22, vec3(0.26));
	}
}
