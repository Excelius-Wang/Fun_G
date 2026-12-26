shader_type spatial;
render_mode unshaded, cull_disabled;
// A drawn beast in the scene: one picture out of a sheet. At rest one pixel of it is one pixel of the scene.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec2 grid = vec2(1.0);
uniform float index = 0.0;
uniform float foot = 0.9;      // where the feet stand in the picture, from its top
uniform vec2 size = vec2(640.0, 540.0);
uniform float lift = 0.0;      // everything above the shins rises (or sinks, below 0) by so many whole pixels
uniform vec2 shins = vec2(0.80, 0.885);   // only these rows give way, between the claws and the feet
uniform vec4 planted = vec4(0.0);         // what stands on the ground by itself and does not breathe: left, top, right, bottom in pixels
uniform float lean = 0.0;      // pixels at the top
uniform float shift = 0.0;     // pixels to the side
uniform float sunk = 0.0;      // pixels it still lies in the salt
uniform float hit = 0.0;       // 1 white, -1 black
uniform float quarter = 0.0;   // turned over by so many quarter turns, clockwise, about the middle of the cell
uniform vec3 shade : source_color = vec3(0.36, 0.34, 0.62);
uniform vec3 tint = vec3(1.0);              // the light it stands in. The drawing itself is by day
uniform vec4 glass = vec4(0.0);            // a pane that lets a light behind it through: middle and half size, in pixels of the picture
uniform vec3 behind = vec3(0.0);           // that light

void fragment() {
	vec2 p = floor(UV * size) + 0.5;
	float ground = floor(foot * size.y);
	if (sunk > 0.0 && p.y > ground) discard;
	p.x -= shift;
	p.y -= sunk;
	bool fixed_part = p.x > planted.x && p.x < planted.z && p.y > planted.y && p.y < planted.w;
	p.x -= floor(lean * clamp((ground - p.y) / ground, 0.0, 1.0) + 0.5);
	vec2 give = floor(shins * size.y);
	float top = give.x - lift;
	if (!fixed_part) {
		if (p.y < top) p.y += lift;
		else if (p.y < give.y) p.y = give.x + floor((p.y - top) * (give.y - give.x) / (give.y - top)) + 0.5;
	}
	float high = p.y;
	vec2 middle = floor(size * 0.5);
	vec2 d = p - middle;
	p = middle + (abs(quarter) > 1.5 ? -d : quarter > 0.5 ? vec2(d.y, -d.x) : quarter < -0.5 ? vec2(-d.y, d.x) : d);
	vec2 uv = p / size;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) discard;
	vec2 cell = vec2(mod(index, grid.x), floor(index / grid.x));
	vec4 c = texture(sheet, (cell + uv) / grid);
	if (c.a < 0.5) discard;
	float low = smoothstep(0.30, 0.0, (ground - high) / ground);
	c.rgb = mix(c.rgb, c.rgb * mix(vec3(1.0), shade * 1.7, 0.55), floor(low * 4.0 + 0.5) / 4.0 * 0.6);
	c.rgb = mix(c.rgb, vec3(1.0, 0.96, 0.86), max(hit, 0.0) * 0.85);
	c.rgb *= tint;
	if (glass.z > 0.0 && length((p - glass.xy) / glass.zw) < 1.0) c.rgb += behind;
	ALBEDO = c.rgb * (1.0 + 0.9 * min(hit, 0.0));
}
