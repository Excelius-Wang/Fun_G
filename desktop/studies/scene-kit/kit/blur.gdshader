shader_type canvas_item;
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 dir = vec2(1.0, 0.0);
uniform vec2 grid = vec2(352.0, 198.0);
uniform float gate = 0.0;

void fragment() {
	vec3 s = vec3(0.0);
	float t = 0.0;
	for (int i = -7; i <= 7; i++) {
		float w = exp(-float(i * i) / 18.0);
		vec3 c = texture(src, UV + dir * float(i) / grid).rgb;
		if (gate > 0.0) c *= smoothstep(gate, gate + 0.36, max(c.r, max(c.g, c.b) * 0.96) - 0.25 * min(c.r, min(c.g, c.b)));
		s += c * w;
		t += w;
	}
	COLOR = vec4(s / t, 1.0);
}
