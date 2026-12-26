shader_type canvas_item;
// The table by the bunk, one picture. Its lamp can go out; then only the window and what trembles in the cup are left.
uniform float lit = 1.0;            // the lamp
uniform float ember = 0.0;          // 1 the wick was blown out just now, 0 it is cold
uniform float hum = 0.0;            // how hard the ground shakes
uniform vec2 cup = vec2(367.8, 258.6);
uniform vec2 brim = vec2(36.0, 12.0);
uniform vec2 flame = vec2(608.0, 214.0);

void fragment() {
	vec2 size = vec2(704.0, 396.0);
	vec2 p = floor(UV * size) + 0.5;
	vec2 from = p;
	// The cup hops by a pixel, and what is in the box with it
	float hop = step(0.5, hum) * step(0.55, fract(TIME * 7.0));
	if (abs(p.x - cup.x) < 41.0 && p.y > 236.0 && p.y < 326.0) from.y += hop;
	vec2 r = (p - cup) / brim;
	float d = length(r);
	float ring = 0.0;
	if (d < 0.98) {
		ring = sin(d * 17.0 - TIME * 9.0) * hum * smoothstep(1.05, 0.55, d);
		from.y += floor(ring * 1.6 + 0.5);
	}
	vec3 ink = texture(TEXTURE, from / size).rgb;
	float l = dot(ink, vec3(0.30, 0.59, 0.11));
	float warm = clamp((ink.r - ink.b) * 2.6, 0.0, 1.0);
	bool outside = p.x > 341.0 && p.x < 525.0 && p.y < 153.0;
	vec2 q = mat2(vec2(0.9886, 0.1503), vec2(-0.1503, 0.9886)) * (p - vec2(182.5, 103.0));      // the picture card hangs askew
	bool card = abs(q.x + q.y * 0.02) < 68.0 && abs(q.y) < 40.5;
	// Where the flame was there is only glass now. The wires before it are darker than that and stay
	float gone = smoothstep(26.0, 15.0, length((p - flame) * vec2(1.0, 0.72)));
	// one sees the boards through it, and the window stands in it as a bent streak
	float pane = 0.15 + 0.05 * step(0.0, sin((p.y + 3.0) * 0.42)) + 0.42 * step(abs(p.x - flame.x + 10.0 + 0.011 * (p.y - flame.y) * (p.y - flame.y)), 1.6) * step(abs(p.y - flame.y), 15.0) + 0.20 * step(abs(p.x - flame.x - 13.0 - 0.008 * (p.y - flame.y) * (p.y - flame.y)), 0.9) * step(abs(p.y - flame.y), 11.0);
	l = mix(l, min(l, pane), gone);
	warm = mix(warm, 0.15, gone);
	vec3 dark = card ? mix(vec3(l), ink, 0.45) * vec3(0.50, 0.57, 0.86) : vec3(l) * mix(vec3(0.46, 0.52, 0.92), vec3(0.26, 0.31, 0.60), warm);
	if (abs(p.x - flame.x) < 2.0 && abs(p.y - flame.y - 9.0) < 5.0) dark = mix(vec3(0.05, 0.05, 0.09), vec3(1.0, 0.42, 0.14), ember * step(p.y, flame.y + 6.0));
	float curl = 608.0 + 3.0 * sin(p.y * 0.11 + TIME * 2.2) * smoothstep(108.0, 60.0, p.y) + 5.0 * sin(p.y * 0.045 + TIME * 1.1) * smoothstep(108.0, 20.0, p.y);
	dark += vec3(0.16, 0.18, 0.28) * ember * step(p.y, 108.0) * step(abs(p.x - curl), 0.5 + (108.0 - p.y) * 0.02) * smoothstep(20.0, 80.0, p.y);
	// Moonlight falls through the panes onto the table and into the cup
	float beam = smoothstep(60.0, 0.0, abs(p.x - 352.0 + (p.y - 230.0) * 0.55)) * step(216.0, p.y);
	dark *= 1.0 + 0.9 * floor(beam * 5.0) / 5.0;
	if (outside) dark = ink * 1.12;
	float near = exp(-length((p - flame) * vec2(1.0, 1.25)) / 190.0);
	float burn = 1.0 + 0.05 * sin(TIME * 7.3) * near + 0.04 * sin(TIME * 13.1) * near;
	ink = mix(dark, ink * burn, lit);
	if (d < 0.98) {
		// rings broken by the dents of the cup, brighter where the moon comes from
		float side = 0.5 - 0.5 * r.x;
		float crest = step(0.55 + 0.30 * sin(r.x * 9.0 + r.y * 5.0 + TIME * 1.7) - 0.25 * side, ring) * mix(0.35, 0.95, side);
		crest *= step(0.42, 0.5 + 0.5 * sin(atan(r.y, r.x) * 2.0 + 1.1 + d * 2.0));      // two arcs with gaps, no target
		ink = mix(ink, mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.82, 0.5), lit * 0.6), crest * 0.85);
	}
	vec2 c = UV - 0.5;
	ink *= 1.0 - 0.45 * smoothstep(0.35, 0.75, length(c));
	COLOR = vec4(ink, 1.0);
}
