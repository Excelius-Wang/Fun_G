// Clouds as bodies of air with light going through them, worked out ray by ray, and the ground: the salt, the stones of the sea wall. No generated pictures. The storm is in storm.cpp.
//   g++ -O3 -march=native -ffast-math -fopenmp air.cpp -o air
//   ./air sky OUT.f32 step [seed]      ./air salt OUT.f32 samples      ./air quay OUT.f32 samples
// Every pixel of a cloud gives four numbers: light from the sun, light from the sky, light thrown back by the salt, how thick it is.
// paint_air.py turns them into colours. 57 pixels = 1 metre of the picture; step 2 works out every second pixel.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>
static const int N = 96;                   // the noise repeats after this many cells of its grid
static const float P = 57.0f;

static inline float hash(int i, int j, int k, int s) {
	uint32_t v = uint32_t(i) * 374761393u + uint32_t(j) * 668265263u + uint32_t(k) * 1440662683u + uint32_t(s) * 974711u;
	v = (v ^ (v >> 13)) * 1274126177u;
	v = (v ^ (v >> 16)) * 2246822519u;
	return float((v ^ (v >> 15)) & 0xFFFFFF) / 16777216.0f;
}

struct Vol {
	std::vector<float> v = std::vector<float>(size_t(N) * N * N);
	float& cell(int i, int j, int k) { return v[(size_t(i) * N + j) * N + k]; }
	// at a place given in whole repeats
	inline float at(float x, float y, float z) const {
		x = (x - std::floor(x)) * N; y = (y - std::floor(y)) * N; z = (z - std::floor(z)) * N;
		int i = int(x), j = int(y), k = int(z);
		float f = x - i, g = y - j, h = z - k;
		i = i >= N ? 0 : i; j = j >= N ? 0 : j; k = k >= N ? 0 : k;
		int a = i + 1 == N ? 0 : i + 1, b = j + 1 == N ? 0 : j + 1, c = k + 1 == N ? 0 : k + 1;
		const float* p = v.data();
		size_t ij = (size_t(i) * N + j) * N, ib = (size_t(i) * N + b) * N, aj = (size_t(a) * N + j) * N, ab = (size_t(a) * N + b) * N;
		float l = (p[ij + k] * (1 - h) + p[ij + c] * h) * (1 - g) + (p[ib + k] * (1 - h) + p[ib + c] * h) * g;
		float r = (p[aj + k] * (1 - h) + p[aj + c] * h) * (1 - g) + (p[ab + k] * (1 - h) + p[ab + c] * h) * g;
		return l * (1 - f) + r * f;
	}
};

// 1 in the middle of a round head, 0 in the creases between them
static void heads(Vol& o, int cells, int seed, float gain, bool add, bool dome = false) {
#pragma omp parallel for
	for (int a = 0; a < N; a++) for (int b = 0; b < N; b++) for (int c = 0; c < N; c++) {
		float x = float(a) * cells / N, y = float(b) * cells / N, z = float(c) * cells / N, best = 9;
		int i = int(x), j = int(y), k = int(z);
		for (int di = -1; di < 2; di++) for (int dj = -1; dj < 2; dj++) for (int dk = -1; dk < 2; dk++) {
			int u = (i + di + cells) % cells, v = (j + dj + cells) % cells, w = (k + dk + cells) % cells;
			float dx = i + di + hash(u, v, w, seed) - x, dy = j + dj + hash(u, v, w, seed + 1) - y, dz = k + dk + hash(u, v, w, seed + 2) - z;
			best = std::min(best, dx * dx + dy * dy + dz * dz);
		}
		float r = gain * (dome ? std::max(0.0f, 1 - 1.35f * best) : 1 - std::min(1.0f, std::sqrt(best)));      // dome: round on top like the heads of rolling dust
		o.cell(a, b, c) = add ? o.cell(a, b, c) + r : r;
	}
}

static void soft_noise(Vol& o, int cells, int seed, float gain, bool add) {
#pragma omp parallel for
	for (int a = 0; a < N; a++) for (int b = 0; b < N; b++) for (int c = 0; c < N; c++) {
		float x = float(a) * cells / N, y = float(b) * cells / N, z = float(c) * cells / N, s = 0;
		int i = int(x), j = int(y), k = int(z);
		float f = x - i, g = y - j, h = z - k;
		f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); h = h * h * (3 - 2 * h);
		for (int m = 0; m < 8; m++) {
			int di = m & 1, dj = (m >> 1) & 1, dk = m >> 2;
			s += (di ? f : 1 - f) * (dj ? g : 1 - g) * (dk ? h : 1 - h) * hash((i + di) % cells, (j + dj) % cells, (k + dk) % cells, seed);
		}
		o.cell(a, b, c) = add ? o.cell(a, b, c) + gain * s : gain * s;
	}
}

static Vol big, fine_, soft, dome, domes;

// ------------------------------------------------------------------ the evening sky. One looks north over the dry lake, the sun is low on the left
// Clouds are placed by hand: place and size in the picture, in metres from the middle and over the horizon, and how much of them
static const float BANKS[][5] = {{-9.6f, 3.1f, 4.2f, 0.62f, 0.34f}, {-3.4f, 4.6f, 4.8f, 0.80f, 0.34f}, {4.6f, 3.3f, 3.6f, 0.45f, 0.27f}, {8.8f, 6.0f, 4.0f, 0.75f, 0.24f}, {-10.5f, 6.6f, 3.6f, 0.55f, 0.20f}, {1.0f, 1.55f, 6.0f, 0.22f, 0.22f}, {-6.0f, 1.9f, 3.4f, 0.20f, 0.24f}, {10.5f, 1.8f, 3.6f, 0.26f, 0.24f}};
// The night of the title. One looks south at the town, the moon stands on the left (title.gd, MOON). Little is left of the weather, and nothing where the name goes
static const float RAGS[][5] = {{-11.2f, 4.3f, 3.6f, 0.26f, 0.36f}, {-6.6f, 5.35f, 3.1f, 0.17f, 0.35f}, {-10.4f, 7.5f, 3.6f, 0.36f, 0.33f}, {-3.6f, 7.9f, 2.2f, 0.15f, 0.27f}, {10.8f, 3.5f, 4.4f, 0.40f, 0.36f}, {5.2f, 2.35f, 4.2f, 0.24f, 0.31f}, {-1.2f, 2.7f, 3.6f, 0.20f, 0.30f}, {-4.0f, 1.5f, 5.0f, 0.20f, 0.32f}, {8.0f, 1.45f, 5.0f, 0.20f, 0.32f}};
static const float MOONX = -6.75f, MOONY = 6.35f;
static bool moonlit = false;
static const float FAR_ = 15.0f;           // metres of the picture to the eye

static float cover(float px, float py) {
	float m = moonlit ? -0.42f : -0.30f;
	auto put = [&](const float* b) {
		float u = (px - b[0]) / b[2], v = (py - b[1]) / b[3];
		m += b[4] * 1.75f * std::exp(-u * u - v * v);
	};
	if (moonlit) for (auto& b : RAGS) put(b); else for (auto& b : BANKS) put(b);
	return m;
}

static float cloud_at(float x, float y, float z, int depth, float off) {
	float iz = FAR_ / z, m = cover(x * iz, y * iz);
	float c = m + (moonlit ? 1.15f : 0.95f) * (soft.at(x * (moonlit ? 0.055f : 0.040f) + off, 0.37f, z * 0.062f) - 0.42f) + 0.40f * (soft.at(x * 0.13f + 0.3f, 0.71f + off, z * 0.19f) - 0.5f);
	float th = 0.62f * std::min(c, 0.75f);                                 // how deep the cloud is here
	float d = std::min(y - 1.0f + 0.10f * std::max(0.0f, c), 1.0f + th - y) * 0.9f;
	d = std::min(d, c * 0.55f);
	if (d < -0.30f) return d;
	d += 0.26f * (big.at(x * 0.27f, y * 0.33f + off, z * 0.27f) - 0.52f) + 0.13f * (big.at(x * 0.63f + 0.2f, y * 0.75f, z * 0.63f) - 0.50f);
	if (depth < 1) return d;
	float busy = 0.45f + 1.0f * std::min(1.0f, std::max(0.0f, (soft.at(x * 0.11f + 0.4f, y * 0.2f + 0.2f, z * 0.11f + 0.7f) - 0.36f) / 0.26f));      // small heads in some places, others left smooth
	busy *= std::min(1.0f, 5.0f / z);      // far off they would only be crumbs
	d += 0.105f * busy * (dome.at(x * 1.25f, y * 1.45f, z * 1.25f + 0.4f) - 0.50f);
	if (depth > 1) d += busy * (0.052f * (domes.at(x * 1.9f, y * 2.2f, z * 1.9f) - 0.50f) + 0.022f * (domes.at(x * 4.6f, y * 5.3f, z * 4.6f) - 0.50f) * std::max(0.0f, 1.4f - 0.12f * z));
	return d;
}
static inline float vapour(float d) { return d <= -0.02f ? 0.0f : std::min(1.0f, (d + 0.02f) / 0.065f) * 22.0f; }

static void evening(const char* path, int step, float off) {
	const int ROWS = moonlit ? 590 : 470, W = 1536 / step, H = ROWS / step;
	std::vector<float> out(size_t(W) * H * 4);
	float sx = (moonlit ? MOONX : -8.7f) / FAR_, sy = moonlit ? MOONY / FAR_ : -0.050f, sz = 1.0f, l = std::sqrt(sx * sx + sy * sy + sz * sz);
	sx /= l; sy /= l; sz /= l;             // the light comes from just under the edge of the land and catches the clouds from below
#pragma omp parallel for schedule(dynamic, 4)
	for (int row = 0; row < H; row++) for (int col = 0; col < W; col++) {
		float px = (col + 0.5f) * step / P - 768 / P, py = (ROWS - (row + 0.5f) * step) / P;
		float dx = px / FAR_, dy = (py + 0.02f) / FAR_, dz = 1, k = std::sqrt(dx * dx + dy * dy + 1);
		dx /= k; dy /= k; dz /= k;
		float t = 0.72f / dy, end = std::min(1.75f / dy, 70.0f), through = 1, sun = 0, sky = 0, low = 0;
		float seen = std::max(0.0f, dx * sx + dy * sy + dz * sz), glow = 0.55f + 0.9f * std::pow(seen, 5.0f) + 1.3f * std::pow(seen, 28.0f);
		t += 0.02f * t * hash(row, col, 1, 2);
		float leap = 0;
		while (t < end && through > 0.015f) {
			float x = dx * t, y = dy * t, z = dz * t, d = cloud_at(x, y, z, 2, off), grain = std::max(0.012f, 0.0045f * t);
			if (d <= -0.02f) { leap = std::max(grain, -d * 0.6f / std::max(dy * 1.4f, 0.35f)); t += leap; continue; }
			if (leap > grain) {            // back to where it went in
				float in = t, out_ = t - leap;
				for (int i = 0; i < 6; i++) { float m = 0.5f * (in + out_); (cloud_at(dx * m, dy * m, dz * m, 2, off) <= -0.02f ? out_ : in) = m; }
				t = in + grain * hash(row, col, 5, 2); leap = 0;
				continue;
			}
			float r = vapour(d), fade = std::exp(-r * grain), tau = 0, u = 0.018f;
			for (int i = 0; i < 10 && tau < 14; i++, u *= 1.5f) tau += vapour(cloud_at(x + sx * u, y + sy * u, z + sz * u, i < 3 ? 2 : 1, off)) * u * 0.42f;
			float direct = std::exp(-tau) + 0.40f * std::exp(-0.30f * tau) + 0.14f * std::exp(-0.09f * tau), up = 0, down = 0;
			u = 0.03f;
			for (int i = 0; i < 5; i++, u *= 1.8f) { up += vapour(cloud_at(x, y + u, z - 0.3f * u, 1, off)) * u * 0.5f; down += vapour(cloud_at(x, y - u, z, 1, off)) * u * 0.5f; }
			float g = (1 - fade) * through;
			sun += g * direct * glow; sky += g * (0.7f * std::exp(-0.35f * up) + 0.3f * std::exp(-0.07f * up)); low += g * std::exp(-0.30f * down);
			through *= fade;
			t += grain;
		}
		float* o = &out[(size_t(row) * W + col) * 4];
		o[0] = sun; o[1] = sky; o[2] = low; o[3] = 1 - through;
	}
	FILE* f = fopen(path, "wb"); fwrite(out.data(), 4, out.size(), f); fclose(f);
}

// ------------------------------------------------------------------ the salt between the wall and the horizon, seen in perspective
// u and v are the place on the lake bed: v away from us, one salt plate is about one across. Matches shore.gdshader and the stakes in wall.gd
static const float NEAR_Z = 5.2f;
static float SUNU = -0.77f, SUNV = 0.62f, SUNY = 0.105f, AWAY = 1.87f;      // where the light comes from, and how much ground goes into the depth of the picture
struct Crust { float edge, id, id2, nu, nv; };      // nu, nv: across the nearest edge, away from here
// ku, kv: how much of a plate one pixel is, across and away. Without them distances are measured on the ground, with them on the picture
static Crust plates(float u, float v, int seed, float jitter, float ku = 0, float kv = 0) {
	int i = int(std::floor(u)), j = int(std::floor(v));
	float a = 9, b = 9, mu = 0, mv = 0, best = 999, nu = 1, nv = 0; int ci = 0, cj = 0;
	float pu[25], pv[25]; int n = 0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++, n++) {
		pu[n] = i + x + 0.5f + (hash(i + x, j + y, 0, seed) - 0.5f) * jitter - u;
		pv[n] = j + y + 0.5f + (hash(i + x, j + y, 1, seed) - 0.5f) * jitter - v;
		float d = pu[n] * pu[n] + pv[n] * pv[n];
		if (d < a) { b = a; a = d; mu = pu[n]; mv = pv[n]; ci = i + x; cj = j + y; } else if (d < b) b = d;
	}
	for (int k = 0; k < 25; k++) {
		float du = pu[k] - mu, dv = pv[k] - mv, l = du * du + dv * dv;
		if (l < 1e-6f) continue;
		float r = std::sqrt(l), e = (0.5f * (mu + pu[k]) * du + 0.5f * (mv + pv[k]) * dv) / r;
		if (ku > 0) e /= std::sqrt(du * du * ku * ku + dv * dv * kv * kv) / r;
		if (e < best) { best = e; nu = du / r; nv = dv / r; }
	}
	return {best, hash(ci, cj, 2, seed), hash(ci, cj, 3, seed), nu, nv};
}

// The way that has been tried: a foot path beside the stakes, from the gap past the tug and on. The diggers go out on it in the morning and come back loaded
static const int WAYS = 13;
static float WAYU[WAYS] = {2.82f, 2.57f, 2.18f, 1.72f, 1.36f, 1.08f, 0.79f, 0.40f, -0.07f, 0.05f, 0.56f, 1.00f, 4.48f}, WAYV[WAYS] = {2.24f, 3.93f, 5.98f, 8.32f, 10.57f, 13.00f, 15.52f, 18.23f, 21.32f, 25.06f, 29.92f, 36.47f, 74.80f};
static float to_way(float u, float v, float& along) {
	float best = 99, run = 0;
	for (int k = 0; k < WAYS - 1; k++) {
		float du = WAYU[k + 1] - WAYU[k], dv = WAYV[k + 1] - WAYV[k], l = std::sqrt(du * du + dv * dv);
		float t = std::min(1.0f, std::max(0.0f, ((u - WAYU[k]) * du + (v - WAYV[k]) * dv) / (l * l)));
		float x = u - WAYU[k] - du * t, y = v - WAYV[k] - dv * t, d = std::sqrt(x * x + y * y);
		if (d < std::fabs(best)) { best = (x * dv - y * du > 0) ? d : -d; along = run + l * t; }
		run += l;
	}
	return best;
}

struct Ground { float h, tone; };
static Ground salt_at(float u, float v, bool full) {      // dry all over (docs/design/greystone.md): plates with their edges pushed up, and cracks between them
	float wu = u + 0.34f * (soft.at(u * 0.12f, v * 0.12f, 0.1f) - 0.5f) + 0.10f * (soft.at(u * 0.5f, v * 0.5f, 0.3f) - 0.5f);
	float wv = v + 0.34f * (soft.at(u * 0.12f, v * 0.12f, 0.6f) - 0.5f) + 0.10f * (soft.at(u * 0.5f, v * 0.5f, 0.8f) - 0.5f);
	float stain = soft.at(u * 0.045f + 0.2f, v * 0.060f, 0.45f), rough = soft.at(u * 0.21f, v * 0.21f, 0.15f);
	float along = 0, way = to_way(u + 0.12f * (rough - 0.5f), v, along), worn = std::exp(-std::pow(std::fabs(way) / 0.24f, 3.0f));
	float flat = 1 / (1 + std::pow(v / AWAY / 6.0f, 2.0f));      // seen from so low, a broad stain far off is squeezed into a stripe, and stripes under an evening sun look like the sea
	float h = 0, tone = 0.5f + 0.9f * (stain - 0.5f) * flat;
	Crust c = plates(wu, wv, 5, 0.92f);
	float crumb = fine_.at(u * 1.9f, v * 1.9f, 0.55f), e = std::fabs(c.edge + 0.045f * (crumb - 0.45f)), thrown = std::min(1.0f, std::max(0.0f, (soft.at(u * 0.31f + 0.4f, v * 0.31f, 0.9f) - 0.27f) * 4)), lip = std::exp(-std::pow(e / 0.036f, 2.6f)) * (0.30f + 0.70f * thrown);
	float open_ = std::min(1.0f, std::max(0.0f, (soft.at(u * 0.55f, v * 0.55f, 0.27f) - 0.40f) * 8));
	float gap = std::exp(-e * e / (moonlit ? 0.00020f : 0.00042f)) * (moonlit ? open_ : 0.40f + 0.60f * open_), side = std::exp(-(e - 0.085f) * (e - 0.085f) / 0.0011f) * thrown;
	float keep = (1 - 0.80f * worn) / (1 + std::pow(v / AWAY / 7.5f, 4.0f));      // further off fields() has the plates
	if (moonlit) {                                                            // as crust.cpp has it: between two plates stands a white ridge the brine has left, not a dark crack. Cracks are ice, or mud
		float girth = 0.022f + 0.080f * soft.at(u * 0.9f, v * 0.9f, 0.62f), wall = std::exp(-std::pow(e / girth, 2.0f)) * (0.15f + 0.85f * thrown), split = gap * std::min(1.0f, std::max(0.0f, (open_ - 0.75f) * 4));
		h += keep * (0.036f * wall * (0.45f + 1.0f * crumb) - 0.018f * split);
		tone += keep * (0.20f * (c.id - 0.5f) + 0.01f + 0.34f * wall * (0.35f + 1.0f * crumb) - 0.25f * split);
	} else h += keep * (0.034f * lip * (0.6f + 0.9f * crumb) - 0.044f * gap);
	if (!moonlit) tone += keep * (0.36f * (c.id - 0.5f) - 0.95f * gap + 0.24f * lip - 0.16f * side);      // one plate is clean, the next one dirty; ice is all of a piece
	if (full) {
		Crust s = plates(wu * 3.3f + 7, wv * 3.3f, 9, 0.95f);
		float g2 = std::exp(-s.edge * s.edge / 0.0030f) * (c.id2 > 0.30f) * (0.4f + 0.8f * crumb);
		if (moonlit) g2 *= 0.35f;                                              // little ridges all over a plate would be worms
		h += keep * 0.011f * g2; tone += keep * 0.10f * g2;
		h += 0.007f * (soft.at(u * 1.9f, v * 1.9f, 0.5f) - 0.5f) + 0.0050f * (fine_.at(u * 2.3f, v * 2.3f, 0.35f) - 0.45f);
		tone += 0.08f * (soft.at(u * 2.7f, v * 2.7f, 0.7f) - 0.5f);
	}
	// Boots have ground it to grey powder, and pushed a low rim to either side
	tone -= 0.17f * worn * (0.45f + 1.0f * soft.at(u * 1.4f, v * 1.4f, 0.6f)); h -= 0.009f * worn;
	float berm = std::exp(-std::pow((std::fabs(way) - 0.33f) / 0.055f, 2.0f)) * (0.3f + 0.7f * rough);
	h += 0.010f * berm; tone += 0.08f * berm;
	return {h, tone};
}

// Further off the plates are too flat to be seen one by one. There every few of them show as one field, and the cracks stay as thin as a line one can still draw:
// what is measured here is the distance to the crack on the picture, not on the ground
struct Field { float tone, line; };
static Field fields(float u, float v) {
	float z = v / AWAY, su = 57.0f / (0.26f * z), sv = 57.0f * NEAR_Z / (AWAY * z * z), tone = 0, line = 0;
	float wu = u + 0.9f * (soft.at(u * 0.05f, v * 0.05f, 0.35f) - 0.5f) + 0.25f * (soft.at(u * 0.21f, v * 0.16f, 0.65f) - 0.5f), wv = v + 1.6f * (soft.at(u * 0.05f, v * 0.05f, 0.85f) - 0.5f) + 0.7f * (soft.at(u * 0.21f, v * 0.16f, 0.15f) - 0.5f);
	float bright = 1 / (1 + std::pow(z / 7.0f, 3.0f));                       // a pale line that lies flat is a glint on water: far off only the cracks are left, and they are dark
	static const float SCALE[2] = {0.46f, 0.25f}, LONG[2] = {0.46f, 0.30f}, FROM[2] = {4.2f, 9.5f}, TILL[2] = {13.0f, 60.0f};
	for (int k = 0; k < 2; k++) {
		float w = std::min(1.0f, std::max(0.0f, (z - FROM[k]) / (0.5f * FROM[k]))) * std::min(1.0f, std::max(0.0f, (TILL[k] - z) / (0.3f * TILL[k])));
		if (w <= 0) continue;
		float ku = SCALE[k] / su, kv = SCALE[k] * LONG[k] / sv;                 // longer away from us than across, or they would look squashed
		Crust c = plates(wu * SCALE[k] + 3.7f * k, wv * SCALE[k] * LONG[k], 21 + k, 0.90f, ku, kv);
		float px = c.edge, sunny = c.nu * SUNU + c.nv * SUNV < 0 ? 1.0f : 0.0f, torn = 0.70f + 0.30f * std::min(1.0f, std::max(0.0f, (soft.at(u * 0.13f, v * 0.09f, 0.5f) - 0.36f) * 6));
		tone += w * torn * (0.32f * bright * sunny * std::exp(-(px - 1.8f) * (px - 1.8f) / 0.9f) ) + w * 0.13f * (c.id - 0.5f); line = std::max(line, w * torn * std::exp(-px * px / 0.60f) * (moonlit ? 0.0f : 1.0f)); if (moonlit) tone += 0.20f * w * torn * std::exp(-px * px / 0.80f);
	}
	return {tone, line};
}

// Long shadows of what stands out there, all of them running away from where the sun goes down. The stakes stand where they do in wall.gd (STAKES)
struct Thing { float x, drop, wide, high; };
static const Thing STANDS[] = {{5.235f, 2.293f, 0.036f, 0.74f}, {3.151f, 1.440f, 0.036f, 0.67f}, {1.825f, 0.996f, 0.036f, 0.77f}, {1.318f, 0.752f, 0.036f, 0.70f}, {0.830f, 0.583f, 0.036f, 0.49f}, {0.463f, 0.463f, 0.036f, 0.75f}, {0.315f, 0.371f, 0.036f, 0.68f}, {0.142f, 0.296f, 0.036f, 0.72f}, {0.149f, 0.228f, 0.036f, 0.63f}, {0.212f, 0.165f, 0.036f, 0.75f}, {0.300f, 0.107f, 0.036f, 0.69f}};
static float shade_at(float u, float v) {
	if (moonlit) return 0;                 // there title.gdshader throws them, from what really stands there
	float s = 0, l = std::sqrt(SUNU * SUNU + SUNV * SUNV), du = -SUNU / l, dv = -SUNV / l, rise = SUNY / l;
	auto cover = [&](float cu, float cv, float half, float high, float reach) {
		float t = (u - cu) * du + (v - cv) * dv, w = std::fabs((u - cu) * dv - (v - cv) * du);
		if (t < -half) return;
		float blur = 0.012f + 0.012f * std::max(t, 0.0f), top = high * (half < 0.1f ? 1.0f : 1 - 0.85f * w / half);
		float in = std::min(1.0f, std::max(0.0f, (half - w) / blur + 0.5f)) * std::min(1.0f, std::max(0.0f, (top - std::max(t, 0.0f) * rise) / (0.02f + 0.02f * std::max(t, 0.0f)) + 0.5f));
		if (t < 0) in *= std::min(1.0f, std::max(0.0f, (std::sqrt(std::max(0.0f, half * half - t * t)) - w) / 0.05f));      // it starts at the foot of the thing, which is round
		s = std::max(s, in * std::exp(-std::max(t, 0.0f) / reach));
	};
	auto close = [&](float cu, float cv, float ru, float rv, float k) { float a = (u - cu) / ru, b = (v - cv) / rv; s = std::max(s, k * std::exp(-(a * a + b * b) * 1.2f)); };      // and the dark right under them
	for (const Thing& a : STANDS) { float z = NEAR_Z / (a.drop + 0.16f); cover(a.x * z * 0.26f, z * 1.87f, a.wide, a.high, a.wide < 0.1f ? 4.5f : 6.0f); if (a.wide > 0.1f) close(a.x * z * 0.26f, z * 1.87f - 0.10f, a.wide * 1.35f, a.wide * 1.1f, 0.75f); }
	// The piers of the bridge (paint_shore.py). They fan out from under the sun: that is what tells ground from water
	static const float PIERS[] = {-12.95f, -11.93f, -10.93f, -9.96f, -8.05f, -7.17f, -6.33f, -5.53f};
	for (float x : PIERS) {
		float size = x < -5.5f ? 1.0f - 0.20f * (x + 13.0f) / 7.5f : 0.8f, drop = 0.115f * size * size, z = NEAR_Z / (drop + 0.16f), k = z * 0.26f;
		cover(x * k, z * AWAY, 0.085f * size * k, 9.0f * k, 11.0f);
	}
	// The tug: from its stern to its stem, as it stands in the picture (paint_shore.py)
	for (int i = 0; i <= 24; i++) {
		float a = i / 24.0f, x = -2.86f + 2.45f * a, drop = 0.335f, z = NEAR_Z / (drop + 0.16f), k = z * 0.26f;
		float high = 0.46f + 0.36f * a; if (a > 0.18f && a < 0.58f) high = 0.80f; if (a > 0.26f && a < 0.36f) high = 1.15f;
		cover(x * k, z * 1.87f, 0.055f * k, high * k, 9.0f);
	}
	return s;
}

static void salt(const char* path, int across) {
	const int W = 2048, H = 240, S = across;
	std::vector<float> out(size_t(W) * H * 6);
#pragma omp parallel for schedule(dynamic, 2)
	for (int row = 0; row < H; row++) for (int col = 0; col < W; col++) {
		float o[6] = {0, 0, 0, 0, 0, 0};
		for (int k = 0; k < S * S; k++) {
			float px = (col + (k % S + hash(col, row, k, 5)) / S) / P - W * 0.5f / P, drop = (row + (k / S + hash(col, row, k, 6)) / S) / P;
			float z = NEAR_Z / (drop + 0.16f), u = px * z * 0.26f, v = z * AWAY, step = std::max(0.006f, 0.0011f * z);
			Ground g = salt_at(u, v, true);
			float hu = salt_at(u + step, v, true).h, hv = salt_at(u, v + step, true).h;
			float calm = 1 / (1 + std::pow(z / 5.5f, 3.0f));      // far off the small stuff would only be noise
			float nu = -(hu - g.h) / step * calm, nv = -(hv - g.h) / step * calm, l = 1 / std::sqrt(nu * nu + nv * nv + 1);
			float lit = std::max(0.0f, (nu * SUNU + nv * SUNV + SUNY) * l) / SUNY, sh = 1, t = 0.02f;
			for (int i = 0; i < 9 && sh > 0; i++, t *= 1.55f) sh = std::min(sh, 1 - (salt_at(u + SUNU * t, v + SUNV * t, false).h - g.h - SUNY * t) * 90);
			sh = 1 - (1 - std::min(1.0f, std::max(0.0f, sh))) * calm;
			// Crystals: one in many is turned just so
			float spark = hash(int(std::floor(u * 60)), int(std::floor(v * 60)), 7, 7) > 0.985f ? 1.0f : 0.0f;
			o[0] += std::min(lit, 4.0f) * sh; o[1] += (0.72f + 0.28f * l) * (1 - 0.6f * std::min(1.0f, std::max(0.0f, -g.h * 22))); o[3] += spark * sh; o[4] += shade_at(u, v);
			Field f = fields(u, v); o[2] += g.tone + f.tone; o[5] += f.line;
		}
		for (int k = 0; k < 6; k++) out[(size_t(row) * W + col) * 6 + k] = o[k] / (S * S);
	}
	FILE* f = fopen(path, "wb"); fwrite(out.data(), 4, out.size(), f); fclose(f);
}

// ------------------------------------------------------------------ the top of the sea wall, seen straight from above: x along it, z towards us
// Laid by harbour builders, driven over by cranes, mended since by whoever had a trowel.
static const float QX = 14.0f, QZ0 = -2.45f, QZ1 = 4.55f, DEEP = P * 0.6157f;
static const float COURSE[] = {-3.2f, -2.30f, -1.42f, -0.46f, 0.36f, 0.56f, 1.36f, 2.10f, 2.30f, 3.16f, 3.95f, 4.9f};    // the two narrow ones hold the crane rails
static const int COURSES = 11;
static std::vector<float> cuts[COURSES];
static bool rail_course(int c) { return c == 4 || c == 7; }
static void lay_out() {
	for (int c = 0; c < COURSES; c++) {
		float x = -16.5f - hash(c, 1, 1, 31); int i = 0;
		while (x < 17) { cuts[c].push_back(x); x += rail_course(c) ? 9.0f : 0.78f + 1.55f * std::pow(hash(c, i++, 2, 31), 1.3f); }
		cuts[c].push_back(x);
	}
}
struct Patch { float x, z, w, d; };
static const Patch CEMENT[] = {{-2.55f, 0.98f, 1.05f, 0.33f}, {5.35f, 2.72f, 1.25f, 0.36f}, {-12.6f, -0.92f, 0.62f, 0.40f}, {9.9f, 0.92f, 0.80f, 0.34f}};
struct Rect { float x0, z0, x1, z1; };
static const Rect GREAT[] = {{-4.95f, -1.42f, -3.05f, 0.36f}, {1.95f, 0.56f, 3.75f, 2.10f}, {-10.3f, 0.56f, -8.75f, 2.10f}, {6.35f, 2.30f, 8.2f, 3.95f}, {-6.1f, 2.30f, -4.3f, 3.95f}, {7.4f, -1.42f, 9.1f, 0.36f}, {11.3f, 0.56f, 12.9f, 2.10f}, {-12.6f, -1.42f, -11.0f, 0.36f}};      // slabs from the lock, two courses deep
static const Rect LOST[] = {{-7.75f, 1.36f, -6.35f, 2.10f}, {4.25f, -0.46f, 5.45f, 0.36f}, {0.35f, 3.16f, 2.0f, 3.95f}};      // gone, and the hole filled with what lay about
static const float BLOOM[][4] = {{-6.4f, -0.35f, 1.15f, 0.34f}, {0.1f, 1.62f, 1.55f, 0.36f}, {4.4f, 1.15f, 0.85f, 0.26f}, {-10.6f, 2.85f, 1.3f, 0.42f}, {10.6f, 2.0f, 1.2f, 0.30f}, {-1.9f, -0.95f, 0.75f, 0.20f}, {3.2f, 3.4f, 1.4f, 0.34f}};      // where brine has stood and dried
struct Quay { float h, tone, id, cement, rust, rail, salt; };
static Quay quay_at(float x, float z, bool full) {
	float wob = soft.at(x * 0.31f, z * 0.31f, 0.12f) - 0.5f, n1 = soft.at(x * 0.55f, z * 0.55f, 0.4f), n2 = fine_.at(x * 0.9f, z * 0.9f, 0.2f), n3 = fine_.at(x * 2.4f, z * 2.4f, 0.7f);
	float zz = z + 0.030f * wob, xx = x + 0.030f * (soft.at(x * 0.31f, z * 0.31f, 0.62f) - 0.5f);
	int c = 0; while (c < COURSES - 1 && zz >= COURSE[c + 1]) c++;
	const std::vector<float>& q = cuts[c]; int i = 0; while (i + 2 < int(q.size()) && xx >= q[i + 1]) i++;
	float x0 = q[i], x1 = q[i + 1], z0 = COURSE[c], z1 = COURSE[c + 1], id = hash(c, i, 3, 31), id2 = hash(c, i, 4, 31), id3 = hash(c, i, 5, 31);
	float ex = std::min(xx - x0, x1 - xx), ez = std::min(zz - z0, z1 - zz), cx = xx - 0.5f * (x0 + x1), cz = zz - 0.5f * (z0 + z1);
	float outside = 9;                     // to the nearest of the great slabs, or of the holes
	for (const Rect& g : GREAT) {
		float dx = std::max(g.x0 - xx, xx - g.x1), dz = std::max(g.z0 - zz, zz - g.z1);
		if (dx < 0 && dz < 0) { x0 = g.x0; x1 = g.x1; z0 = g.z0; z1 = g.z1; int m = int(&g - GREAT); id = hash(m, 1, 7, 33); id2 = hash(m, 2, 7, 33); id3 = 0.70f + 0.3f * hash(m, 3, 7, 33) * (m % 2); ex = std::min(xx - x0, x1 - xx); ez = std::min(zz - z0, z1 - zz); cx = xx - 0.5f * (x0 + x1); cz = zz - 0.5f * (z0 + z1); outside = 9; break; }
		outside = std::min(outside, std::max(dx, dz));
	}
	bool lost_one = false; float hole = 9;
	for (const Rect& g : LOST) {
		float in = std::min(std::min(xx - g.x0, g.x1 - xx), std::min(zz - g.z0, g.z1 - zz)) + 0.05f * (n2 - 0.45f);
		if (in > 0) { lost_one = true; hole = in; } else outside = std::min(outside, -in);
	}
	Quay o{}; o.id = id;
	bool track = rail_course(c);
	float e = std::min(std::min(ex, ez), outside);
	if (!track) {
		// Corners go first: rounded all over, and here and there a piece has come off
		int kx = xx - x0 < x1 - xx ? 0 : 1, kz = zz - z0 < z1 - zz ? 0 : 1;
		float lost = hash(c * 4 + kz, i * 4 + kx, 6, 31), r = lost > 0.72f ? 0.10f + 0.25f * (lost - 0.72f) : 0.035f;
		if (ex < r && ez < r) e = std::min(e, r - std::sqrt((r - ex) * (r - ex) + (r - ez) * (r - ez)));
		if (lost > 0.72f) e = std::min(e, (ex + ez - r * 1.35f) * 0.7f + 0.05f * (n3 - 0.45f));
		e -= 0.040f * std::max(0.0f, n2 - 0.50f) * 2 * (id2 > 0.3f) + 0.010f * n3;
	}
	float joint = 1 - std::min(1.0f, std::max(0.0f, (e - 0.006f) * 55));
	float worn = std::exp(-std::pow((z + 0.35f + 0.25f * std::sin(x * 0.5f)) / 0.62f, 2.0f));          // where everybody walks
	o.h = 0.012f * (id - 0.5f) + 0.020f * (id2 - 0.5f) * cx + 0.034f * (id3 - 0.5f) * cz - 0.018f * std::exp(-std::max(e, 0.0f) / 0.022f);
	o.tone = 0.5f + 0.34f * (id - 0.5f) + 0.26f * (n1 - 0.5f) + 0.14f * (n2 - 0.45f) + 0.07f * worn;
	// Blotches left by weather: flat, with an edge, a few on each stone
	float blot = soft.at(x * 0.42f + id * 3, z * 0.52f + id2 * 3, 0.9f) + 0.22f * (n2 - 0.45f);
	o.tone += -0.13f * (blot > 0.60f) - 0.08f * (blot > 0.68f) + 0.11f * (blot < 0.40f) + 0.07f * (blot < 0.32f);
	if (full) {
		float a = id3 < 0.5f ? 0.6f : -0.7f, chis = std::sin((x * std::cos(a) + z * std::sin(a)) * 86 + 3 * n2 * 2);   // the marks of the chisel
		float cut = (1 - worn) * (id2 > 0.70f), quiet = id2 < 0.52f ? 0.30f : 1.0f;      // on some stones only, and every other one is worn smooth: the eye wants a place to rest
		o.h += 0.0016f * chis * cut; o.tone += 0.030f * chis * cut;
		o.h += quiet * (0.010f * (n3 - 0.45f) * (1 - 0.6f * worn) - 0.016f * std::max(0.0f, n3 - 0.66f) * 3);
		o.tone -= quiet * 0.55f * std::max(0.0f, n3 - 0.64f) * 3;
	}
	if (!track && id3 > 0.66f && x1 - x0 > 1.0f) {                 // broken across
		float a = 0.5f + 1.9f * id, l = (cx - 0.3f * (id2 - 0.5f)) * std::sin(a) + cz * std::cos(a) + 0.16f * (n1 - 0.5f) + 0.05f * (n2 - 0.45f), d = std::fabs(l);
		o.h -= 0.022f * std::exp(-d * d / 0.00016f) - 0.010f * (l > 0) * (id - 0.4f); o.tone -= 0.38f * std::exp(-d * d / 0.00022f);
	}
	if (lost_one) {
		Crust s = plates(x * 5.2f, z * 5.2f, 19, 0.8f);
		float dome = std::min(1.0f, std::max(0.0f, s.edge * 4.5f));
		o.h = -0.030f + 0.034f * std::sqrt(dome) + 0.010f * (s.id - 0.5f) - 0.03f * std::exp(-hole / 0.03f);
		o.tone = 0.22f + 0.50f * dome * (0.55f + 0.6f * s.id) + 0.16f * (n2 - 0.45f); o.id = s.id2; joint = 1 - std::min(1.0f, s.edge * 14);
	}
	o.h -= 0.040f * joint; o.tone -= 0.42f * joint;
	// Salt in the joints, blown there from the right
	o.salt = joint * std::min(1.0f, std::max(0.0f, (soft.at(x * 0.22f, z * 0.30f, 0.33f) + 0.25f * (n3 - 0.45f) - 0.52f) * 7));
	for (const Patch& p : CEMENT) {
		float in = std::min(p.w - std::fabs(x - p.x), p.d - std::fabs(z - p.z)) + 0.20f * (n1 - 0.5f) + 0.07f * (n2 - 0.45f);
		float m = std::min(1.0f, std::max(0.0f, in * 40)); if (m <= 0) continue;
		float arcs = std::sin(std::sqrt((x - p.x + 0.9f) * (x - p.x + 0.9f) + (z - p.z - 1.1f) * (z - p.z - 1.1f)) * 48 + 2 * n1);
		float h = 0.006f + 0.0016f * arcs - 0.010f * std::exp(-in / 0.03f), tone = 0.60f + 0.035f * arcs + 0.16f * (n1 - 0.5f) + 0.10f * (n2 - 0.45f);
		float crack = std::fabs(soft.at(x * 0.5f + 0.3f, z * 0.5f, 0.77f) - 0.5f); if (crack < 0.006f && n1 > 0.52f) h -= 0.012f, tone -= 0.26f;
		o.h += (h - o.h) * m; o.tone += (tone - o.tone) * m; o.salt *= 1 - m; o.cement = std::max(o.cement, m);
	}
	for (int k = 0; k < COURSES; k++) if (rail_course(k)) {          // the crane rails. One length of the front one was worth more as scrap
		float m = 0.5f * (COURSE[k] + COURSE[k + 1]), d = z - m, a = std::fabs(d);
		bool gone = k == 7 ? (x > -5.9f && x < -1.35f) : (x > 6.3f && x < 7.75f);
		o.rust = std::max(o.rust, std::exp(-std::max(a - 0.09f, 0.0f) / (0.05f + 0.16f * soft.at(x * 0.5f, 0.3f, 0.5f))) * std::min(1.0f, std::max(0.0f, (soft.at(x * 0.7f, z * 0.25f, 0.65f) - 0.36f) * 3.6f)));
		if (a > 0.105f) continue;
		float fill = std::min(1.0f, std::max(0.0f, (soft.at(x * 0.27f, 0.7f, 0.15f) - 0.50f) * 5 + 0.30f)), sand = -0.045f + 0.040f * fill + 0.010f * (n2 - 0.45f);
		o.h = sand; o.tone = 0.42f + 0.10f * n2; o.salt = 0.12f + 0.62f * fill * (0.5f + n2); o.cement = 0;
		if (gone) { float b = x / 0.62f - std::floor(x / 0.62f) - 0.5f; if (std::fabs(b) * 0.62f < 0.030f && a < 0.030f && fill < 0.75f) o.h = -0.08f, o.tone = 0.05f, o.salt = 0; continue; }
		if (a < 0.056f) {
			float j = std::fabs(x / 6.0f - std::floor(x / 6.0f + 0.5f)) * 6.0f;
			o.h = 0.016f - 0.018f * std::pow(a / 0.056f, 4.0f) - 0.05f * (j < 0.010f); o.tone = 0.46f + 0.5f * (n2 - 0.45f) + 0.16f * (a < 0.022f); o.rail = 1; o.salt = 0; o.rust = 1;
			if (fill > 0.985f && n2 > 0.5f) o.salt = 0.5f, o.rail = 0.5f;
		}
	}
	// Loose salt: it lies along the foot of the wall and runs over the stones in tails, down the wind
	float al = -0.929f * x + 0.371f * z, ac = 0.371f * x + 0.929f * z;
	float tail = 0.6f * soft.at(al * 0.10f, ac * 0.85f, 0.21f) + 0.4f * fine_.at(al * 0.16f, ac * 1.5f, 0.5f), foot = std::exp(-std::max(0.0f, z + 2.22f) / (0.10f + 0.30f * soft.at(x * 0.24f, 0.4f, 0.9f)));
	float loose = std::min(1.0f, std::max(0.0f, (tail - 0.565f + 0.10f * (soft.at(x * 0.11f, z * 0.16f, 0.05f) - 0.5f)) * 9.0f - 2.2f * std::max(0.0f, o.h - 0.004f) * 20)) * 0.62f;
	float bank = std::min(1.0f, std::max(0.0f, (foot - 0.42f + 0.5f * (n2 - 0.45f)) * 4));
	loose = std::max(loose, bank); o.h += 0.05f * bank * foot * (1 - o.rail);
	o.salt = std::max(o.salt, loose * (o.rail > 0.5f ? 0.4f : 1.0f));
	for (const auto& b : BLOOM) {
		float r = std::sqrt((x - b[0]) * (x - b[0]) / (b[2] * b[2]) + (z - b[1]) * (z - b[1]) / (b[3] * b[3])) + 0.85f * (n1 - 0.5f) + 0.35f * (n2 - 0.45f);
		if (r > 1.25f) continue;
		float broken = std::min(1.0f, std::max(0.0f, (soft.at(x * 0.55f + 0.2f, z * 0.8f, 0.61f) - 0.42f) * 6));
		float ring = std::exp(-std::pow((r - 0.94f) / (r > 0.94f ? 0.05f : 0.16f), 2.0f)) * broken;
		float crust = std::min(1.0f, std::max(0.0f, (1.0f - r) * 2.4f)) * (0.10f + 0.80f * std::min(1.0f, std::max(0.0f, (n3 - 0.46f) * 4.5f)));
		o.salt = std::max(o.salt, std::min(0.80f, ring * (0.30f + 0.65f * n2) + 0.75f * crust) * (o.rail > 0.5f ? 0.3f : 1.0f)); o.tone -= 0.07f * (r < 1.0f); o.h += 0.006f * crust;
	}
	// The brine that runs out of fresh salt leaves its rims there every day
	float pr = std::sqrt((x - 7.75f) * (x - 7.75f) / 1.25f + (z + 0.46f) * (z + 0.46f) * 7.5f) + 0.75f * (n1 - 0.5f) + 0.34f * (n2 - 0.45f);
	float rim = std::exp(-std::pow((pr - 0.84f) / (pr > 0.84f ? 0.05f : 0.20f), 2.0f));
	o.salt = std::max(o.salt, std::min(0.85f, rim * (0.35f + 0.75f * n2) + 0.5f * (pr < 0.84f) * std::min(1.0f, std::max(0.0f, (n3 - 0.46f) * 4.5f)))); o.tone -= 0.16f * (pr < 0.95f);
	return o;
}

static void quay(const char* path, int across) {
	lay_out();
	const int W = int(2 * QX * P), H = int((QZ1 - QZ0) * DEEP), S = across;
	std::vector<float> out(size_t(W) * H * 9);
#pragma omp parallel for schedule(dynamic, 2)
	for (int row = 0; row < H; row++) for (int col = 0; col < W; col++) {
		float o[9] = {0};
		for (int k = 0; k < S * S; k++) {
			float x = (col + (k % S + 0.5f) / S) / P - QX, z = QZ0 + (row + (k / S + 0.5f) / S) / DEEP, d = 0.006f;
			Quay g = quay_at(x, z, true);
			float nx = -(quay_at(x + d, z, true).h - g.h) / d, nz = -(quay_at(x, z + d, true).h - g.h) / d, l = 1 / std::sqrt(nx * nx + nz * nz + 1);
			float around = 0;               // how much of the sky it sees
			for (int i = 0; i < 8; i++) { float a = i * 0.7854f; around += std::max(0.0f, quay_at(x + 0.05f * std::cos(a), z + 0.05f * std::sin(a), false).h - g.h); }
			o[0] += nx * l; o[1] += nz * l; o[2] += 1 / (1 + around * 9); o[3] += g.tone; o[4] += g.id; o[5] += g.cement; o[6] += g.rust; o[7] += g.rail; o[8] += g.salt;
		}
		for (int k = 0; k < 9; k++) out[(size_t(row) * W + col) * 9 + k] = o[k] / (S * S);
	}
	FILE* f = fopen(path, "wb"); fwrite(out.data(), 4, out.size(), f); fclose(f);
	printf("%d %d\n", W, H);
}

int main(int n, char** a) {
	heads(big, 6, 11, 1.0f, false);
	heads(fine_, 8, 31, 0.62f, false); heads(fine_, 16, 47, 0.38f, true);
	heads(dome, 6, 11, 1.0f, false, true); heads(domes, 8, 31, 0.62f, false, true); heads(domes, 16, 47, 0.38f, true, true);
	soft_noise(soft, 6, 71, 0.571f, false); soft_noise(soft, 12, 73, 0.286f, true); soft_noise(soft, 24, 79, 0.143f, true);
	auto num = [&](int i, float d) { return n > i ? float(atof(a[i])) : d; };
	if (!strcmp(a[1], "quay")) quay(a[2], int(num(3, 3)));
	if (n > 5 && !strcmp(a[5], "moon")) {      // the title: the same lake seen towards the town. Numbers from title.gd: the eye 2.82 metres up, a longer lens
		moonlit = true;
		SUNU = -0.40f; SUNV = 0.80f; SUNY = 0.34f; AWAY = 3.64f;
		for (int i = 0; i < WAYS; i++) { float t = i / 4.0f; WAYU[i] = 1.55f - 2.42f * t; WAYV[i] = 17.0f - 12.5f * t; }      // the foot path on the right of the stakes
	}
	if (!strcmp(a[1], "salt")) salt(a[2], int(num(3, 4)));
	if (!strcmp(a[1], "sky")) evening(a[2], int(num(3, 2)), num(4, 0));
}
