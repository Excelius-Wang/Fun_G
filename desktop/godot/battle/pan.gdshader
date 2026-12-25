shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Salt crust seen from low down: plates with a lip pushed up along every crack, damp showing through, old wheel tracks.
#include "res://world/scenic/common.gdshaderinc"
uniform float lean = 0.4067;               // sine of the camera's angle, so that a drawn pixel is as high as it is wide
uniform vec3 pits[8];                      // where shells went in: x, z, size
uniform float heat[8];                     // and how much each still glows
uniform vec4 hum = vec4(0.0);              // a note shakes the crust: x, z, how hard, how high
uniform float mark = 0.0;                  // how clearly the ground shows where a weapon reaches:
uniform vec3 ring = vec3(0.0);             // around one of them, x, z, how far
uniform vec4 fan = vec4(0.0);              // or a slice from x, z towards an angle, and half its width
uniform float fan_far = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 cells(vec2 p) {                       // distance to the nearest crack, id, way to the middle
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	float id = 0.0;
	vec2 mid = vec2(0.0), other = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = g + vec2(hash1(i + g), hash1(i + g + 31.7)) * 0.74 + 0.13 - f;
		float d = dot(o, o);
		if (d < a) { b = a; other = mid; a = d; mid = o; id = hash1(i + g + 11.0); } else if (d < b) { b = d; other = o; }
	}
	vec2 across = normalize(other - mid + vec2(1e-4));
	return vec4(dot(0.5 * (mid + other), across), id, across);
}

void fragment() {
	vec2 g = vec2(1.0 / DENSITY, 1.0 / DENSITY / lean);
	vec2 p = (floor(wp.xz / g) + 0.5) * g;
	if (p.y < -9.50 + 0.75 * vnoise(vec2(p.x * 0.8, 3.0)) + 0.30 * vnoise(p * vec2(3.1, 1.0))) discard;   // ends ragged, not along a ruler
	float d0 = hash1(floor(wp.xz / g));
	float n = fbm(p * vec2(0.22, 0.30) + 5.0);
	float n2 = fbm(p * 2.3 + 4.0);
	vec2 bent = p + 0.22 * vec2(vnoise(p * 1.1), vnoise(p * 1.1 + 19.0));
	vec4 k = cells(bent * vec2(0.46, 0.50));
	vec4 s = cells(bent * vec2(1.55, 1.70) + 7.0);
	float lip = k.x * 2.1;                 // metres from the crack
	vec3 white = mix(vec3(0.72, 0.74, 0.80), vec3(0.90, 0.87, 0.82), floor((0.35 + 0.65 * n2) * 5.0) / 5.0);
	white = mix(white, vec3(0.80, 0.80, 0.86), 0.5 * k.y);
	// Damp from below stains whole plates, sand from the shore lies on others
	white = mix(white, vec3(0.60, 0.64, 0.74), smoothstep(0.52, 0.66, n + 0.10 * k.y) * 0.75);
	white = mix(white, vec3(0.86, 0.76, 0.65), smoothstep(0.58, 0.78, fbm(p * vec2(0.16, 0.24) + 31.0) + 0.08 * k.y) * 0.55);
	vec3 c = white;
	float t = (d0 - 0.5) * 0.10 + step(0.965, d0) * 0.30 - step(d0, 0.03) * 0.25;
	float sunny = dot(k.zw, normalize(vec2(0.86, 0.50)));   // which side of the lip faces the sun
	float tall = 0.10 + 0.07 * vnoise(p * 1.7);
	if (lip < 0.028) t -= 0.80;
	else if (lip < tall) t += sunny > 0.0 ? -0.34 * sunny - 0.05 : 0.62 * -sunny + 0.10;
	else if (lip < tall + 0.09 && sunny < -0.25) t -= 0.16;
	if (s.x * 0.62 < 0.016 && s.y > 0.42 && lip > tall) t -= 0.34;
	else if (s.x * 0.62 < 0.045 && s.y > 0.42 && lip > tall && dot(s.zw, vec2(0.86, 0.50)) < 0.0) t += 0.26;
	// The way the salt carts take
	float road = p.y - 1.15 - 0.35 * sin(p.x * 0.17 + 0.6);
	float rut = min(abs(road - 0.92), abs(road + 0.92));
	float worn = (1.0 - smoothstep(0.16, 0.34, rut + 0.10 * (n2 - 0.5))) * smoothstep(0.40, 0.56, fbm(p * vec2(0.42, 1.1) + 17.0));   // blown over in places
	if (worn > 0.0) {
		c = mix(c, vec3(0.70, 0.66, 0.67), floor(worn * 3.0 + 0.4) / 3.0 * 0.75);
		t = mix(t, rut < 0.13 ? -0.20 : 0.16, worn * 0.7);   // pressed down in the middle, squeezed up beside it
	}
	float ember = 0.0;
	for (int i = 0; i < 8; i++) {
		float r = length((p - pits[i].xy) * vec2(1.0, 1.15)) / max(pits[i].z, 0.001);
		r += 0.35 * (vnoise(p * 6.0 + float(i) * 3.0) - 0.5);
		if (pits[i].z > 0.0 && r < 1.0) {
			c = mix(vec3(0.50, 0.44, 0.47), vec3(0.34, 0.30, 0.38), step(r, 0.55));
			t = (d0 - 0.5) * 0.5 + (r > 0.78 ? 0.7 : 0.0);
			ember = max(ember, heat[i] * step(r + 0.7 * vnoise(p * 7.0 + clock * 0.6), 0.25 + 0.75 * heat[i]));
		} else if (pits[i].z > 0.0 && r < 2.2) {
			c = mix(c, vec3(0.62, 0.58, 0.62), (2.2 - r) / 1.2 * 0.55 * step(0.45, vnoise(p * 9.0)));
		}
	}
	if (hum.z > 0.0) {                     // loose salt gathers along the lines that stand still, as it does on a plate under a bow
		vec2 h = p - hum.xy;
		float r = length(h), a = atan(h.y, h.x);
		float still = abs(sin(r * hum.w) * 0.62 + cos(a * 8.0) * sin(r * hum.w * 0.5 + 0.8) * 0.62);
		float far = hum.z * (1.0 - smoothstep(3.0, 7.0, r));
		if (still < 0.22 * min(far * 2.0, 1.0) && hash1(floor(p / g) + floor(clock * 24.0)) < 0.86) { c = vec3(1.0, 0.99, 0.95); t = 0.45; }
		else t -= 0.34 * far;
	}
	float run = floor(sand_run(p) * 2.0 + 0.6) / 2.0;
	c = mix(c, vec3(0.97, 0.94, 0.88), run * 0.45);
	t = mix(t, 0.25, run * 0.5);
	// Crystals catch the sun, each for a moment
	vec2 cell = floor(p / g / 3.0);
	float spark = step(0.990, hash1(cell)) * step(0.94, sin(clock * (0.7 + hash1(cell + 7.0)) + hash1(cell + 3.0) * 6.28));
	if (stage == 0 || stage == 2) { c = vec3(0.60); t = 0.0; spark = 0.0; }
	vec3 ink = to_linear(ramp(c, floor(t * 7.0 + 0.5) / 7.0));
	// Shadows of cloud on their way across
	float cloud = smoothstep(0.40, 0.62, fbm((p + vec2(blown * 0.5 + clock * 0.25, 0.0)) * vec2(0.075, 0.12) + 2.0));
	ink *= mix(vec3(0.70, 0.74, 0.86), vec3(1.0), floor(cloud * 4.0 + 0.5 + bayer(FRAGCOORD.xy) * 0.8) / 4.0);
	float drawn = 0.0;                     // 1 the edge, less for what lies within
	if (mark > 0.0 && ring.z > 0.0) {
		float r = length(p - ring.xy) - ring.z;
		drawn = abs(r) < 0.075 ? 1.0 : r < 0.0 && all(equal(mod(floor(p / g), 2.0), vec2(0.0))) ? 0.55 : 0.0;
	} else if (mark > 0.0 && fan.w > 0.0) {
		vec2 h = p - fan.xy;
		float r = length(h), off = abs(atan(h.y, -h.x) - fan.z);
		if (h.x < 0.0 && r < fan_far && r > 0.8 && off < fan.w) {
			vec2 q = floor(p / g / 2.0);
			drawn = fan_far - r < 0.11 || (fan.w - off) * r < 0.085 ? 1.0 : mod(q.x + q.y, 2.0) < 0.5 ? 0.42 : 0.0;
		}
	}
	ALBEDO = stage == 1 ? vec3(0.0) : ink;
	EMISSION = to_linear(mix(vec3(0.85, 0.20, 0.08), vec3(1.0, 0.72, 0.28), ember)) * ember * 1.6 * float(stage != 0 && stage != 2) + (stage == 1 ? ink : ink * fill_light(wn)) + vec3(0.9, 0.8, 0.6) * spark * float(all(equal(mod(floor(p / g), 3.0), vec2(1.0))));
	ALBEDO = mix(ALBEDO, vec3(0.0), drawn * mark);
	EMISSION = mix(EMISSION, to_linear(vec3(1.0, 0.56, 0.18)), drawn * mark);
}

void light() {
	if (stage != 1) {
		float dither = bayer(FRAGCOORD.xy) * 0.7;
		if (LIGHT_IS_DIRECTIONAL) {
			float d = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
			DIFFUSE_LIGHT += to_linear(sun_col) * sun_gain * 1.45 * floor(d * 6.0 + 0.5 + dither) / 6.0;   // light comes back up out of the salt
		} else {
			float l = max(LIGHT_COLOR.r, 0.001);
			float k = ATTENUATION * (0.3 + 0.7 * max(dot(NORMAL, LIGHT), 0.0)) * l / PI;
			DIFFUSE_LIGHT += LIGHT_COLOR / l * floor(k * 9.0 + 0.5 + dither) / 9.0;
		}
	}
}
