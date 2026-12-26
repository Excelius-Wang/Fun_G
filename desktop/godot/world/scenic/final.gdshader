shader_type canvas_item;
// To the window: sharp pixels, then lamp glow and a shallow depth of field at full resolution.
uniform sampler2D pixels : filter_linear, repeat_disable;
uniform sampler2D soft : filter_linear, repeat_disable;
uniform sampler2D glow : filter_linear, repeat_disable;
uniform vec2 grid = vec2(1408.0, 792.0);
uniform float strength = 1.0;
uniform float shallow = 1.0;               // how much of the depth of field; 0 leaves the top and the bottom of the picture sharp

void fragment() {
	vec2 p = UV * grid;
	vec2 span = max(fwidth(p), vec2(1e-4));
	vec2 f = fract(p);
	vec2 q = floor(p) + clamp((f - 0.5) / span + 0.5, 0.0, 1.0) - 0.5 + 0.5;
	vec2 o = clamp((f - 0.5) / span * 1.0, -0.5, 0.5);
	vec3 c = texture(pixels, (floor(p) + 0.5 + o) / grid).rgb;
	float blur = smoothstep(0.80, 1.0, UV.y) * 0.95 + smoothstep(0.10, 0.0, UV.y) * 0.45;
	c = mix(c, texture(soft, UV).rgb, clamp(blur * strength * shallow, 0.0, 1.0));
	vec3 g = texture(glow, UV).rgb;
	COLOR = vec4(1.0 - (1.0 - c) * (1.0 - g * 0.38 * strength), 1.0);
}
