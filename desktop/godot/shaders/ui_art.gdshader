shader_type canvas_item;
// Interface pictures keep the scene's pixel size: hard pixels, soft only where a window pixel straddles two.
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec2 grid = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * grid - 0.5;
	vec2 f = clamp((fract(p) - 0.5) / max(fwidth(p), vec2(1e-4)) + 0.5, 0.0, 1.0);
	COLOR = texture(TEXTURE, (floor(p) + 0.5 + f) * TEXTURE_PIXEL_SIZE) * tone;
}
