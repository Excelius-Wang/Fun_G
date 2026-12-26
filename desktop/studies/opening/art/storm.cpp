// A salt storm on the march, worked out ray by ray: one long wall that comes slantwise from far off on the left to close by on the right.
// Drawn after photographs of real ones: matt, hardly any black in it, folds that lean back from the way it goes, a ragged crest, a flat foot.
//   g++ -O3 -march=native -ffast-math -fopenmp storm.cpp -o storm
//   ./storm OUT.f32 width height step kind [seed]        kind 0 the wall, 1 the bank before it, 2 the dust close by
// Four numbers for every pixel: light from the sun, light from the sky, how far in front it lies (0 behind, 1 in front), how thick it is. 57 pixels = 1 metre
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>
static const float P = 57.0f;
static int kind = 0, seed = 0;

static inline float hash(int i, int j, int k, int s) {
	uint32_t v = uint32_t(i) * 374761393u + uint32_t(j) * 668265263u + uint32_t(k) * 1440662683u + uint32_t(s) * 974711u;
	v = (v ^ (v >> 13)) * 1274126177u;
	v = (v ^ (v >> 16)) * 2246822519u;
	return float((v ^ (v >> 15)) & 0xFFFFFF) / 16777216.0f;
}

static inline float noise(float x, float y, float z, int s) {
	int i = int(std::floor(x)), j = int(std::floor(y)), k = int(std::floor(z));
	float f = x - i, g = y - j, h = z - k, o = 0;
	f = f * f * f * (f * (f * 6 - 15) + 10); g = g * g * g * (g * (g * 6 - 15) + 10); h = h * h * h * (h * (h * 6 - 15) + 10);
	for (int m = 0; m < 8; m++) {
		int a = m & 1, b = (m >> 1) & 1, c = m >> 2;
		o += (a ? f : 1 - f) * (b ? g : 1 - g) * (c ? h : 1 - h) * hash(i + a, j + b, k + c, s);
	}
	return o;
}

// The same without the grid showing through: slopes instead of heights at the corners, about -0.7 to 0.7
static inline float swirl(float x, float y, float z, int s) {
	int i = int(std::floor(x)), j = int(std::floor(y)), k = int(std::floor(z));
	float f = x - i, g = y - j, h = z - k, o = 0;
	float a = f * f * f * (f * (f * 6 - 15) + 10), b = g * g * g * (g * (g * 6 - 15) + 10), c = h * h * h * (h * (h * 6 - 15) + 10);
	for (int m = 0; m < 8; m++) {
		int p = m & 1, q = (m >> 1) & 1, r = m >> 2, e = int(hash(i + p, j + q, k + r, s) * 12);
		float X = f - p, Y = g - q, Z = h - r, u = e < 8 ? X : Y, v = e < 4 ? Y : (e == 9 || e == 11) ? X : Z;
		o += (p ? a : 1 - a) * (q ? b : 1 - b) * (r ? c : 1 - c) * ((e & 1 ? -u : u) + (e & 2 ? -v : v));
	}
	return o;
}

// Round heads side by side, with creases between them that are not sharp
static inline float puffs(float x, float y, float z, int s) {
	float e = swirl(0.80f * x + 0.60f * z + 3.7f, y + 0.31f * x, -0.60f * x + 0.80f * z + 1.3f, s) + 0.35f * swirl(1.9f * z + 5.1f, 1.9f * x, 1.9f * y, s + 50);
	return std::sqrt(e * e + 0.006f) - 0.24f;
}

// It gets bigger the nearer it comes: a fold is so broad at x, and of() counts folds instead of metres
static float A = 0.46f, B = 0.105f, RISE = 0.56f, LEAN = 0.14f, NEARER = 0.45f, FINE = 1.0f, RIBS = 1.0f, SOFT = 0.75f, THICK = 3.4f, CURL = 0.17f, NOSE = 0.80f;      // soft: how slowly it thickens from its skin inwards, dust has no skin. nose: how much of its height it has right behind the tip
static const float FULL = 15.0f;              // from there on it is as broad as it gets
static inline float broad(float x) { return A + B * std::min(std::max(x, 0.0f), FULL); }
static inline float of(float x) { return x < 0 ? x / A : std::log(1 + B / A * std::min(x, FULL)) / B + std::max(0.0f, x - FULL) / (A + B * FULL); }
// It goes ahead with a blunt nose, as high at once as a house. Running out flat along the ground it would be a wave on a beach
static inline float nose(float x) { return NOSE * (1 - std::exp(-std::max(x, 0.0f) / 0.8f)); }
static inline float crest(float x) { return x <= -0.4f ? 0.0f : 0.40f * std::min(1.0f, (x + 0.4f) / 0.7f) + nose(x) + RISE * std::max(x, 0.0f) * (1 - 0.0075f * std::max(x, 0.0f)); }

struct Fold { float x, z, h, r, lean, back, bend; };
static std::vector<Fold> folds;

static void fold_up(float width) {
	float x = 0.10f; int i = 0;
	while (x < width + 6) {
		float r = broad(x) * (0.62f + 0.95f * hash(i, 1, kind, 11 + seed));
		float lean = LEAN * (0.80f + 0.40f * hash(i, 2, kind, 11 + seed));
		float h = (0.40f + nose(x + 0.25f) + RISE * x) / (1 - RISE * lean * 0.55f) * (0.84f + 0.24f * hash(i, 3, kind, 11 + seed));
		Fold f = {x, 0.9f * r * (hash(i, 4, kind, 11 + seed) - 0.5f), h, r, lean, 0.42f, (hash(i, 8, kind, 11 + seed) - 0.5f) * 0.5f * r};
		folds.push_back(f);
		// Narrower ones on it, each from another height
		int n = int(RIBS * (4 + int(3 * hash(i, 5, kind, 11 + seed))) + 0.5f);
		for (int m = 0; m < n; m++) {
			float u = (m + 0.2f + 0.6f * hash(i, m, 1, 12 + seed)) / n * 2 - 1, s = r * (0.36f + 0.26f * hash(i, m, 2, 12 + seed)) * (1.4f - 0.4f * RIBS);
			Fold g = {x + u * r * 0.95f, f.z + r * std::sqrt(std::max(0.0f, 1 - u * u * 0.8f)) * 0.72f, h * (0.35f + 0.60f * hash(i, m, 3, 12 + seed)), s, lean * (0.9f + 0.3f * hash(i, m, 4, 12 + seed)), 0.42f, (hash(i, m, 5, 12 + seed) - 0.5f) * 0.8f * s};
			folds.push_back(g);
		}
		x += r * (0.95f + 0.45f * hash(i, 6, kind, 11 + seed)); i++;
	}
}

static inline float smax(float a, float b, float k) {
	float h = std::max(k - std::fabs(a - b), 0.0f) / k;
	return std::max(a, b) + h * h * k * 0.25f;
}

static const float CELL = 0.055f, X0 = -3.0f, Y0 = -0.25f, Z0 = -5.5f, Z1 = 8.5f;
static int GX, GY, GZ;
static std::vector<float> body;             // how deep a place lies inside, in metres. z is counted from the front of the wall, which itself comes nearer to the right

static void build(float width, float tall) {
	GX = int((width + 5 - X0) / CELL) + 2; GY = int((tall + 1.2f - Y0) / CELL) + 2; GZ = int((Z1 - Z0) / CELL) + 2;
	body.resize(size_t(GX) * GY * GZ);
	fold_up(width);
#pragma omp parallel for schedule(dynamic, 2)
	for (int j = 0; j < GY; j++) for (int i = 0; i < GX; i++) {
		float x = X0 + i * CELL, y = Y0 + j * CELL, h = std::max(y, 0.0f);
		// Folds that come anywhere near
		const Fold* near_[160]; int n = 0; const float sc = broad(x);
		for (const Fold& f : folds) {
			float t = std::min(std::max(h / f.h, 0.0f), 1.0f), ax = f.x + f.lean * f.h * t * (0.55f + 0.45f * t) + f.bend * std::sin(3.0f * t);
			if (std::fabs(x - ax) < 1.4f * f.r + 1.6f * sc && y < f.h + 1.4f * f.r + 1.6f * sc && n < 160) near_[n++] = &f;
		}
		float along = x - LEAN * 0.8f * h, u = of(along), v = h / sc * (1.05f - 0.25f * RIBS), c = crest(x);
		for (int l = 0; l < GZ; l++) {
			float z = Z0 + l * CELL, d = std::min(0.9f * (c * 0.93f - y), -(z + 0.42f * h * 0.9f) - 0.35f * sc);      // what fills it behind the folds
			d = std::min(d, x + 0.2f);
			for (int m = 0; m < n; m++) {
				const Fold& f = *near_[m];
				float t = std::min(std::max(h / f.h, 0.0f), 1.0f), ax = f.x + f.lean * f.h * t * (0.55f + 0.45f * t) + f.bend * std::sin(3.0f * t), az = f.z - f.back * f.h * t, r = f.r * (0.80f + 0.48f * noise(h / f.r * 0.85f, f.x * 3.1f, 0.5f, 21) + 0.10f * std::sin(3.14159f * std::min(1.0f, t * 1.1f)));
				float dx = x - ax, dz = z - az, dy = std::max(0.0f, h - f.h * 0.84f) * 1.05f;
				d = smax(d, (r - std::sqrt(dx * dx + dz * dz + dy * dy)) * 0.9f, 0.42f * f.r);
			}
			d = std::min(d, (c * 1.04f + 0.30f * sc - y) * 0.8f);      // nothing sticks out of the crest like a thumb
			if (d > -1.5f * sc && d < 1.4f * sc) {
				float w = z / sc * 0.9f, warp = noise(u * 0.8f + 7, v * 0.9f, w * 0.8f, 31 + seed) - 0.5f, up = 1.0f - 0.28f * std::min(1.0f, h / (c + 0.1f));
				float t0 = swirl(u * 0.55f + 11, v * 0.6f, w * 0.6f, 38 + seed), t1 = swirl(u * 1.3f + 1.2f * warp, v * 1.2f + 9, w * 1.3f, 39 + seed);      // the small ones do not sit on a grid either
				float s = 0.70f * t0 + 0.35f * t1 + 1.45f * puffs(u * 1.15f + 0.6f * t1, v * 1.05f + 0.5f * t0, w * 1.1f, 33 + seed) + FINE * 0.74f * puffs(u * 2.6f + 0.9f * t1, v * 2.3f - 0.8f * t0, w * 2.4f, 34 + seed) + FINE * FINE * 0.24f * puffs(u * 5.8f + 1.6f * t1, v * 5.2f + 1.2f * t0, w * 5.4f, 35 + seed);
				if (sc > 0.7f) s += CURL * std::min(1.0f, (sc - 0.7f) / 0.5f) * puffs(u * 12.4f + 2.4f * t1, v * 11.2f + 2.0f * t0, w * 11.6f, 36 + seed);      // the curls in the curls: without them it is mud
				d += s * sc * 0.80f * up;
			}
			body[(size_t(j) * GX + i) * GZ + l] = d;
		}
	}
}

static inline float inside(float x, float y, float z) {
	float u = (x - X0) / CELL, v = (y - Y0) / CELL, k = (z - Z0) / CELL;
	if (u < 0 || v < 0 || v >= GY - 1.001f || k >= GZ - 1.001f) return -0.6f;
	u = std::min(u, GX - 1.001f); k = std::max(k, 0.0f);
	int i = int(u), j = int(v), l = int(k); float a = u - i, b = v - j, c = k - l;
	const float* p = &body[(size_t(j) * GX + i) * GZ + l]; const float* q = p + size_t(GX) * GZ;
	float m = (p[0] * (1 - c) + p[1] * c) * (1 - a) + (p[GZ] * (1 - c) + p[GZ + 1] * c) * a, n = (q[0] * (1 - c) + q[1] * c) * (1 - a) + (q[GZ] * (1 - c) + q[GZ + 1] * c) * a;
	return m * (1 - b) + n * b;
}

int main(int n, char** a) {
	const int W = atoi(a[2]), H = atoi(a[3]), step = atoi(a[4]); kind = n > 5 ? atoi(a[5]) : 0; seed = n > 6 ? atoi(a[6]) * 100 : 0;
	if (const char* e = getenv("STORM")) sscanf(e, "%f,%f,%f", &SOFT, &THICK, &CURL);
	if (kind == 0) RISE = 0.49f;
	if (kind == 1) NOSE = 0.75f, A = 1.05f, B = 0.110f, RISE = 0.31f, LEAN = 0.10f, FINE = 1.0f, RIBS = 0.5f;
	if (kind == 2) NOSE = 0.70f, A = 1.55f, B = 0.120f, RISE = 0.29f, LEAN = 0.10f, FINE = 0.95f, RIBS = 0.25f;
	float sx = -0.70f, sy = 0.56f, sz = 0.48f, l = std::sqrt(sx * sx + sy * sy + sz * sz); sx /= l; sy /= l; sz /= l;
	const float width = W / P, tall = H / P; build(width, tall);
	const int w = W / step, h = H / step;
	std::vector<float> out(size_t(w) * h * 4);
#pragma omp parallel for schedule(dynamic, 2)
	for (int row = 0; row < h; row++) for (int col = 0; col < w; col++) {
		float x = (col + 0.5f) * step / P - 2.3f, y = tall - (row + 0.5f) * step / P, sc = broad(x), soft = SOFT * sc, full = THICK / sc;
		float through = 1, sun = 0, sky = 0, deep = 0, z = Z1;
		auto thick = [&](float d) { return d <= -0.05f * sc ? 0.0f : std::min(1.0f, (d + 0.05f * sc) / soft) * full; };
		while (z > Z0 && through > 0.02f) {
			float d = inside(x, y, z);
			if (d <= -0.05f * sc) { z -= std::max(0.03f, (-d - 0.05f * sc) * 0.6f); continue; }
			const float dz = 0.05f; float r = thick(d), fade = std::exp(-r * dz), tau = 0, up = 0, t = 0.08f * sc;
			for (int i = 0; i < 11 && tau < 12; i++, t *= 1.42f) if (y + sy * t > 0) tau += thick(inside(x + sx * t, y + sy * t, z + (sz - NEARER * sx) * t)) * t * 0.40f;
			t = 0.12f * sc;
			for (int i = 0; i < 7; i++, t *= 1.6f) up += thick(inside(x - 0.1f * t, y + 0.9f * t, z + 0.45f * t)) * t * 0.45f;
			float g = (1 - fade) * through;
			// Dust hands the light on from grain to grain: it goes far in, and what lies in the shade is never black
			sun += g * (0.46f * std::exp(-0.95f * tau) + 0.36f * std::exp(-0.25f * tau) + 0.18f * std::exp(-0.06f * tau));
			sky += g * (0.65f * std::exp(-0.45f * up) + 0.35f * std::exp(-0.10f * up));
			deep += g * (z - Z0) / (Z1 - Z0);
			through *= fade; z -= dz;
		}
		float* o = &out[(size_t(row) * w + col) * 4];
		float k = 1 / std::max(1 - through, 1e-3f);
		o[0] = sun * k; o[1] = sky * k; o[2] = deep * k; o[3] = 1 - through;
	}
	FILE* o = fopen(a[1], "wb"); fwrite(out.data(), 4, out.size(), o); fclose(o);
}
