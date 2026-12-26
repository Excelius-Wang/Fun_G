// The salt crust from right above, for the flat where one walks and drives (godot/opening/salt.gdshader). No generated pictures.
//   g++ -O3 -march=native -ffast-math -fopenmp crust.cpp -o crust      ./crust OUT.f32
// One tile, 2048 x 1024 spots, that goes on at every side: 57 to the metre across, 57 * 0.6157 away from us, as the exploring camera sees the ground.
// Every spot gives four numbers: how high it lies in metres, how clean the salt is, how much of a crack it is, how much loose salt lies on it.
// Dry all over (docs/design/greystone.md). Plates of a man's length with their edges pushed up, cracks between them, crusts like cauliflower along some;
// stretches where the wind has filled everything, and ridges of slabs where two fields have been driven together.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <vector>
static const int W = 2048, H = 1024;
static const float GX = 1 / 57.0f, GZ = 1 / (57.0f * 0.6157f), X = W * GX, Z = H * GZ;

static inline float hash(int i, int j, int s) {
	uint32_t v = uint32_t(i) * 374761393u + uint32_t(j) * 668265263u + uint32_t(s) * 974711u;
	v = (v ^ (v >> 13)) * 1274126177u; v = (v ^ (v >> 16)) * 2246822519u;
	return float((v ^ (v >> 15)) & 0xFFFFFF) / 16777216.0f;
}
static inline int wrap(int i, int n) { i %= n; return i < 0 ? i + n : i; }
static inline float ease(float a, float b, float v) { v = std::min(1.0f, std::max(0.0f, (v - a) / (b - a))); return v * v * (3 - 2 * v); }

// so many to the metre, across and away. The number of cells is a whole one on the tile, so it goes on at every side
static float noise(float x, float z, float fx, float fz, int s) {
	int nx = std::max(1, int(std::lround(X * fx))), nz = std::max(1, int(std::lround(Z * fz)));
	float u = x / X * nx, v = z / Z * nz; int i = int(std::floor(u)), j = int(std::floor(v)); u -= i; v -= j;
	u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
	int a = wrap(i, nx), b = wrap(i + 1, nx), c = wrap(j, nz), d = wrap(j + 1, nz);
	return (hash(a, c, s) * (1 - u) + hash(b, c, s) * u) * (1 - v) + (hash(a, d, s) * (1 - u) + hash(b, d, s) * u) * v;
}
// The same with slopes instead of heights at the corners: no edges along the axes. About -0.7 to 0.7
static float swirl(float x, float z, float f, int s) {
	int nx = std::max(1, int(std::lround(X * f))), nz = std::max(1, int(std::lround(Z * f)));
	float u = x / X * nx, v = z / Z * nz; int i = int(std::floor(u)), j = int(std::floor(v)); u -= i; v -= j;
	float a = u * u * u * (u * (u * 6 - 15) + 10), b = v * v * v * (v * (v * 6 - 15) + 10), o = 0;
	for (int m = 0; m < 4; m++) { int p = m & 1, q = m >> 1; float t = 6.2832f * hash(wrap(i + p, nx), wrap(j + q, nz), s); o += (p ? a : 1 - a) * (q ? b : 1 - b) * (std::cos(t) * (u - p) + std::sin(t) * (v - q)); }
	return o;
}
static float patch(float x, float z, float f, int s) { return 0.5f + 0.62f * swirl(x, z, f, s) + 0.36f * swirl(x, z, f * 2.1f, s + 1) + 0.20f * swirl(x, z, f * 4.3f, s + 2) + 0.10f * swirl(x, z, f * 9.0f, s + 3); }
static float rough(float x, float z, float f, int s) { return 0.55f * noise(x, z, f, f, s) + 0.29f * noise(x, z, f * 2.13f, f * 2.13f, s + 1) + 0.16f * noise(x, z, f * 4.41f, f * 4.41f, s + 2); }

struct Cell { float edge, id, dx, dz, tx, tz; };      // metres to the nearest crack, which one, from its middle, which way it leans
static Cell cells(float x, float z, float size, float jitter, int s) {
	int nx = std::max(3, int(std::lround(X / size))), nz = std::max(3, int(std::lround(Z / size)));
	float sx = X / nx, sz = Z / nz; int i = int(std::floor(x / sx)), j = int(std::floor(z / sz));
	float px[25], pz[25], best = 1e9f, mx = 0, mz = 0; int n = 0, ci = 0, cj = 0;
	for (int b = -2; b <= 2; b++) for (int a = -2; a <= 2; a++, n++) {
		int u = wrap(i + a, nx), v = wrap(j + b, nz);
		px[n] = (i + a + 0.5f + (hash(u, v, s) - 0.5f) * jitter) * sx - x; pz[n] = (j + b + 0.5f + (hash(u, v, s + 1) - 0.5f) * jitter) * sz - z;
		float d = px[n] * px[n] + pz[n] * pz[n];
		if (d < best) best = d, mx = px[n], mz = pz[n], ci = u, cj = v;
	}
	float edge = 1e9f;
	for (int k = 0; k < 25; k++) {
		float du = px[k] - mx, dv = pz[k] - mz, l = du * du + dv * dv;
		if (l < 1e-6f) continue;
		edge = std::min(edge, (0.5f * (mx + px[k]) * du + 0.5f * (mz + pz[k]) * dv) / std::sqrt(l));
	}
	return {edge, hash(ci, cj, s + 2), -mx, -mz, hash(ci, cj, s + 3) - 0.5f, hash(ci, cj, s + 4) - 0.5f};
}

int main(int, char** a) {
	std::vector<float> out(size_t(W) * H * 7);
#pragma omp parallel for schedule(dynamic, 4)
	for (int row = 0; row < H; row++) for (int col = 0; col < W; col++) {
		float o[4] = {0, 0, 0, 0}, whose[3] = {0, 0, 0};
		for (int k = 0; k < 4; k++) {
			float x = (col + 0.25f + 0.5f * (k & 1)) * GX, z = (row + 0.25f + 0.5f * (k >> 1)) * GZ;
			float wx = x + 0.80f * (noise(x, z, 0.33f, 0.33f, 5) - 0.5f) + 0.22f * (noise(x, z, 1.3f, 1.3f, 6) - 0.5f), wz = z + 0.80f * (noise(x, z, 0.33f, 0.33f, 7) - 0.5f) + 0.22f * (noise(x, z, 1.3f, 1.3f, 8) - 0.5f);
			float crumb = 0.6f * noise(x, z, 7.0f, 7.0f, 9) + 0.4f * noise(x, z, 15.0f, 15.0f, 10);
			float drift = ease(0.60f, 0.78f, patch(x, z, 0.15f, 21) + 0.08f * (crumb - 0.5f)), thrown = 0.25f + 0.75f * ease(0.30f, 0.62f, noise(x, z, 0.45f, 0.45f, 29));
			// the plates. Each leans its own way and lies a little higher or lower than the next, so that under a low lamp no two are equally bright
			Cell p = cells(wx, wz, 2.05f, 0.95f, 31);
			if (k == 0) whose[0] = -p.dx, whose[1] = -p.dz, whose[2] = p.id;      // the way to the middle of its plate: what is dark is dark up to a crack
			float e = std::fabs(p.edge + 0.07f * (crumb - 0.5f)), high = 0.030f * (p.id - 0.5f) + 0.050f * (p.tx * p.dx + p.tz * p.dz);
			// Salt grows. Where two plates meet the brine comes up and dries, year after year, and what stands there is a white ridge as high as a hand, not a crack:
			// dark lines sunk between smooth plates are how ice and mud look. Only here and there has a ridge split along the top
			// Lumps of every size, many of them run together. All alike and in a row they would be the teeth of a zip
			float jx = wx + 0.16f * swirl(x, z, 2.7f, 71) + 0.05f * swirl(x, z, 8.0f, 72), jz = wz + 0.16f * swirl(x, z, 2.7f, 73) + 0.05f * swirl(x, z, 8.0f, 74);
			Cell fine = cells(jx, jz + 2.2f, 0.085f, 1.0f, 65), fat = cells(jx + 1.3f, jz, 0.21f, 1.0f, 67); bool large = noise(x, z, 1.7f, 1.7f, 69) > 0.52f; const Cell& w = large ? fat : fine;
			float knob = std::min(1.0f, w.edge * (large ? 11.0f : 20.0f)) * (0.35f + 0.9f * w.id), some = ease(0.30f, 0.62f, noise(x, z, 2.3f, 2.3f, 75));
			knob = knob * some + 0.55f * (1 - some);
			float girth = 0.055f + 0.135f * noise(x, z, 1.3f, 1.3f, 43) * (0.6f + 0.8f * noise(x, z, 0.4f, 0.4f, 44));
			float lip = std::exp(-std::pow(e / girth, 2.0f)) * (0.35f + 0.65f * thrown), foot = std::exp(-std::pow(e / (girth * 2.6f), 2.0f));
			float gap = std::exp(-std::pow(e / 0.020f, 2.0f)) * ease(0.56f, 0.70f, noise(x, z, 0.8f, 0.8f, 41));
			float h = high + 0.078f * lip * (0.45f + 0.55f * knob + 0.35f * crumb) + 0.016f * foot - 0.045f * gap;
			float tone = 0.50f + 0.16f * (p.id - 0.5f) + 0.42f * lip * (0.70f + 0.45f * knob) + 0.05f * foot, line = 0.75f * gap;
			// some have cracked again: hairlines that give out before they meet
			Cell q = cells(wx + 3.1f, wz, 0.78f, 0.95f, 51);
			float f = std::fabs(q.edge + 0.035f * (crumb - 0.5f)), again = (p.tx > 0.02f) * ease(0.12f, 0.26f, e) * ease(0.44f, 0.60f, noise(x, z, 1.1f, 1.1f, 55));
			float gap2 = std::exp(-std::pow(f / 0.012f, 2.0f)) * again;
			h -= 0.016f * gap2; tone += 0.05f * again * (q.id - 0.5f); line = std::max(line, 0.55f * gap2);
			// along the cracks the brine has left crusts like cauliflower
			float bloom = ease(0.36f, 0.10f, e) * ease(0.50f, 0.68f, patch(x, z, 0.30f, 61));
			h += bloom * (0.034f * std::max(0.0f, w.edge * 16.0f - 0.15f) * (0.4f + 0.9f * w.id)); tone += 0.16f * bloom * (w.id - 0.25f); line *= 1 - 0.7f * bloom;
			// where two fields have been driven together the crust has been pushed up: slabs on edge that lean on one another, crumbs at their feet
			Cell b = cells(wx + 2.6f * swirl(x, z, 0.35f, 81) + 0.7f * swirl(x, z, 1.1f, 82), wz + 2.6f * swirl(x, z, 0.35f, 85) + 0.7f * swirl(x, z, 1.1f, 86), 8.6f, 0.95f, 83);
			float run = ease(0.46f, 0.62f, patch(x, z, 0.16f, 87)), wide = 0.30f + 0.50f * run, wall = std::max(0.0f, 1 - std::fabs(b.edge) / wide) * run;
			if (wall > 0) {
				Cell t = cells(wx, wz + 5.3f, 0.46f, 1.0f, 91), v = cells(wx + 1.9f, wz, 0.19f, 1.0f, 95); bool big = hash(int(t.id * 1e4f), 5, 97) > 0.42f; const Cell& g = big ? t : v;
				float core = std::min(1.0f, wall * 2.2f), up = (big ? 0.06f + 0.17f * g.id : 0.02f + 0.06f * g.id) + (big ? 0.62f : 0.45f) * (g.tx * g.dx + g.tz * g.dz), cut = std::exp(-std::pow(g.edge / 0.016f, 2.0f));
				h += core * (up - 0.05f * cut); tone += core * ((0.62f + 0.30f * (g.id - 0.4f)) - tone) * 0.8f; line = std::max(line * (1 - core), 0.55f * core * cut); drift *= 1 - 0.8f * core;
			}
			// loose salt: the wind lays it into every hollow and combs it, across its own way
			float bed = 0.022f + 0.050f * swirl(x, z, 0.45f, 101), bend = 2.6f * swirl(x, z, 0.55f, 103) + 0.9f * swirl(x, z, 1.9f, 104), comb = std::sin(6.2832f * (x / X * 96.0f - z / Z * 30.0f + bend)) * ease(0.35f, 0.75f, noise(x, z, 0.9f, 0.5f, 105));
			float loose = std::max(drift, 0.55f * ease(0.006f, -0.030f, h) * ease(0.40f, 0.66f, noise(x, z, 0.6f, 0.6f, 107)));
			h += (bed + 0.0050f * comb * drift - h) * loose * 0.90f; tone += (0.86f + 0.03f * comb - tone) * loose; line *= 1 - 0.92f * loose;
			// stains, grains of dirt, crystals
			tone += 0.34f * (patch(x, z, 0.20f, 111) - 0.5f) + 0.05f * (noise(x, z, 3.1f, 3.1f, 115) - 0.5f) + 0.07f * (crumb - 0.5f) * (1 - 0.6f * loose);
			h += 0.0045f * (crumb - 0.5f) * (1 - 0.6f * loose) + 0.004f * (noise(x, z, 3.7f, 3.7f, 117) - 0.5f);
			o[0] += h; o[1] += tone; o[2] += line; o[3] += loose;
		}
		for (int k = 0; k < 7; k++) out[(size_t(row) * W + col) * 7 + k] = k < 4 ? o[k] / 4 : whose[k - 4];
	}
	FILE* f = fopen(a[1], "wb"); fwrite(out.data(), 4, out.size(), f); fclose(f);
}
