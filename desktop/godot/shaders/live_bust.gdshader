shader_type canvas_item;
// Oldshore Scheme P-2: Clean Static v4 HD Dialogue Bust Shader
// Zero geometric warping, zero synthetic blink/mouth patches — pure Persona 5 / Octopath-grade
// razor-sharp anime portrait presentation with silky 0.18s expression crossfade & twilight rim harmony.

uniform sampler2D prev_tex : source_color, filter_linear, repeat_disable;
uniform float crossfade = 1.0;
uniform float is_speaker = 1.0;
uniform float rim_side = -1.0;
uniform float enter_alpha = 1.0;

void fragment() {
	vec4 c_curr = texture(TEXTURE, UV);
	vec4 c_prev = texture(prev_tex, UV);
	vec4 col = mix(c_prev, c_curr, clamp(crossfade, 0.0, 1.0));

	// Subtle warm Greystone sunset edge highlight on active speaker
	float a_off = texture(TEXTURE, clamp(UV + vec2(rim_side * 0.006, -0.004), vec2(0.002), vec2(0.998))).a;
	float rim = clamp(col.a - a_off, 0.0, 1.0) * is_speaker * (1.0 - smoothstep(0.70, 0.96, UV.y));
	col.rgb += vec3(0.42, 0.24, 0.08) * rim * 0.20;

	vec3 tint = mix(vec3(0.68, 0.70, 0.79), vec3(1.0, 1.0, 1.0), is_speaker);
	float alpha_tint = mix(0.94, 1.0, is_speaker);
	COLOR = vec4(col.rgb * tint, col.a * alpha_tint * enter_alpha);
}
