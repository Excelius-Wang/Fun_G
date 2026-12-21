shader_type spatial;
render_mode ambient_light_disabled;
// Oldshore Scheme T-2: PBR-Lit Smooth-Shaded HD-2D Architecture & Vehicle Shader
// Enables real GGX PBR specular on metal roofs, armored vehicle panels & glass + Hemisphere GI bounce!
#include "res://shaders/hd2d_light.gdshaderinc"
#include "res://shaders/weather.gdshaderinc"

uniform vec4 sight = vec4(0., 100., 0., 0.);
uniform vec3 up_axis;
uniform sampler2D tex_brick : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_brick : filter_nearest, repeat_enable;
uniform sampler2D tex_metal : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_metal : filter_nearest, repeat_enable;
uniform sampler2D tex_wood : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_wood : filter_nearest, repeat_enable;
uniform sampler2D tex_concrete : source_color, filter_nearest, repeat_enable;
uniform sampler2D nrm_concrete : filter_nearest, repeat_enable;

varying vec3 world;
varying vec3 lnorm;
varying vec3 w_norm;
varying vec3 w_tang;
varying vec3 w_bitang;
varying vec2 panel_uv;
varying vec3 detail_n;
varying float mat_rough;
varying float mat_f0;

void vertex() {
	lnorm = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	w_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 ref_u = abs(w_norm.y) > 0.7 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	w_tang = normalize(cross(ref_u, w_norm));
	w_bitang = normalize(cross(w_norm, w_tang));
	// Box tops span Z then X. Front panels span X then Y, from the bottom up.
	// Convert the block elevation stretch back to metres before tiling.
	float rise = length(MODEL_MATRIX[1].xyz);
	panel_uv = abs(NORMAL.y) > 0.7 ? UV.yx : vec2(UV.x, -UV.y * rise);
}

void fragment() {
	if (world.z > 8.5 && world.z > sight.y + .55 && sight.y < 10.) {
		vec2 screen = vec2(world.x, dot(world, up_axis));
		vec2 offset = screen - vec2(sight.x, sight.y * up_axis.z + .76);
		vec2 segment = sight.zw * vec2(1., up_axis.z);
		float t = clamp(dot(offset, segment) / max(.001, dot(segment, segment)), -1., 1.);
		bool driving = dot(segment, segment) > .001;
		vec2 local_pos = (offset - segment * t) * (driving ? vec2(1., .94) : vec2(1.42, 1.));
		float edge = length(local_pos) - (driving ? 1.60 : 1.12);
		vec2 grid = mod(floor(screen * 32.), 2.);
		float pattern = mod(grid.x + grid.y, 2.) * .5 + grid.y * .25;
		if (edge < .42 * pattern) discard;
	}

	vec3 an = abs(lnorm);
	bool is_top = an.y > 0.65;
	vec2 tile_uv = panel_uv / 3.2; // 128 native art pixels at 40 px/m
	// Parts.Finish, packed in opaque vertex alpha to keep each building in one batch.
	int finish = int(round((1.0 - COLOR.a) * 16.0));

	vec3 base_col = COLOR.rgb;
	float luma = dot(base_col, vec3(0.299, 0.587, 0.114));
	float sat = max(base_col.r, max(base_col.g, base_col.b)) - min(base_col.r, min(base_col.g, base_col.b));
	bool is_window = finish == 6 || (finish == 0 && COLOR.r > 0.98 && COLOR.g > 0.77 && (COLOR.b < 0.48 || COLOR.g > 0.92));

	vec3 toned = base_col;
	if (!is_window) {
		toned = pow(max(base_col, vec3(0.001)), vec3(0.95));
	}

	vec3 mat_tex = vec3(0.86);
	vec3 n_sample = vec3(0.5, 0.5, 1.0);
	float tex_strength = 0.62;
	mat_rough = 0.78;
	mat_f0 = 0.04;

	if (is_window) {
		tex_strength = 0.0;
		mat_rough = 0.16;
		mat_f0 = 0.14;
	} else if (finish == 1) {
		mat_tex = texture(tex_metal, tile_uv).rgb;
		n_sample = texture(nrm_metal, tile_uv).rgb;
		tex_strength = 0.59;
		mat_rough = 0.44;
		mat_f0 = 0.12;
	} else if (finish == 2) {
		mat_tex = texture(tex_wood, tile_uv).rgb;
		n_sample = texture(nrm_wood, tile_uv).rgb;
		tex_strength = 0.58;
	} else if (finish == 3 || finish == 4) {
		mat_tex = texture(tex_concrete, tile_uv).rgb;
		n_sample = texture(nrm_concrete, tile_uv).rgb;
		tex_strength = finish == 3 ? 0.60 : 0.14;
		if (finish == 4) n_sample = mix(vec3(0.5, 0.5, 1.0), n_sample, 0.16);
	} else if (finish == 5) {
		tex_strength = 0.0;
		mat_rough = 0.43;
		mat_f0 = 0.09;
	} else if (sat > 0.45 && COLOR.r > 0.72) {
		mat_tex = texture(tex_concrete, tile_uv).rgb;
		n_sample = texture(nrm_concrete, tile_uv).rgb;
		tex_strength = 0.30;
		mat_rough = 0.42;
		mat_f0 = 0.10;
	} else if (luma > 0.74 && sat < 0.28) {
		mat_tex = texture(tex_concrete, tile_uv).rgb;
		n_sample = texture(nrm_concrete, tile_uv).rgb;
		tex_strength = 0.42;
		mat_rough = 0.80;
	} else if (is_top && sat < 0.29 && COLOR.r >= COLOR.b - 0.02 && luma >= 0.34) {
		// Unmarked pale masonry tops use the concrete texture.
		mat_tex = texture(tex_concrete, tile_uv).rgb;
		n_sample = texture(nrm_concrete, tile_uv).rgb;
		tex_strength = 0.56;
		mat_rough = 0.80;
		mat_f0 = 0.032;
	} else if (is_top) {
		mat_tex = texture(tex_metal, tile_uv).rgb;
		n_sample = texture(nrm_metal, tile_uv).rgb;
		tex_strength = 0.72;
		mat_rough = 0.44;
		mat_f0 = 0.12;
	} else if (COLOR.r > COLOR.b + 0.09 && luma > 0.12 && luma < 0.66) {
		mat_tex = texture(tex_brick, tile_uv).rgb;
		n_sample = texture(nrm_brick, tile_uv).rgb;
		tex_strength = 0.78;
		mat_rough = 0.86;
	} else if (COLOR.b >= COLOR.r - 0.04 && luma > 0.12 && luma < 0.74) {
		mat_tex = texture(tex_metal, tile_uv).rgb;
		n_sample = texture(nrm_metal, tile_uv).rgb;
		tex_strength = 0.68;
		mat_rough = 0.38;
		mat_f0 = 0.14;
	} else if (COLOR.r > COLOR.b + 0.03 && luma >= 0.38 && luma < 0.85) {
		mat_tex = texture(tex_wood, tile_uv).rgb;
		n_sample = texture(nrm_wood, tile_uv).rgb;
		tex_strength = 0.72;
		mat_rough = 0.82;
	} else if (luma > 0.12) {
		mat_tex = texture(tex_concrete, tile_uv).rgb;
		n_sample = texture(nrm_concrete, tile_uv).rgb;
		tex_strength = 0.60;
		mat_rough = 0.82;
	} else {
		tex_strength = 0.25;
		mat_rough = 0.48;
		mat_f0 = 0.10;
	}

	// A sliver of a trim piece should not be an entire mortar or lap joint.
	if (!is_window && finish == 0) {
		float size_weight = smoothstep(0.04, 0.21, min(UV2.x, abs(UV2.y)));
		tex_strength *= mix(0.16, 1.0, size_weight);
		n_sample = mix(vec3(0.5, 0.5, 1.0), n_sample, size_weight);
	}
	vec3 detail_mul = mix(vec3(1.0), mat_tex / 0.85, tex_strength);
	vec3 ink = toned * detail_mul;

	// Parts marks outdoor faces with a negative UV2 height. The vehicle, task
	// props and sheltered parts of the same building batch never take this path.
	if (UV2.y < 0.0 && !is_window && !is_top) {
		vec3 pos = floor(world * 40.0) / 40.0;
		vec2 wall = vec2(pos.x + pos.z * .83, pos.y);
		float bloom = noise(wall * vec2(.76, .92));
		float flake = noise(wall * 6.6);
		if (finish == 0 || finish == 1 || finish == 3 || finish == 5) {
			float patina = floor((.72 * bloom + .28 * flake) * 6.0) / 6.0;
			float run = noise(wall * vec2(11.3, .61) + vec2(2.3, .8));
			float rust = smoothstep(.67, .86, run) * smoothstep(.38, .68, bloom);
			ink *= .89 + .24 * patina;
			ink = mix(ink, vec3(.47, .26, .18) * detail_mul, rust * .30);
		}
		if (world.y > .02 && world.y < .64) {
			float dust = (1.0 - smoothstep(.02, .44, pos.y)) * (.35 + .37 * flake);
			ink = mix(ink, vec3(.62, .41, .28) * detail_mul, dust);
			float tide = .31 + .22 * bloom + .10 * (flake - .5);
			float salt = 1.0 - smoothstep(.018, .104, abs(pos.y - tide));
			salt *= smoothstep(.24, .31, pos.y) * (1.0 - smoothstep(.55, .64, pos.y));
			salt *= smoothstep(.29, .66, flake + .36 * (bloom - .5));
			ink = mix(ink, vec3(.89, .85, .76), .50 * salt);
		}
	}

	detail_n = n_sample * 2.0 - 1.0;

	ALBEDO = pow(clamp(ink, vec3(0.0), vec3(1.0)), vec3(2.05));
	EMISSION = ALBEDO * hd2d_hemisphere_ambient(w_norm);
	if (is_window) {
		EMISSION += finish == 6 ? ALBEDO * vec3(0.78, 0.58, 0.34) : vec3(0.46, 0.22, 0.045);
	}
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n_w = normalize(w_norm + (w_tang * detail_n.x + w_bitang * (-detail_n.y)) * 0.36);

	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = max(dot(n_w, light_w), 0.0);
		DIFFUSE_LIGHT += HD2D_SUN_COLOR * ATTENUATION * (0.06 + 0.94 * ndl);
		SPECULAR_LIGHT += hd2d_pbr_specular(n_w, light_w, view_w, mat_rough, mat_f0, HD2D_SUN_COLOR, ATTENUATION) * 0.52;
	} else {
		DIFFUSE_LIGHT += hd2d_point_diffuse(n_w, light_w, LIGHT_COLOR, ATTENUATION, 0.85);
		SPECULAR_LIGHT += hd2d_pbr_specular(n_w, light_w, view_w, mat_rough, mat_f0, LIGHT_COLOR, ATTENUATION) * 0.30;
	}
}
