// Dust that blows by close at hand, seen from the exploring camera, lit from every side in turn: dust.gdshader mixes the sides by where a lamp stands. No generated pictures.
//   g++ -O3 -march=native -ffast-math -fopenmp billow.cpp -o billow      ./billow OUT.f32
// One tile, 768 x 384 spots of two pixels, that goes on at every side. Every spot: light from the right, the left, above, below, from us; how thick it is.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <vector>
static const int W = 768, H = 384;
static const float P = 28.5f, X = W / P, Y = H / P, DEEP = 3.6f;      // 26.9 m by 13.5 m
static const int GX = 384, GY = 192, GZ = 52;
static inline float hash(int i, int j, int k, int s) {
	uint32_t v = uint32_t(i) * 374761393u + uint32_t(j) * 668265263u + uint32_t(k) * 1440662683u + uint32_t(s) * 974711u;
	v = (v ^ (v >> 13)) * 1274126177u; v = (v ^ (v >> 16)) * 2246822519u;
	return float((v ^ (v >> 15)) & 0xFFFFFF) / 16777216.0f;
}
static inline int wrap(int i, int n) { i %= n; return i < 0 ? i + n : i; }
static inline float ease(float a, float b, float v) { v = std::min(1.0f, std::max(0.0f, (v - a) / (b - a))); return v * v * (3 - 2 * v); }
// so many cells to the metre along, up and deep; along and up they are whole numbers on the tile
static float swirl(float x, float y, float z, float fx, float fy, float fz, int s) {
	int nx = std::max(1, int(std::lround(X * fx))), ny = std::max(1, int(std::lround(Y * fy)));
	float u = x / X * nx, v = y / Y * ny, w = z * fz; int i = int(std::floor(u)), j = int(std::floor(v)), k = int(std::floor(w)); u -= i; v -= j; w -= k;
	float a = u * u * u * (u * (u * 6 - 15) + 10), b = v * v * v * (v * (v * 6 - 15) + 10), c = w * w * w * (w * (w * 6 - 15) + 10), o = 0;
	for (int m = 0; m < 8; m++) {
		int p = m & 1, q = (m >> 1) & 1, r = m >> 2; int e = int(hash(wrap(i + p, nx), wrap(j + q, ny), k + r, s) * 12);
		float dx = u - p, dy = v - q, dz = w - r, g = e < 8 ? dx : dy, l = e < 4 ? dy : (e == 9 || e == 11) ? dx : dz;
		o += (p ? a : 1 - a) * (q ? b : 1 - b) * (r ? c : 1 - c) * ((e & 1 ? -g : g) + (e & 2 ? -l : l));
	}
	return o;
}
static inline float puffs(float x, float y, float z, float f, int s) {      // round heads side by side, creases between them that are not sharp
	float e = swirl(x, y, z, f, f * 1.15f, f, s) + 0.35f * swirl(x, y, z, f * 1.9f, f * 2.1f, f * 1.9f, s + 50);
	return std::sqrt(e * e + 0.006f) - 0.24f;
}
static std::vector<float> body(size_t(GX) * GY * GZ);
static inline float in(float x, float y, float z) {
	float u = x / X * GX - 0.5f, v = y / Y * GY - 0.5f, w = z / DEEP * (GZ - 1);
	if (w < 0 || w >= GZ - 1) return 0;
	int i = int(std::floor(u)), j = int(std::floor(v)), k = int(w); u -= i; v -= j; w -= k;
	int a = wrap(i, GX), b = wrap(i + 1, GX), c = wrap(j, GY), d = wrap(j + 1, GY);
	auto at = [&](int p, int q) { const float* o = &body[(size_t(q) * GX + p) * GZ + k]; return o[0] * (1 - w) + o[1] * w; };
	return (at(a, c) * (1 - u) + at(b, c) * u) * (1 - v) + (at(a, d) * (1 - u) + at(b, d) * u) * v;
}
int main(int, char** a) {
#pragma omp parallel for schedule(dynamic, 2)
	for (int j = 0; j < GY; j++) for (int i = 0; i < GX; i++) for (int k = 0; k < GZ; k++) {
		float x = (i + 0.5f) / GX * X, y = (j + 0.5f) / GY * Y, z = k * DEEP / (GZ - 1);
		float t0 = swirl(x, y, z, 0.16f, 0.24f, 0.25f, 1), t1 = swirl(x, y, z, 0.45f, 0.60f, 0.5f, 2);
		float ax = x + 0.45f * t1, ay = y + 0.40f * t0 + 0.20f * t1;      // carried any farther, it looks like crumpled silk
		// broad banks drawn out along the wind, on them round heads, on those smaller ones
		float d = 0.75f * swirl(ax, ay, z, 0.12f, 0.26f, 0.28f, 3) + 0.35f * t0 + 0.80f * puffs(ax, ay, z, 0.36f, 11) + 0.62f * puffs(ax + 0.3f * t1, ay, z, 0.80f, 12) + 0.40f * puffs(ax, ay + 0.2f * t1, z, 1.75f, 13) + 0.22f * puffs(ax, ay, z, 3.7f, 14);
		d += 0.27f - 0.60f * std::pow(std::fabs(z / DEEP * 2 - 1), 3.0f);
		body[(size_t(j) * GX + i) * GZ + k] = 1.25f * ease(-0.42f, 0.85f, d);
	}
	static const float WAY[5][3] = {{0.86f, 0.0f, 0.50f}, {-0.86f, 0.0f, 0.50f}, {0.0f, 0.86f, 0.50f}, {0.0f, -0.86f, 0.50f}, {0.10f, 0.25f, 0.96f}};
	std::vector<float> out(size_t(W) * H * 6);
#pragma omp parallel for schedule(dynamic, 2)
	for (int row = 0; row < H; row++) for (int col = 0; col < W; col++) {
		float x = (col + 0.5f) / P, y = Y - (row + 0.5f) / P, through = 1, sum[5] = {0, 0, 0, 0, 0}; const float dz = 0.075f;
		for (float z = DEEP - 0.01f; z > 0 && through > 0.015f; z -= dz) {
			float r = in(x, y, z); if (r < 0.004f) continue;
			float fade = std::exp(-r * dz), g = (1 - fade) * through;
			for (int l = 0; l < 5; l++) {
				float tau = 0, t = 0.10f; for (int m = 0; m < 8; m++, t *= 1.46f) tau += in(x + WAY[l][0] * t, y + WAY[l][1] * t, z + WAY[l][2] * t) * t * 0.42f;
				sum[l] += g * (0.52f * std::exp(-1.15f * tau) + 0.33f * std::exp(-0.32f * tau) + 0.15f * std::exp(-0.07f * tau));      // handed on from grain to grain it goes far in
			}
			through *= fade;
		}
		float* o = &out[(size_t(row) * W + col) * 6], k = 1 / std::max(1 - through, 0.03f);
		for (int l = 0; l < 5; l++) o[l] = sum[l] * k; o[5] = 1 - through;
	}
	FILE* o = fopen(a[1], "wb"); fwrite(out.data(), 4, out.size(), o); fclose(o);
}
