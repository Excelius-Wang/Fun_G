shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Hand-drawn rules for each material, evaluated on a pixel grid fixed to the face.
#include "common.gdshaderinc"
uniform vec4 cut = vec4(0.0, -99.0, 0.0, 0.0); // person behind a roof: x, y, z, on
uniform vec3 dirt = vec3(0.80, 0.60, 0.45);      // what the wind has laid on everything
uniform float netting = 0.7;      // how far the steps of light run into one another in a net of dots; in the dark the net would show
uniform float hit = 0.0;   // 1 while a blow lands: the whole thing goes white for a frame or two, -1 black
varying flat vec4 tag;
varying vec2 size;
varying vec3 wp;
varying vec3 wn;
varying float ripple;
varying flat float thin;   // hung cloth lets the sun through

void vertex() {
	tag = CUSTOM0;
	size = UV2;
	ripple = 0.0;
	thin = 0.0;
	float how = floor(CUSTOM0.w);           // 1 hung cloth, 2 rooted plant, 3 slack line
	if (how > 0.5) {
		float give = CUSTOM0.w - how;       // metres this corner can be blown
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float g = wind(at.xz);
		float along = dot(at.xz, WAY);
		vec3 d;
		if (how < 1.5) {
			// Waves run down the wind and the loose edge lifts
			ripple = g * sin(along * 5.0 + at.y * 2.6 - blown * 2.4);
			d = vec3(WAY.x, 0.0, WAY.y) * (0.75 * g + 0.45 * ripple) + vec3(0.0, 0.45 * g + 0.40 * ripple, 0.0);
			ripple *= smoothstep(0.0, 0.08, give);
			thin = 1.0 - max(NORMAL.y, 0.0);
		} else if (how < 2.5) {
			d = vec3(WAY.x, 0.0, WAY.y) * (0.95 * g + 0.30 * g * sin(blown * 1.7 + at.x * 3.0 + at.z * 2.0));
			vec2 off = at.xz - walker.xz;   // stalks part round whoever walks through
			float near = (1.0 - smoothstep(0.15, 0.70, length(off))) * step(abs(at.y - walker.y), 1.2);
			d.xz += normalize(off + vec2(0.001)) * near * 0.9;
			d.y = -0.30 * g * g - 0.45 * near;
		} else {
			d = vec3(WAY.x, 0.35, WAY.y) * g * (0.5 + 0.5 * sin(clock * 2.1 + at.x * 0.18));
		}
		VERTEX += (vec4(d * give, 0.0) * MODEL_MATRIX).xyz;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	int m = int(tag.x + 0.5);
	float s = tag.y;
	float wear = tag.z;
	vec2 px = max(max(abs(dFdx(UV)), abs(dFdy(UV))), vec2(1.0 / DENSITY));
	vec2 q = (floor(UV / px) + 0.5) * px;
	vec2 big = size / px; // face size in pixels
	vec4 e = vec4(UV.x, size.x - UV.x, UV.y, size.y - UV.y) / px.xxyy; // left, right, bottom, top
	float d0 = hash1(floor(UV / px) + s * 17.0);
	float n1 = fbm(q * 2.6 + s * 3.1);
	float n2 = vnoise(q * vec2(9.0, 9.0) + s * 5.3);
	float world_n = fbm(floor(wp.xz * 28.0) / 28.0 * 1.1 + 3.0);
	vec3 c = COLOR.rgb;
	float t = 0.0;
	float glow = 0.0;
	float rough_mask = 0.0;
	bool top = wn.y > 0.72;
	float line = step(4.0, min(big.x, big.y));

	if (m == 1) { // dressed grey stone
		t = (floor(n1 * 5.0) / 5.0 - 0.45) * 0.55 + step(0.90, d0) * 0.22 - step(d0, 0.07) * 0.28;
		float vein = abs(vnoise(q * vec2(1.7, 4.1) + s) - 0.5);
		t -= (1.0 - step(0.018, vein)) * 0.35 * step(0.5, n1);
		c = mix(c, c * vec3(1.12, 1.0, 0.86), step(0.62, vnoise(q * 1.3 + s * 2.0)) * 0.5);
	} else if (m == 2) { // brick
		t = (n2 - 0.5) * 0.35 + step(0.93, d0) * 0.25 - step(d0, 0.10) * 0.30;
	} else if (m == 3) { // board, grain along the longer side
		vec2 g = size.y > size.x ? q.yx : q.xy;
		vec2 gs = size.y > size.x ? size.yx : size.xy;
		float grain = vnoise(vec2(g.x * 1.4, g.y * 24.0) + s * 9.0);
		t = (floor(grain * 4.0) / 4.0 - 0.42) * 0.55 + (vnoise(vec2(g.x * 0.9, s)) - 0.5) * 0.3;
		vec2 k = vec2(fract(s * 0.37) * gs.x, gs.y * 0.5);
		float knot = length((g - k) * vec2(0.7, 1.6));
		t -= (1.0 - step(0.035, knot)) * 0.5 * step(0.09, gs.y);
		float ends = min(g.x, gs.x - g.x);
		t -= (1.0 - step(0.03, ends)) * 0.35;
		if (gs.x > 0.6 && gs.y > 0.10 && abs(ends - 0.08) < 0.012 && abs(g.y - gs.y * 0.5) < 0.012) t = -0.8;
		c = mix(c, vec3(0.56, 0.52, 0.54), 0.22 * wear * step(0.55, n1));
	} else if (m == 4 || m == 14) { // painted or bronze plate
		t = (floor(n1 * 4.0) / 4.0 - 0.4) * 0.30;
		float drip = vnoise(vec2(q.x * 13.0, q.y * 0.9) + s * 4.0);
		// Paint goes first along seams and edges. The middle of a big plate stays whole, so the eye has somewhere to rest
		float edge = min(min(e.x, e.y), min(e.z, e.w));
		float broad = smoothstep(0.12, 0.60, min(size.x, size.y));
		float calm = hash1(vec2(s, 3.3));
		float seam = 0.34 * exp(-edge * px.x * 10.0) - 0.13 - 0.09 * calm;
		float chip = fbm(q * mix(5.2, 3.9, broad) + s * 7.7) + mix(0.22 * exp(-edge * 0.35), seam, broad);
		float bare = step(1.02 - 0.46 * wear, chip);
		float halo = step(0.97 - 0.46 * wear, chip) - bare;
		if (m == 4) {
			c = mix(c, mix(vec3(0.42, 0.20, 0.15), vec3(0.66, 0.33, 0.18), step(0.5, n2)), bare);
			t = mix(t, (n2 - 0.5) * 0.7, bare) + halo * 0.35;
			c = mix(c, vec3(0.55, 0.29, 0.20), smoothstep(0.70, 0.84, drip) * step(0.35, wear) * mix(0.55, 0.42 * step(0.35, calm), broad) * (1.0 - bare));
		} else {
			t += (vnoise(q * vec2(3.0, 14.0) + s) - 0.4) * 0.5;
			c = mix(c, vec3(0.34, 0.55, 0.50), bare * 0.7);
		}
	} else if (m == 5) { // bare steel, rust bloom
		t = (floor(n1 * 5.0) / 5.0 - 0.45) * 0.6;
		c = mix(c, vec3(0.60, 0.31, 0.19), step(0.60 - 0.25 * wear, n2 * 0.5 + n1 * 0.5) * 0.7 * step(0.2, wear));
		t += step(0.94, d0) * 0.2;
	} else if (m == 6) { // fluted iron
		float sheet = (floor(vnoise(q * vec2(0.9, 0.6) + s * 2.0) * 4.0) / 4.0 - 0.4) * 0.28;
		float run = vnoise(vec2(q.x * 7.5, q.y * 0.55) + s * 3.0);
		// Rust climbs from the lower edge, where water sat, and creeps in from the laps
		float low = 1.0 - smoothstep(0.0, 0.75, q.y);
		float lap = exp(-min(e.x, e.y) * px.x * 12.0) + 0.7 * exp(-e.w * px.y * 9.0);
		float rust = fbm(q * vec2(3.0, 1.3) + s * 6.0) + 0.34 * low * low + 0.15 * run + 0.10 * lap - 0.10;
		float k = 0.99 - 0.44 * wear;
		float bare = step(k, rust);
		float halo = step(k - 0.045, rust) - bare;
		t = sheet + halo * -0.25;
		c = mix(c, c * vec3(0.86, 0.80, 0.78), smoothstep(0.55, 0.75, run) * 0.6);
		vec3 ox = mix(vec3(0.39, 0.19, 0.17), vec3(0.70, 0.34, 0.17), floor(n2 * 3.0) / 2.0);
		c = mix(c, ox, bare);
		vec2 b = vec2(mod(q.x, 0.38) - 0.095, min(abs(q.y - 0.10), min(abs(size.y - q.y - 0.12), abs(q.y - size.y * 0.5))));
		if (abs(b.x) < 0.012 && b.y < 0.014) t = 0.9;
		else if (abs(b.x) < 0.03 && b.y < 0.04 && b.y > 0.0) c = mix(c, vec3(0.36, 0.18, 0.16), 0.55);
		if (e.z < 1.0) t = 0.45;
	} else if (m == 7) { // canvas and cloth
		float fold = sin(q.x * 9.0 + 3.0 * vnoise(q * 1.6 + s) + s);
		t = floor(fold * 2.0) / 2.0 * 0.16 + (n1 - 0.5) * 0.4;
		float weave = mod(floor(UV.x / px.x) + floor(UV.y / px.y), 2.0);
		t += (weave - 0.5) * 0.06 + ripple * 0.42;
	} else if (m == 8) { // rubber
		t = (n2 - 0.5) * 0.4;
		c = mix(c, vec3(0.60, 0.48, 0.42), step(0.63, n1) * 0.35);
	} else if (m == 9) { // lime plaster, broken edge over whatever lies behind
		float gone = fbm(q * 1.7 + s * 2.0) + 0.20 * vnoise(q * 9.0 + s);
		float rim = min(min(e.x, e.y), min(e.z, e.w));
		gone += 0.30 * exp(-rim * 0.10);
		float k = 1.03 - 0.50 * wear;
		if (gone > k) discard;
		vec2 up = vec2(-px.x, px.y);
		vec2 q2 = q + up * 1.3, q3 = q - up * 1.3;
		float g2 = fbm(q2 * 1.7 + s * 2.0) + 0.20 * vnoise(q2 * 9.0 + s) + 0.30 * exp(-rim * 0.10);
		float g3 = fbm(q3 * 1.7 + s * 2.0) + 0.20 * vnoise(q3 * 9.0 + s) + 0.30 * exp(-rim * 0.10);
		t = (floor(n1 * 5.0) / 5.0 - 0.45) * 0.42 + step(k, g2) * 0.55 - step(k, g3) * 0.65;
		float crack = abs(vnoise(q * vec2(1.5, 2.2) + s * 1.7) - 0.5);
		t -= (1.0 - step(0.012, crack)) * 0.55;
		c = mix(c, vec3(0.63, 0.45, 0.38), smoothstep(0.62, 0.82, vnoise(vec2(q.x * 6.0, q.y * 0.7) + s)) * 0.45);
	} else if (m == 10) { // lit window
		float g = q.y / max(size.y, 0.01);
		c = mix(vec3(0.86, 0.38, 0.17), vec3(1.0, 0.74, 0.40), floor(smoothstep(0.0, 0.95, g) * 5.0) / 5.0);
		// Things on the shelf behind the glass, a drawn blind on some panes
		float item = step(q.y, size.y * (0.16 + 0.30 * hash1(vec2(floor(q.x * 7.0), s))));
		t = -0.55 * item - 0.30 * step(0.66, vnoise(q * 2.2 + s));
		glow = 0.72 * mains;
		line = 0.0;
	} else if (m == 11) { // lamp
		glow = 2.4 * mains;
		line = 0.0;
	} else if (m == 12) { // salt
		t = (floor(n1 * 4.0) / 4.0 - 0.3) * 0.5 + step(0.92, d0) * 0.4;
	} else if (m == 13) { // chain link
		vec2 w = vec2(q.x + q.y, q.x - q.y) / 0.19;
		vec2 f = abs(fract(w) - 0.5);
		if (max(f.x, f.y) < 0.40) discard;
		t = d0 * 0.3;
		line = 0.0;
	} else if (m == 15) { // shell: freckled, worn pale on the bumps, salt dried on in crumbs
		float lump = fbm(q * 3.4 + s * 1.9);
		t = (floor(lump * 5.0) / 5.0 - 0.42) * 0.62;
		c = mix(c, c * vec3(0.66, 0.50, 0.56), step(0.63, vnoise(q * 12.0 + s * 4.0)) * 0.55);
		c = mix(c, vec3(0.95, 0.88, 0.80), step(0.90 - 0.22 * wear * max(wn.y, 0.0), vnoise(q * 15.0 + s * 7.0)) * 0.75);
	}

	// One bright pixel where the sky catches an edge, one dark pixel where it turns away.
	if (line > 0.5 && m != 6 && m != 9 && m != 7 && m != 8) {
		float nick = step(0.16, hash1(floor(q * 14.0) + s));
		if (e.w < 1.0) t += 0.50 * nick;
		else if (e.z < 1.0) t -= 0.42;
		else if (e.x < 1.0) t += 0.24 * nick;
		else if (e.y < 1.0) t -= 0.26;
	}
	// Blown sand settles on ledges and along the foot of every wall.
	if (glow < 0.5 && m != 13) {
		float dust = top ? smoothstep(0.46, 0.74, world_n + 0.16 * d0) * (m == 7 ? 0.2 : 0.62) : 0.0;
		if (!top && wp.y < 0.7 && wp.y > -0.95) {
			float foot = wp.y > -0.02 ? wp.y : wp.y + 0.9;
			dust = max(dust, (1.0 - smoothstep(0.0, 0.42, foot + 0.24 * (n1 - 0.5))) * 0.55);
		}
		if (wear > -0.5) c = mix(c, dirt, floor(dust * 4.0) / 4.0);   // below 0: spotless, whatever the weather
	}
	if (top && wp.y > -1.0 && wp.y < 0.14 && m != 7 && glow < 0.5) {
		vec2 g = floor(wp.xz * vec2(DENSITY, DENSITY * 0.6157)) / vec2(DENSITY, DENSITY * 0.6157);
		float run = floor(sand_run(g) * 2.0 + 0.6) / 2.0;
		c = mix(c, min(dirt * vec3(1.1875, 1.2833, 1.3333), vec3(1.0)), run * 0.46);
		t = mix(t, 0.25, run * 0.6);
	}
	if (top && m == 1 && wp.y > -0.2 && wp.y < 0.12) {
		vec2 g = floor(wp.xz * vec2(DENSITY, DENSITY * 0.6157)) / vec2(DENSITY, DENSITY * 0.6157);
		float near_bay = 1.0 - smoothstep(0.6, 3.4, length((g - vec2(-0.6, -1.2)) * vec2(0.8, 1.0)));
		float oil = fbm(g * 1.5 + 9.0) + 0.34 * near_bay;
		c = mix(c, c * vec3(0.50, 0.46, 0.55), step(0.80, oil) * 0.55 + step(0.87, oil) * 0.30);
	}
	if (stage == 0 || stage == 2) {
		c = vec3(0.64);
		t = 0.0;
		glow = 0.0;
	}
	t = floor(t * 7.0 + 0.5) / 7.0;
	vec3 ink = to_linear(ramp(c, t));
	ALBEDO = ink;
	if (stage == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = ink;
	} else {
		EMISSION = ink * fill_light(wn) + ink * glow * vec3(1.35, 1.10, 0.80) + max(hit, 0.0) * (ink * 2.6 + vec3(0.30, 0.25, 0.16));   // darks stay darker, so the shape holds
		ALBEDO *= 1.0 + min(hit, 0.0);
		EMISSION *= 1.0 + min(hit, 0.0);
	}
}

void light() {
	if (stage != 1) {
		float dither = bayer(FRAGCOORD.xy) * netting;
		if (LIGHT_IS_DIRECTIONAL) {
			float d = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
			d = clamp(floor(d * 6.0 + 0.5 + dither) / 6.0, 0.0, 1.2);
			DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * d;
			float through = thin * max(-dot(NORMAL, LIGHT), 0.0);
			DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * floor(through * 5.0 + 0.5 + dither) / 5.0 * 0.62;
		} else {
			float a = ATTENUATION * (0.30 + 0.70 * max(dot(NORMAL, LIGHT), 0.0));
			float l = max(LIGHT_COLOR.r, 0.001);
			float k = a * l / PI;
			k = floor(k * 9.0 + 0.5 + dither) / 9.0;
			DIFFUSE_LIGHT += LIGHT_COLOR / l * k;
		}
	}
}
