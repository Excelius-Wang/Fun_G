shader_type spatial;
render_mode ambient_light_disabled;

// Oldshore Scheme T-2: PBR-Lit Bespoke 32-Bit HD-2D Architectural Facade & Roof Shader
// Enables real GGX PBR specular sheen on corrugated metal roofs & glazing + warm Hemisphere GI bounce!
#include "res://shaders/hd2d_light.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D normal_tex : filter_nearest, repeat_enable;
uniform sampler2D emission_tex : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float emission_strength = 0.85;
uniform float normal_strength = 0.42;
uniform vec4 sight = vec4(0., 100., 0., 0.);
uniform vec3 up_axis;

varying vec3 world_pos;
varying vec3 w_norm;
varying vec3 w_tang;
varying vec3 w_bitang;
varying vec3 detail_n;
varying float mat_rough;
varying float mat_f0;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 ref_u = abs(w_norm.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	w_tang = normalize(cross(ref_u, w_norm));
	if (abs(w_norm.y) > 0.7) {
		w_tang = normalize(vec3(1.0, 0.0, 0.0));
	}
	w_bitang = normalize(cross(w_norm, w_tang));
}

void fragment() {
	if (world_pos.z > 8.5 && world_pos.z > sight.y + 0.55 && sight.y < 10.0) {
		vec2 screen = vec2(world_pos.x, dot(world_pos, up_axis));
		vec2 offset = screen - vec2(sight.x, sight.y * up_axis.z + 0.76);
		vec2 segment = sight.zw * vec2(1.0, up_axis.z);
		float t = clamp(dot(offset, segment) / max(0.001, dot(segment, segment)), -1.0, 1.0);
		bool driving = dot(segment, segment) > 0.001;
		vec2 local_pos = (offset - segment * t) * (driving ? vec2(1.0, 0.94) : vec2(1.42, 1.0));
		float edge = length(local_pos) - (driving ? 1.60 : 1.12);
		vec2 grid = mod(floor(screen * 32.0), 2.0);
		float pattern = mod(grid.x + grid.y, 2.0) * 0.5 + grid.y * 0.25;
		if (edge < 0.42 * pattern) discard;
	}

	vec2 q = UV * uv_scale;
	vec4 tex = texture(albedo_tex, q);
	if (tex.a < 0.45) {
		discard;
	}
	vec3 n_sample = texture(normal_tex, q).rgb * 2.0 - 1.0;
	vec3 em_sample = texture(emission_tex, q).rgb;

	vec3 col = tex.rgb;
	if (world_pos.y > 0.01 && world_pos.y < 0.42 && abs(w_norm.y) < 0.5) {
		float dust = (1.0 - smoothstep(0.02, 0.42, world_pos.y)) * 0.16;
		col = mix(col, vec3(0.24, 0.17, 0.13), dust);
	}

	// Roofs (upward-facing corrugated sheet metal) catch richer satin sunset specular than matte walls
	bool is_roof = w_norm.y > 0.65;
	mat_rough = is_roof ? 0.44 : 0.74;
	mat_f0 = is_roof ? 0.12 : 0.04;
	detail_n = n_sample;

	ALBEDO = col;
	EMISSION = col * hd2d_hemisphere_ambient(w_norm) + em_sample * emission_strength;
}

void light() {
	vec3 light_w = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n_w = normalize(w_norm + (w_tang * detail_n.x + w_bitang * (-detail_n.y)) * normal_strength);

	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = max(dot(n_w, light_w), 0.0);
		// Smooth physical diffuse (removes stepped cartoon bands on 3D architecture -> silky Threads of Time look!)
		DIFFUSE_LIGHT += HD2D_SUN_COLOR * ATTENUATION * (0.06 + 0.94 * ndl);
		SPECULAR_LIGHT += hd2d_pbr_specular(n_w, light_w, view_w, mat_rough, mat_f0, HD2D_SUN_COLOR, ATTENUATION) * 0.55;
	} else {
		DIFFUSE_LIGHT += hd2d_point_diffuse(n_w, light_w, LIGHT_COLOR, ATTENUATION, 0.85);
		SPECULAR_LIGHT += hd2d_pbr_specular(n_w, light_w, view_w, mat_rough, mat_f0, LIGHT_COLOR, ATTENUATION) * 0.25;
	}
}
