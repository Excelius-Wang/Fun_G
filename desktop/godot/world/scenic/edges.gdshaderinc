// Contact shade and lit outlines, worked out from the depth of the finished picture. For a grade that has common.gdshaderinc.
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;

float away(vec2 uv, mat4 inv) {
	vec4 p = inv * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	return -p.z / p.w;
}

// uv and e are the place on screen and one pixel of it, d its depth. ember is the colour the low sun draws along edges;
// it stands to the left, or to the right if mirrored.
vec3 edges(vec3 ink, vec2 uv, vec2 e, mat4 inv, float d, vec2 frag, vec3 ember, bool mirrored) {
	float l = away(uv - vec2(e.x, 0.0), inv);
	float r = away(uv + vec2(e.x, 0.0), inv);
	float t = away(uv - vec2(0.0, e.y), inv);
	float b = away(uv + vec2(0.0, e.y), inv);
	// Surface tilt from the nearer neighbour on each axis
	float gx = abs(r - d) < abs(d - l) ? r - d : d - l;
	float gy = abs(b - d) < abs(d - t) ? b - d : d - t;
	float occ = 0.0;
	float turn = hash1(floor(frag)) * 6.283;
	for (int i = 0; i < 12; i++) {
		float a = turn + float(i) * 2.399;
		float rad = 2.0 + float(i) * 2.4;
		vec2 o = vec2(cos(a), sin(a)) * rad;
		float here = away(uv + o * e, inv);
		float rise = (d + gx * o.x + gy * o.y) - here; // how far it stands proud of this plane
		occ += smoothstep(0.03, 0.22, rise) * (1.0 - smoothstep(0.7, 1.9, rise));
	}
	occ = floor(occ / 12.0 * 6.0 + 0.5 + bayer(frag) * 0.8) / 6.0;
	ink *= mix(vec3(1.0), vec3(0.40, 0.36, 0.50), clamp(occ * 1.05, 0.0, 0.76));
	// Rims: one warm pixel on the sunward outline, one dark pixel under an overhang
	float lum = dot(ink, vec3(0.3, 0.55, 0.15));
	float lit = mirrored ? r : l;
	float rim = smoothstep(0.25, 0.9, lit - d) + 0.8 * smoothstep(0.30, 1.0, t - d);
	ink += ember * min(rim, 1.0) * (0.05 + 0.55 * lum);
	float under = smoothstep(0.18, 0.6, d - t) + smoothstep(0.25, 0.8, d - lit);
	ink *= 1.0 - 0.30 * min(under, 1.0);
	return ink;
}
