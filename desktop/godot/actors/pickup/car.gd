extends RefCounted
## The shop's four-seat pickup on short rear tracks. +Z is the nose, origin on the ground between the axles.
## 5.6 long from bumper to tailgate and 2.4 wide, the footprint Travel uses. The spare wheel hangs out another quarter metre.
## Four places take equipment: bed (large seat), bonnet (small seat), the pair of sides, and the tail.
## A grey cap means the place is there but not opened, a yellow ring means something can go on.
## armed opens bed and bonnet: mount, gun head, machine gun, and the plate from the side yard.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const Guns = preload("guns.gd")
const BODY := "4a9a94"
const SHADE := "2b5a62"
const PLATE := "7d7d56"
const PRIMER := "a4553a"
const GLASS := "24344a"
const WHEEL := Vector3(0.93, 0.59, 1.70)
const TRACK := Vector3(0.93, 0.0, -1.58)
const RING := Vector3(0, 0.99, -1.50)
const MOUNT := 1.0   # height of the mating ring above the bed
const OLIVE := "6f7050"
const BONNET := Vector3(-0.60, 1.45, 1.60)   # small seat, on the passenger's wing so the lid still lifts
## Room kept clear for the two places that open later. Sides are given for +X and mirrored.
const SIDE_ROOM := AABB(Vector3(0.90, 1.35, -2.50), Vector3(0.30, 0.60, 1.50))
const TAIL_ROOM := AABB(Vector3(0.14, 1.32, -3.10), Vector3(0.62, 0.70, 0.42))

var lamps: Array = []
var six := false   # two rear axles instead of the short tracks
var carrying := true   # cans and sand boards on the sides
var bonnet_gun := true   # false leaves the opened small seat empty
var rolling := false   # wheels and belts as parts of their own, see pickup.gd
var wheels: Array[MeshInstance3D] = []
var belts: Array = []   # for each side the belt at every phase of one link
var link := 0.0   # length of a link
var turret: Node3D   # with rolling and armed: turns on its ring, the barrel slides in it, the small gun turns on its own
var barrel: Node3D
var small: Node3D
const PHASES := 4


func build(root: Node3D, mat: Material, place := Transform3D.IDENTITY, armed := false, axles := false, gun := "long", lift := 0.0) -> Node3D:
	six = axles
	var holder := Node3D.new()
	holder.transform = place
	root.add_child(holder)
	var k := Kit.new(41)
	chassis(k)
	for s: float in [-1.0, 1.0]:
		body_side(k, s)
		if carrying:
			side_load(k, s)
		var from := k.mark()
		k.tyre(Vector3(s * WHEEL.x, WHEEL.y, WHEEL.z), 0.59, 0.46, Kit.turn(0, 0, -s * PI / 2), "2b2833", "c9b48a")
		hub(k, s)
		if rolling:
			var at := Vector3(s * WHEEL.x, WHEEL.y, WHEEL.z)
			wheels.append(k.cut(from, at).bake(holder, "Wheel", mat))
			wheels[-1].position = at
		if six:
			for z: float in [-0.60, 0.60]:
				k.tyre(Vector3(s * TRACK.x, 0.55, TRACK.z + z), 0.55, 0.44, Kit.turn(0, 0, -s * PI / 2), "2b2833", "c9b48a")
		else:
			var dice := k.rng.state
			var start := k.mark()
			belt_of(k, s)
			if rolling:
				var phases := [k.cut(start, Vector3.ZERO).bake(holder, "Belt", mat)]
				for i in range(1, PHASES):
					var b := Kit.new()
					b.rng.state = dice   # the same worn links, a little further on
					belt_of(b, s, float(i) / PHASES)
					phases.append(b.bake(holder, "Belt", mat))
					phases[-1].hide()
				belts.append(phases)
			track(k, s)
	nose(k)
	cab(k, armed)
	bed(k, not armed)
	if armed:
		pedestal(k)
		armour(k)
		if gun != "":
			var top := RING + Vector3(0, MOUNT + lift, 0)
			var parts := {}
			var from := k.mark()
			k.push(Transform3D(Basis.IDENTITY, top))
			Guns.head(k, gun, parts, rolling)
			k.pop()
			if rolling:
				turret = _apart(k, from, top, holder, "Turret", mat)
				if parts.has("barrel"):
					barrel = parts.barrel.bake(turret, "Barrel", mat)
					barrel.position = parts.pivot - top
		if bonnet_gun:
			var from := k.mark()
			k.push(Transform3D(Basis.from_scale(Vector3.ONE * 1.18), BONNET))
			Guns.machine_gun(k)
			k.pop()
			if rolling:
				small = _apart(k, from, BONNET, holder, "Machine gun", mat)
	else:
		cover(k)
	bonnet_seat(k, armed)
	spare_places(k)
	k.bake(holder, "Car", mat)
	return holder


## What was drawn since a mark, as a part of its own that turns about the pivot.
static func _apart(k: Kit, from: Vector2i, pivot: Vector3, holder: Node3D, title: String, mat: Material) -> Node3D:
	var node: Node3D = k.cut(from, pivot).bake(holder, title, mat)
	node.position = pivot
	return node


## One flat piece facing away from the middle of the car, whichever way the corners were given.
static func face(k: Kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, tint, m := Kit.PAINT, wear := 0.35) -> void:
	if (b - a).cross(c - a).dot(out) >= 0.0:
		k.quad(a, b, c, d, tint, m, wear)
	else:
		k.quad(b, a, d, c, tint, m, wear)


## Half width of the body at a height: upright below the crease, leaning in above it.
static func half(y: float) -> float:
	if y < 0.76:
		return 0.90 + 0.09 * smoothstep(0.50, 0.76, y)
	return 0.99 if y < 1.04 else 0.99 - (y - 1.04) * 0.24


static func front_arch(z: float) -> float:
	return 0.60 + 0.64 * clampf((0.88 - absf(z - WHEEL.z)) / 0.34, 0.0, 1.0)


func rear_arch(z: float) -> float:
	return 0.60 + 0.60 * clampf(((1.26 if six else 1.08) - absf(z - TRACK.z)) / (0.30 if six else 0.52), 0.0, 1.0)


static func belt(z: float) -> float:
	if z < -0.76:
		return 1.30
	return 1.36 if z < 1.16 else 1.36 - 0.05 * smoothstep(1.16, 2.40, z)


func panel(k: Kit, s: float, z0: float, z1: float, low: Callable, high: Callable, tint, wear: float, n := 1, m := Kit.PAINT) -> void:
	var tone := Color(tint)
	var seed_value := k.r(0, 64)
	var y0 := 9.0
	var y1 := 0.0
	for i in n + 1:
		var z := lerpf(z0, z1, float(i) / n)
		y0 = minf(y0, low.call(z))
		y1 = maxf(y1, high.call(z))
	var size := Vector2(z1 - z0, y1 - y0)
	for i in n:
		var za := lerpf(z0, z1, float(i) / n)
		var zb := lerpf(z0, z1, float(i + 1) / n)
		for j in 4:
			var cuts := [0.0, 0.76, 1.04, 1.18, 3.0]
			var pts: Array = []
			for e in [[za, j], [zb, j], [zb, j + 1], [za, j + 1]]:
				var lo: float = low.call(e[0])
				var hi: float = high.call(e[0])
				var y: float = clampf(cuts[e[1]], lo, hi)
				pts.append(Vector3(s * half(y), y, e[0]))
			if absf(pts[3].y - pts[0].y) + absf(pts[2].y - pts[1].y) < 0.002:
				continue
			var order := [1, 0, 3, 2] if s > 0.0 else [0, 1, 2, 3]
			var a: Vector3 = pts[order[0]]
			var nrm: Vector3 = (pts[order[1]] - a).cross(pts[order[2]] - a)
			if nrm.length_squared() < 1e-10:
				nrm = (pts[order[2]] - a).cross(pts[order[3]] - a)
			var at: int = k.pos.size()
			for o in order:
				var p: Vector3 = pts[o]
				k.vert(p, nrm.normalized(), tone, Vector2((z1 - p.z) if s > 0.0 else (p.z - z0), p.y - y0), size, m, wear, seed_value)
			k.idx.append_array(PackedInt32Array([at, at + 2, at + 1, at, at + 3, at + 2]))


func chassis(k: Kit) -> void:
	k.box(Vector3(0, 0.60, -0.20), Vector3(1.30, 0.24, 4.8), "2f2b38", Kit.STEEL, 0.5)
	k.box(Vector3(0, 0.82, -0.15), Vector3(1.46, 0.34, 4.6), "2a2733", Kit.STEEL, 0.3)
	k.rod(Vector3(-0.9, WHEEL.y, WHEEL.z), Vector3(0.9, WHEEL.y, WHEEL.z), 0.09, "4b4351", Kit.STEEL)
	for s: float in [-1.0, 1.0]:
		# Rock slider: two scaffold pipes and three struts
		k.rod(Vector3(s * 1.08, 0.50, -0.40), Vector3(s * 1.08, 0.50, 0.84), 0.055, "8a6a5a", Kit.STEEL, 0.6, 8)
		k.rod(Vector3(s * 0.98, 0.56, -0.40), Vector3(s * 0.98, 0.56, 0.84), 0.045, "5d5563", Kit.STEEL, 0.6, 8)
		for z: float in [-0.30, 0.22, 0.74]:
			k.beam(Vector3(s * 0.80, 0.58, z), Vector3(s * 1.08, 0.50, z), 0.06, 0.05, "5d5563", Kit.STEEL, 0.5)
		for i in 5:
			k.lathe(Vector3(s * 0.58, 0.74 + i * 0.09, WHEEL.z), [Vector2(0.10, 0), Vector2(0.14, 0.02), Vector2(0.14, 0.05), Vector2(0.10, 0.07)], T.OCHRE, Kit.PAINT, 0.3, Basis.IDENTITY, 10)


func body_side(k: Kit, s: float) -> void:
	var over_front := func(z: float) -> float: return maxf(0.60, front_arch(z))
	var over_rear := func(z: float) -> float: return maxf(0.60, rear_arch(z))
	# Built from three trucks: one door in red lead, one wing in somebody else's olive
	panel(k, s, -2.76, -0.78, over_rear, belt, BODY, 0.45, 28)
	panel(k, s, -0.76, 0.14, over_rear, belt, PRIMER if s > 0.0 else BODY, 0.45, 12)
	panel(k, s, 0.16, 1.02, over_front, belt, BODY, 0.38, 10)
	panel(k, s, 1.04, 2.40, over_front, belt, BODY if s > 0.0 else "7b7f5c", 0.48, 24)
	# Boat stripe under the glass: cream over rust, as on the wheelhouse
	for seg in [[-2.75, -0.79], [-0.75, 0.13], [0.17, 1.01], [1.05, 2.38]]:
		if (s > 0.0 and seg[0] == -0.75) or (s < 0.0 and seg[0] == 1.05):
			continue
		for lay in [[1.17, 1.235, T.CREAM, 0.5], [1.135, 1.165, T.RUST, 0.4]]:
			var x0 := s * (half(lay[0]) + 0.004)
			var x1 := s * (half(lay[1]) + 0.004)
			var z0: float = seg[0]
			var z1: float = seg[1]
			face(k, Vector3(x0, lay[0], z0), Vector3(x0, lay[0], z1), Vector3(x1, lay[1], z1), Vector3(x1, lay[1], z0), Vector3(s, 0, 0), lay[2], Kit.PAINT, lay[3])
	# Flat-topped wings standing clear of the body, bolted on in three pieces
	var r0 := 1.26 if six else 1.08
	var r1 := 0.94 if six else 0.56
	var fr := [Vector3(0, 0.62, WHEEL.z - 0.90), Vector3(0, 1.26, WHEEL.z - 0.54), Vector3(0, 1.26, WHEEL.z + 0.52), Vector3(0, 0.98, WHEEL.z + 0.80)]
	var rr := [Vector3(0, 0.70, TRACK.z - r0), Vector3(0, 1.22, TRACK.z - r1), Vector3(0, 1.22, TRACK.z + r1), Vector3(0, 0.62, TRACK.z + r0)]
	for line in [fr, rr]:
		for i in 3:
			k.beam(line[i] + Vector3(s * 1.05, 0, 0), line[i + 1] + Vector3(s * 1.05, 0, 0), 0.26, 0.07, "413c48", Kit.PAINT, 0.42)
			for j in 3:
				var p: Vector3 = (line[i] as Vector3).lerp(line[i + 1], (j + 0.5) / 3.0) + Vector3(s * 1.185, 0, 0)
				k.box(p, Vector3(0.02, 0.035, 0.035), "a39a98", Kit.STEEL, 0.0)
	for z: float in [-0.56, 0.36]:
		k.box(Vector3(s * (half(1.08) + 0.02), 1.08, z), Vector3(0.05, 0.045, 0.17), "cfc4b4", Kit.STEEL, 0.1)
	# Welded patch with its bead showing
	k.box(Vector3(s * (half(0.88) + 0.004), 0.88, 0.62), Vector3(0.02, 0.24, 0.30), "8a7f86", Kit.STEEL, 0.55, Kit.turn(0, s * 0.12))
	# Mirror on a tube arm, rag wound round it
	k.rod(Vector3(s * 0.90, 1.40, 1.02), Vector3(s * 1.14, 1.52, 1.06), 0.022, T.IRON, Kit.STEEL, 0.2, 6)
	k.rod(Vector3(s * 0.98, 1.44, 1.033), Vector3(s * 1.06, 1.48, 1.047), 0.036, "c7a46c", Kit.CLOTH, 0.0, 6)
	k.box(Vector3(s * 1.17, 1.56, 1.06), Vector3(0.13, 0.21, 0.06), T.CREAM, Kit.PAINT, 0.4)


## What hangs outside the bed: two cans one side, sand boards the other. Comes off when a side place is used.
func side_load(k: Kit, s: float) -> void:
	if s > 0.0:
		for z: float in [-0.98, -1.30]:
			k.box(Vector3(1.05, 1.42, z), Vector3(0.16, 0.36, 0.27), T.RUST if z > -1.1 else OLIVE, Kit.PAINT, 0.45)
			k.box(Vector3(1.05, 1.62, z), Vector3(0.05, 0.05, 0.18), T.IRON, Kit.STEEL, 0.2)
		k.box(Vector3(1.14, 1.42, -1.14), Vector3(0.02, 0.05, 0.66), "c7a46c", Kit.CLOTH, 0.0)
	else:
		for i in 2:
			k.box(Vector3(-1.03 - i * 0.05, 1.42, -1.76), Vector3(0.035, 0.27, 1.30), ["d08a36", "b8752e"][i], Kit.PAINT, 0.5)
		for i in 7:
			k.box(Vector3(-1.105, 1.42, -2.28 + i * 0.17), Vector3(0.012, 0.13, 0.07), "4a3a34", Kit.PAINT, 0.0)


func hub(k: Kit, s: float) -> void:
	# Hub motor from an older world, one amber ring still lit
	var rot := Kit.turn(0, 0, -s * PI / 2)
	var o := Vector3(s * (WHEEL.x + 0.13), WHEEL.y, WHEEL.z)
	k.lathe(o, [Vector2(0.20, 0), Vector2(0.20, 0.10), Vector2(0.15, 0.13), Vector2(0, 0.13)], "57606e", Kit.PAINT, 0.15, rot, 14)
	k.lathe(o + Vector3(s * 0.125, 0, 0), [Vector2(0.085, 0), Vector2(0.125, 0.012), Vector2(0.13, 0.0)], "ffb050", Kit.GLOW, 0.0, rot, 14)
	k.lathe(o + Vector3(s * 0.13, 0, 0), [Vector2(0.07, 0), Vector2(0.06, 0.04), Vector2(0, 0.04)], T.CREAM, Kit.PAINT, 0.2, rot, 10)


## Drive sprocket on top, two idlers below: place seen from the side, radius.
const COGS := [[Vector2(-0.70, 0.27), 0.22], [Vector2(0.70, 0.27), 0.22], [Vector2(0.0, 0.92), 0.24]]


## The belt of a three-cornered bolt-on track, moved on by a part of a link.
func belt_of(k: Kit, s: float, phase := 0.0) -> void:
	var o := Vector3(s * TRACK.x, 0, TRACK.z)
	var raw := PackedVector2Array()
	for i in 240:
		var a := TAU * i / 240.0
		var n := Vector2(sin(a), cos(a))
		var best := -9.0
		var hit := Vector2.ZERO
		for w in COGS:
			var d: float = (w[0] as Vector2).dot(n) + w[1]
			if d > best:
				best = d
				hit = (w[0] as Vector2) + n * float(w[1])
		raw.append(hit)
	raw.append(raw[0])
	var total := 0.0
	for i in 240:
		total += raw[i].distance_to(raw[i + 1])
	var count := 34
	var step := total / count
	link = step
	var walked := 0.0
	var next := phase * step
	var pts: Array = []
	for i in 240:
		var len := raw[i].distance_to(raw[i + 1])
		while next <= walked + len and pts.size() < count and len > 0.0:
			pts.append([raw[i].lerp(raw[i + 1], (next - walked) / len)])
			next += step
		walked += len
	for i in pts.size():
		var p: Vector2 = pts[i][0]
		var q: Vector2 = pts[(i + 1) % pts.size()][0]
		var m := (p + q) * 0.5
		var d := (q - p).normalized()
		var along := Vector3(0, d.y, d.x)
		var out := Vector3(1, 0, 0).cross(along).normalized()
		if out.dot(Vector3(0, m.y - 0.5, m.x)) < 0.0:
			out = -out
		var rot := Basis(along.cross(out) * -1.0, out, along).orthonormalized()
		if rot.determinant() < 0.0:
			rot.x = -rot.x
		var c := o + Vector3(0, m.y, m.x)
		k.box(c - out * 0.03, Vector3(0.46, 0.06, step * 1.04), "2c2934", Kit.RUBBER, 0.2, rot)
		k.box(c + out * 0.025, Vector3(0.48, 0.07, step * 0.46), "46414c", Kit.RUBBER, 0.2, rot)
		k.box(c + out * 0.005 + Vector3(s * 0.20, 0, 0), Vector3(0.05, 0.09, step * 0.6), "77707a", Kit.STEEL, 0.4, rot)


## What the belt runs on, and the plate that bolts it to the axle.
func track(k: Kit, s: float) -> void:
	var rot2 := Kit.turn(0, 0, -s * PI / 2)
	var x := s * (TRACK.x + 0.05)
	for w in COGS:
		var c := Vector3(x, (w[0] as Vector2).y, TRACK.z + (w[0] as Vector2).x)
		var rad: float = float(w[1]) - 0.045
		k.lathe(c, [Vector2(rad, -0.18), Vector2(rad, 0.13), Vector2(rad * 0.78, 0.15), Vector2(rad * 0.66, 0.08), Vector2(rad * 0.34, 0.10), Vector2(rad * 0.30, 0.17), Vector2(0, 0.17)], "c9b48a", Kit.PAINT, 0.5, rot2, 14)
	for z: float in [-0.25, 0.25]:
		k.lathe(Vector3(x, 0.20, TRACK.z + z), [Vector2(0.13, -0.16), Vector2(0.13, 0.10), Vector2(0.09, 0.12), Vector2(0, 0.12)], "8c8088", Kit.STEEL, 0.4, rot2, 12)
	# Frame plate
	var a := Vector3(x + s * 0.05, 0.34, TRACK.z - 0.62)
	var b := Vector3(x + s * 0.05, 0.34, TRACK.z + 0.62)
	var top := Vector3(x + s * 0.05, 0.86, TRACK.z)
	for e in [[a, b], [a, top], [b, top]]:
		k.beam(e[0], e[1], 0.07, 0.12, T.RUST, Kit.PAINT, 0.55)
	k.box(Vector3(x + s * 0.02, 0.52, TRACK.z), Vector3(0.06, 0.30, 0.50), "8f3f2b", Kit.PAINT, 0.5)


func nose(k: Kit) -> void:
	# Short square bonnet: broad scoop in the middle, louvres either side with a dull heat behind them
	var z0 := 1.18
	var z1 := 2.34
	var y0 := belt(z0)
	var y1 := belt(z1)
	var up := Vector3.UP
	for s: float in [-1.0, 1.0]:
		face(k, Vector3(s * half(y0), y0, z0), Vector3(s * 0.50, y0 + 0.09, z0), Vector3(s * 0.50, y1 + 0.08, z1 - 0.04), Vector3(s * half(y1), y1, z1 + 0.02), up, BODY if s > 0.0 else "7b7f5c", Kit.PAINT, 0.42)
		for i in 3:
			if s < 0.0 and i < 2:
				continue   # the small seat stands here
			var z := 1.42 + i * 0.24
			k.box(Vector3(s * 0.72, y0 + 0.055, z), Vector3(0.24, 0.03, 0.11), "26222c", Kit.PAINT, 0.0, Kit.turn(0, 0.05, -s * 0.18))
			k.box(Vector3(s * 0.72, y0 + 0.066, z + 0.025), Vector3(0.20, 0.03, 0.025), "b4501e", Kit.GLOW, 0.0, Kit.turn(0, 0.05, -s * 0.18))
	face(k, Vector3(-0.50, y0 + 0.09, z0), Vector3(0.50, y0 + 0.09, z0), Vector3(0.50, y1 + 0.08, z1 - 0.04), Vector3(-0.50, y1 + 0.08, z1 - 0.04), up, BODY, Kit.PAINT, 0.5)
	# Scoop hammered out of a cream roof panel
	k.box(Vector3(0, y0 + 0.13, 1.66), Vector3(0.64, 0.13, 0.76), T.CREAM, Kit.PAINT, 0.62, Kit.turn(0, 0.05))
	k.box(Vector3(0, y0 + 0.13, 2.045), Vector3(0.54, 0.085, 0.02), "1d1a24", Kit.PAINT, 0.0)
	for x: float in [-0.14, 0.14]:
		k.box(Vector3(x, y0 + 0.13, 2.05), Vector3(0.03, 0.09, 0.03), "8a7f86", Kit.STEEL, 0.3)
	for x: float in [-0.38, 0.38]:
		k.beam(Vector3(x, y0 + 0.105, 1.30), Vector3(x, y1 + 0.095, 2.24), 0.05, 0.02, T.RUST, Kit.PAINT, 0.4)
	# Upright armoured face in three flats, two round lamps sunk in square housings
	face(k, Vector3(-0.62, 0.72, 2.46), Vector3(0.62, 0.72, 2.46), Vector3(0.62, y1 + 0.08, 2.32), Vector3(-0.62, y1 + 0.08, 2.32), Vector3(0, 0.1, 1), SHADE, Kit.PAINT, 0.35)
	for s: float in [-1.0, 1.0]:
		face(k, Vector3(s * 0.62, 0.72, 2.46), Vector3(s * 0.96, 0.72, 2.34), Vector3(s * half(y1), y1, 2.30), Vector3(s * 0.62, y1 + 0.05, 2.33), Vector3(s * 0.3, 0.1, 1), BODY if s > 0.0 else "7b7f5c", Kit.PAINT, 0.42)
		face(k, Vector3(s * 0.96, 0.72, 2.34), Vector3(s * half(1.0), 0.72, 2.28), Vector3(s * half(y1), y1, 2.28), Vector3(s * half(y1), y1, 2.31), Vector3(s, 0, 0.6), BODY, Kit.PAINT, 0.4)
		var o := Vector3(s * 0.765, 1.02, 2.40)
		var rot := Kit.turn(s * 0.34, 0.0, 0.0) * Kit.turn(0, PI / 2)
		k.box(o, Vector3(0.32, 0.34, 0.12), "2a2631", Kit.PAINT, 0.2, Kit.turn(s * 0.34))
		k.lathe(o + Vector3(s * 0.02, 0, 0.05), [Vector2(0.135, 0), Vector2(0.15, 0.03), Vector2(0.15, 0.06), Vector2(0.115, 0.05)], "b98a4a", Kit.BRONZE, 0.2, rot, 14)
		k.lathe(o + Vector3(s * 0.02, 0, 0.05), [Vector2(0.115, 0.045), Vector2(0.06, 0.07), Vector2(0, 0.075)], "d8a458", Kit.GLOW, 0.0, rot, 14)
		# Brow over the lamp gives it a scowl
		k.box(o + Vector3(-s * 0.01, 0.185, 0.06), Vector3(0.38, 0.05, 0.16), "38343f", Kit.PAINT, 0.35, Kit.turn(s * 0.34, 0.25, -s * 0.16))
	# Grille: heavy horizontal slats, one slit of light across the top
	k.box(Vector3(0, 0.98, 2.42), Vector3(1.12, 0.42, 0.06), "1d1a24", Kit.PAINT, 0.0, Kit.turn(0, -0.17))
	for i in 3:
		k.box(Vector3(0, 0.86 + i * 0.115, 2.475 - i * 0.018), Vector3(1.10, 0.06, 0.06), "7a7480", Kit.STEEL, 0.55, Kit.turn(0, -0.17))
	k.box(Vector3(0, 1.185, 2.425), Vector3(1.04, 0.035, 0.03), "c98a40", Kit.GLOW, 0.0)
	# Bumper of plate and pipe, winch between the horns
	k.box(Vector3(0, 0.62, 2.52), Vector3(1.30, 0.26, 0.24), T.RUST, Kit.PAINT, 0.62)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.84, 0.66, 2.45), Vector3(0.48, 0.20, 0.22), T.RUST, Kit.PAINT, 0.6, Kit.turn(s * 0.42, 0, s * 0.10))
		k.rod(Vector3(s * 0.46, 0.62, 2.66), Vector3(s * 0.40, 1.10, 2.62), 0.045, "57505c", Kit.STEEL, 0.55, 8)
		k.rod(Vector3(s * 0.46, 0.92, 2.64), Vector3(s * 0.92, 0.80, 2.52), 0.036, "57505c", Kit.STEEL, 0.55, 8)
		k.lathe(Vector3(s * 0.60, 0.60, 2.65), [Vector2(0.06, 0), Vector2(0.09, 0.02), Vector2(0.06, 0.05), Vector2(0.04, 0.02), Vector2(0.06, 0)], T.OCHRE, Kit.PAINT, 0.4, Kit.turn(0, PI / 2), 10)
	k.rod(Vector3(-0.41, 1.10, 2.62), Vector3(0.41, 1.10, 2.62), 0.045, "57505c", Kit.STEEL, 0.55, 8)
	k.box(Vector3(0, 0.66, 2.66), Vector3(0.60, 0.16, 0.08), "2a2631", Kit.STEEL, 0.3)
	k.lathe(Vector3(-0.22, 0.66, 2.69), [Vector2(0.065, 0), Vector2(0.065, 0.44)], "a88a62", Kit.STEEL, 0.5, Kit.turn(0, 0, -PI / 2), 10)
	var last := Vector3(-0.60, 0.56, 2.68)
	for i in range(1, 9):
		var t := i / 8.0
		var p := Vector3(lerpf(-0.60, 0.60, t), 0.56 - 0.14 * sin(t * PI), 2.69)
		k.beam(last, p, 0.05, 0.05, "8d5a44" if i % 2 else "6d4a40", Kit.STEEL, 0.6)
		last = p
	face(k, Vector3(-0.66, 0.32, 2.28), Vector3(0.66, 0.32, 2.28), Vector3(0.74, 0.52, 2.56), Vector3(-0.74, 0.52, 2.56), Vector3(0, -0.4, 1), "6d6570", Kit.STEEL, 0.6)


func cab(k: Kit, armed: bool) -> void:
	# Low roof, upright screen, shallow glass: four people sit down inside it, not up
	var y0 := 1.36
	var y1 := 1.94
	var w0 := half(y0) - 0.02
	var w1 := 0.79
	var z_cowl := 1.20
	var z_brow := 0.84
	var z_back := -0.70
	var z_tail := -0.76
	face(k, Vector3(-w0, y0 + 0.02, z_cowl), Vector3(w0, y0 + 0.02, z_cowl), Vector3(w1, y1, z_brow), Vector3(-w1, y1, z_brow), Vector3(0, 0.5, 1), GLASS, Kit.PAINT, 0.0)
	face(k, Vector3(-w0, y0 - 0.1, z_tail), Vector3(w0, y0 - 0.1, z_tail), Vector3(w1, y1, z_back), Vector3(-w1, y1, z_back), Vector3(0, 0.1, -1), GLASS, Kit.PAINT, 0.0)
	var lean := Vector3(0, 0.53, 0.85) * 0.012
	var on_glass := func(u: float, v: float) -> Vector3:
		return Vector3(u * lerpf(w0, w1, v), lerpf(y0 + 0.02, y1, v), lerpf(z_cowl, z_brow, v)) + lean
	for g in [[-0.66, 0.20, "5f8f9c"], [-0.40, 0.06, "86b3b4"], [0.34, 0.22, "4a7686"]]:
		var u: float = g[0]
		var du: float = g[1]
		face(k, on_glass.call(u, 0.08), on_glass.call(u + du, 0.08), on_glass.call(u + du + 0.20, 0.94), on_glass.call(u + 0.20, 0.94), Vector3(0, 0.5, 1), g[2], Kit.PAINT, 0.0)
	k.beam(on_glass.call(0.0, 0.0), on_glass.call(0.0, 1.0), 0.07, 0.05, SHADE, Kit.PAINT, 0.3)
	for u: float in [-0.55, 0.40]:
		k.beam(on_glass.call(u, 0.03) + Vector3(0, 0.02, 0.02), on_glass.call(u + 0.28, 0.46) + Vector3(0, 0.02, 0.02), 0.025, 0.025, "1d1a24", Kit.RUBBER, 0.0)
	for s: float in [-1.0, 1.0]:
		var out := Vector3(s, 0.2, 0)
		face(k, Vector3(s * w0, y0, z_cowl), Vector3(s * w0, y0, z_tail), Vector3(s * w1, y1, z_back), Vector3(s * w1, y1, z_brow), out, GLASS, Kit.PAINT, 0.0)
		for g in [[-0.40, 0.13, "5f8f9c"], [0.42, 0.16, "5f8f9c"], [0.66, 0.05, "86b3b4"]]:
			var za: float = g[0]
			var zb: float = za + g[1]
			face(k, Vector3(s * (w0 + 0.008), y0 + 0.07, za), Vector3(s * (w0 + 0.008), y0 + 0.07, zb), Vector3(s * (w1 + 0.014), y1 - 0.08, zb - 0.16), Vector3(s * (w1 + 0.014), y1 - 0.08, za - 0.16), out, g[2], Kit.PAINT, 0.0)
		for f in [[Vector3(s * w0, y0, z_cowl), Vector3(s * w1, y1, z_brow), 0.12], [Vector3(s * w0, y0, 0.15), Vector3(s * w1, y1, 0.12), 0.13], [Vector3(s * w0, y0, z_tail + 0.10), Vector3(s * w1, y1, z_back + 0.10), 0.28]]:
			k.beam(f[0], f[1], 0.07, f[2], BODY if not (s > 0.0 and f[0].z < -0.5) else PRIMER, Kit.PAINT, 0.35)
		k.beam(Vector3(s * (w0 + 0.01), y0 + 0.01, z_cowl), Vector3(s * (w0 + 0.01), y0 + 0.01, z_tail), 0.05, 0.06, SHADE, Kit.PAINT, 0.2)
		# Weld mesh over the back window, straight from a fence
		k.quad(Vector3(s * 0.94, y0 + 0.03, 0.06 if s > 0.0 else -0.58), Vector3(s * 0.94, y0 + 0.03, -0.58 if s > 0.0 else 0.06), Vector3(s * 0.83, y1 - 0.02, -0.56 if s > 0.0 else 0.04), Vector3(s * 0.83, y1 - 0.02, 0.04 if s > 0.0 else -0.56), "b5a79c", Kit.MESHWIRE, 0.0)
	k.box(Vector3(0, y0 + 0.01, z_cowl + 0.02), Vector3(w0 * 2.0, 0.07, 0.10), "2a2631", Kit.PAINT, 0.1)
	# Roof cap and a deep visor with the lamps let into its edge
	k.box(Vector3(0, y1 + 0.02, 0.06), Vector3(1.68, 0.07, 1.62), BODY, Kit.PAINT, 0.4)
	k.box(Vector3(0, y1 + 0.07, 0.04), Vector3(1.62, 0.05, 1.60), T.CREAM, Kit.PAINT, 0.58)
	for z: float in [-0.50, -0.16, 0.18]:
		k.box(Vector3(0, y1 + 0.102, z), Vector3(1.42, 0.022, 0.05), "c9b48a", Kit.PAINT, 0.4)
	# Sun panel off a dead road sign, one cell cracked
	k.box(Vector3(0, y1 + 0.115, -0.22), Vector3(1.36, 0.035, 0.84), "8a7f86", Kit.STEEL, 0.4)
	for i in 5:
		for j in 3:
			var cracked := i == 3 and j == 1
			k.box(Vector3(-0.52 + i * 0.26, y1 + 0.136, -0.48 + j * 0.26), Vector3(0.24, 0.02, 0.24), "6a6470" if cracked else Color("24436a").lerp(Color("2f5a7e"), k.r(0, 1)), Kit.PAINT, 0.5 if cracked else 0.06)
	k.box(Vector3(0, y1 + 0.045, 0.98), Vector3(1.70, 0.12, 0.24), T.RUST, Kit.PAINT, 0.5, Kit.turn(0, 0.10))
	for x: float in [-0.62, -0.31, 0.0, 0.31, 0.62]:
		k.box(Vector3(x, y1 + 0.035, 1.098), Vector3(0.25, 0.085, 0.03), "2a2631", Kit.PAINT, 0.0)
		var lit := absf(x) > 0.2 and x != 0.31
		k.box(Vector3(x, y1 + 0.035, 1.116), Vector3(0.20, 0.055, 0.02), "d9a050" if lit else "8aa0a4", Kit.GLOW if lit else Kit.PAINT, 0.0)
	# Snorkel up the pillar
	k.box(Vector3(-0.97, 1.40, 1.30), Vector3(0.12, 0.15, 0.34), "2d2a36", Kit.PAINT, 0.2)
	k.beam(Vector3(-0.96, 1.42, 1.18), Vector3(-0.88, 2.00, 0.86), 0.11, 0.12, "2d2a36", Kit.PAINT, 0.2)
	k.box(Vector3(-0.88, 2.07, 0.86), Vector3(0.15, 0.16, 0.19), "3a3642", Kit.PAINT, 0.2)


func bed(k: Kit, loaded: bool) -> void:
	k.box(Vector3(0, 0.95, -1.75), Vector3(1.80, 0.06, 1.98), "5d5058", Kit.STEEL, 0.6)
	for i in 8:
		k.box(Vector3(-0.77 + i * 0.22, 0.99, -1.75), Vector3(0.17, 0.03, 1.94), Color("8d5b3b").lerp(Color("5f4638"), k.r(0, 0.8)), Kit.WOOD, 0.6)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.86, 1.14, -1.75), Vector3(0.07, 0.32, 1.98), SHADE, Kit.PAINT, 0.5)
		k.box(Vector3(s * 0.90, 1.32, -1.77), Vector3(0.13, 0.05, 2.00), T.IRON, Kit.STEEL, 0.4)
	k.box(Vector3(0, 1.10, -2.76), Vector3(1.84, 0.42, 0.08), BODY, Kit.PAINT, 0.55)
	k.box(Vector3(0, 1.20, -2.805), Vector3(1.60, 0.07, 0.015), T.CREAM, Kit.PAINT, 0.6)
	k.box(Vector3(0, 0.78, -2.76), Vector3(1.80, 0.18, 0.16), T.RUST, Kit.PAINT, 0.65)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.86, 1.10, -2.82), Vector3(0.10, 0.24, 0.04), "ff5a38", Kit.GLOW, 0.0)
	k.tyre(Vector3(-0.34, 1.12, -2.96), 0.44, 0.26, Kit.turn(0, -PI / 2), "2b2833", "c9b48a")
	# Sport bar raked back from the cab roof into the bed sides, canvas roll strapped along it
	for x: float in [-0.80, 0.80]:
		k.rod(Vector3(x, 1.30, -0.86), Vector3(x * 0.94, 1.98, -0.84), 0.05, "2d2a36", Kit.STEEL, 0.35, 8)
		k.rod(Vector3(x * 0.94, 1.98, -0.84), Vector3(x * 1.08, 1.34, -1.62), 0.05, "2d2a36", Kit.STEEL, 0.35, 8)
	k.rod(Vector3(-0.75, 1.98, -0.84), Vector3(0.75, 1.98, -0.84), 0.05, "2d2a36", Kit.STEEL, 0.35, 8)
	if loaded:
		k.rod(Vector3(-0.64, 1.94, -0.99), Vector3(0.64, 1.94, -0.99), 0.12, "b08a55", Kit.CLOTH, 0.3, 12)
		for x: float in [-0.42, 0.40]:
			k.rod(Vector3(x, 1.94, -0.99), Vector3(x + 0.05, 1.94, -0.99), 0.128, "5a3a30", Kit.CLOTH, 0.0, 12)
		k.crate(Vector3(-0.60, 1.0, -2.48), Vector3(0.42, 0.34, 0.40), "9a6a42", 0.06)
		k.hose([Vector3(0.66, 1.04, -1.02), Vector3(0.44, 1.06, -0.96), Vector3(0.46, 1.08, -1.16), Vector3(0.68, 1.10, -1.14), Vector3(0.64, 1.12, -1.0)], 0.035, "c7a46c", Kit.CLOTH)
		k.box(Vector3(0.62, 1.10, -2.50), Vector3(0.36, 0.22, 0.34), "56626c", Kit.PAINT, 0.6, Kit.turn(0.1))
	# Exhaust stack cut from a gas bottle, whip aerial with a scrap of signal flag
	k.rod(Vector3(0.93, 1.30, -0.86), Vector3(0.93, 2.16, -0.90), 0.06, "8a7f86", Kit.STEEL, 0.7, 9)
	k.rod(Vector3(0.93, 1.44, -0.865), Vector3(0.93, 1.88, -0.885), 0.09, "7a4a3c", Kit.STEEL, 0.7, 9)
	k.rod(Vector3(-0.88, 1.34, -2.66), Vector3(-0.98, 3.0, -2.86), 0.014, "2a2631", Kit.RUBBER, 0.0, 5)
	for w in [0.0, 1.0]:
		var a := Vector3(-0.97, 2.76, -2.83)
		var b := Vector3(-0.66, 2.68, -2.90)
		if w == 0.0:
			k.quad(a, b, b + Vector3(0, 0.15, 0), a + Vector3(0, 0.22, 0), "d9582f", Kit.CLOTH, 0.0)
		else:
			k.quad(b, a, a + Vector3(0, 0.22, 0), b + Vector3(0, 0.15, 0), "d9582f", Kit.CLOTH, 0.0)


func cover(k: Kit) -> void:
	# The round plate nobody explains
	k.lathe(RING, [Vector2(0.56, 0), Vector2(0.56, 0.07), Vector2(0.50, 0.09), Vector2(0.47, 0.07), Vector2(0, 0.07)], "8b94a2", Kit.PAINT, 0.38, Basis.IDENTITY, 24)
	for i in 10:
		var a := TAU * i / 10.0
		k.box(RING + Vector3(sin(a) * 0.52, 0.10, cos(a) * 0.52), Vector3(0.05, 0.04, 0.05), "d8ccba", Kit.STEEL, 0.0, Kit.turn(a))
	k.box(RING + Vector3(0, 0.09, 0), Vector3(0.36, 0.03, 0.05), T.RUST, Kit.PAINT, 0.4, Kit.turn(0.7))


## The bed plate again in small, on a bracket that carries the load down to the wing.
func bonnet_seat(k: Kit, open: bool) -> void:
	k.box(BONNET + Vector3(0, -0.03, 0), Vector3(0.42, 0.06, 0.46), "6d6570", Kit.STEEL, 0.5)
	for z: float in [-0.17, 0.17]:
		k.beam(BONNET + Vector3(-0.20, -0.04, z), BONNET + Vector3(-0.34, -0.20, z), 0.06, 0.07, "57505c", Kit.STEEL, 0.5)
	if open:
		Guns.small_seat(k, BONNET)
		return
	k.lathe(BONNET, [Vector2(0.19, 0), Vector2(0.19, 0.05), Vector2(0.15, 0.065), Vector2(0, 0.065)], "8b94a2", Kit.PAINT, 0.38, Basis.IDENTITY, 16)
	for i in 6:
		var a := TAU * i / 6.0
		k.box(BONNET + Vector3(sin(a) * 0.15, 0.07, cos(a) * 0.15), Vector3(0.035, 0.03, 0.035), "d8ccba", Kit.STEEL, 0.0, Kit.turn(a))


## Capped fixings for the places that open later: two on each bed rail, one on the tail beside the spare wheel.
func spare_places(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.20, -2.30]:
			k.box(Vector3(s * 0.90, 1.365, z), Vector3(0.15, 0.05, 0.22), "8b94a2", Kit.PAINT, 0.38)
			for d: float in [-0.07, 0.07]:
				k.box(Vector3(s * 0.90, 1.395, z + d), Vector3(0.035, 0.02, 0.035), "d8ccba", Kit.STEEL, 0.0)
	k.box(Vector3(0.45, 1.33, -2.77), Vector3(0.34, 0.05, 0.16), "8b94a2", Kit.PAINT, 0.38)
	for d: float in [-0.11, 0.11]:
		k.box(Vector3(0.45 + d, 1.36, -2.77), Vector3(0.035, 0.02, 0.035), "d8ccba", Kit.STEEL, 0.0)


## The mount stays on the pickup for good. Any gun head with the same ring drops onto it.
func pedestal(k: Kit) -> void:
	k.push(Transform3D(Basis.IDENTITY, RING))
	var foot := [Vector2(-0.46, 0.56), Vector2(0.46, 0.56), Vector2(0.72, 0.28), Vector2(0.72, -0.50), Vector2(-0.72, -0.50), Vector2(-0.72, 0.28)]
	var neck := [Vector2(-0.40, 0.48), Vector2(0.40, 0.48), Vector2(0.60, 0.22), Vector2(0.60, -0.44), Vector2(-0.60, -0.44), Vector2(-0.60, 0.22)]
	k.tapered(foot, foot, 0.0, 0.30, SHADE, 0.5)
	k.tapered(foot, neck, 0.30, MOUNT - 0.10, BODY, 0.45)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.70, 0.46, -0.12), Vector3(0.08, 0.22, 0.44), T.CREAM, Kit.PAINT, 0.5, Kit.turn(0, 0, s * 0.27))
	Guns.mount(k, Vector3(0, MOUNT, 0))
	k.pop()


func armour(k: Kit) -> void:
	# Plate that sat beside the turret for ten years: hung on the doors, slats over the glass
	for s: float in [-1.0, 1.0]:
		for d in [[-0.30, 0.78], [0.56, 0.78]]:
			var x := s * 1.06
			k.box(Vector3(x, 0.92, d[0]), Vector3(0.06, 0.54, d[1]), PLATE if d[0] > 0.0 else "6c6d4b", Kit.PAINT, 0.45, Kit.turn(0, 0, s * 0.03))
			for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
				k.box(Vector3(x + s * 0.04, 0.92 + c[1] * 0.20, d[0] + c[0] * (d[1] * 0.5 - 0.07)), Vector3(0.03, 0.05, 0.05), "b5aa9c", Kit.STEEL, 0.0)
		for i in 3:
			k.beam(Vector3(s * (0.96 - i * 0.045), 1.46 + i * 0.16, 1.02 - i * 0.09), Vector3(s * (0.96 - i * 0.045), 1.46 + i * 0.16, 0.20), 0.03, 0.08, "57583f", Kit.PAINT, 0.4)
	for u: float in [-1.0, 1.0]:
		k.box(Vector3(u * 0.46, 1.87, 1.12), Vector3(0.74, 0.16, 0.04), "57583f", Kit.PAINT, 0.4, Kit.turn(0, 0.5))
