shader_type spatial;
render_mode unshaded, cull_disabled;
// What a creature carried, once it flies or lies about by itself: the picture on a slab. How it is turned to the sun sets one of four tones.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform float edge = 0.0;      // 1 the rim and the inside, plain dark iron
uniform float hit = 0.0;
varying vec3 out_way;

void vertex() {
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(sheet, UV);
	if (c.a < 0.5) discard;
	c.rgb = mix(c.rgb, vec3(0.085, 0.026, 0.035) + c.rgb * 0.10, edge);
	float sun = dot(FRONT_FACING ? out_way : -out_way, normalize(vec3(0.74, 0.50, 0.45)));
	ALBEDO = c.rgb * mix(vec3(0.52, 0.48, 0.66), vec3(1.10, 1.06, 1.0), floor(smoothstep(-0.3, 0.8, sun) * 3.0 + 0.5) / 3.0) * (1.0 + 0.9 * min(hit, 0.0));
}
