extends RefCounted
## Scene Factory v1.0 Parametric Architectural Kit (5 reusable wasteland primitives):
##   1. wall_bay         - chamfered wall volume + stepped masonry decay & exposed rebar
##   2. recessed_opening - true 3D recessed window / door (>= 0.25m reveal)
##   3. corrugated_roof  - patched iron roof (delegates to ShopDetails.roof) or open ruin rafters
##   4. highway_debris   - Jersey barriers, bent W-beam guardrail, rail ties, rubble, pipe stacks
##   5. weathered_sign   - 4 non-uniform wasteland sign mounts (enamel/timber/stencil/post)
## Every piece writes into Parts (paint.gdshader, 40 px/m world-meter UVs, Finish tags).

const Parts = preload("res://world/parts.gd")
const Shop = preload("res://world/shop_details.gd")
const SignPlate = preload("res://world/sign.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const Finish = Parts.Finish


static func wall_bay(
	g: Parts,
	preset: Preset,
	center: Vector3,
	width: float,
	height: float,
	depth: float,
	wall_col: String,
	decay: float,
	seed_val := 11
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var prev_exposed := g.exposed
	g.exposed = decay >= 0.35
	var base_h := height * (0.68 if decay >= 0.80 else (0.86 if decay >= 0.55 else 1.0))
	# Structural plinth + main wall block
	g.chamfer_box(center.x, 0.26, center.z, width + 0.14, 0.52, depth + 0.12, Parts.coat(preset.shale, Finish.STONE), 0.03)
	g.chamfer_box(center.x, base_h * 0.5, center.z, width, base_h, depth, Parts.coat(wall_col, Finish.STONE), 0.035)
	# Corner concrete piers so bays read as structural ruins rather than smooth boxes
	for side: float in [-1.0, 1.0]:
		var px := center.x + side * (width * 0.5 - 0.22)
		var ph := height * (1.0 if side < 0.0 else maxf(0.55, 1.0 - decay * 0.32))
		g.chamfer_box(px, ph * 0.5, center.z + depth * 0.5 - 0.18, 0.44, ph, 0.42, Parts.coat(preset.mortar, Finish.STONE), 0.035)
		if decay >= 0.55:
			for k in 3:
				var bx := px - 0.12 + k * 0.12
				var bh := rng.randf_range(0.28, 0.72)
				var lean := rng.randf_range(-0.22, 0.24)
				var base_pt := Vector3(bx, ph - 0.05, center.z + depth * 0.5 - 0.18)
				g.beam(base_pt, base_pt + Vector3(lean * 0.5, bh * 0.6, 0.0), 0.038, preset.iron)
				g.beam(base_pt + Vector3(lean * 0.5, bh * 0.6, 0.0), base_pt + Vector3(lean, bh, 0.04), 0.032, preset.oxide)
	# Stepped broken masonry courses along the ruined top edge when decay >= 0.55
	if decay >= 0.55:
		var steps := maxi(3, int(round((height - base_h) / 0.20)))
		var span := width * 0.84
		var left_x := center.x - width * 0.46
		for i in steps:
			var w_course := maxf(0.55, span * (1.0 - float(i) / float(steps + 1) * (0.65 + decay * 0.25)))
			var cy := base_h + i * 0.19 + 0.095
			g.chamfer_box(
				left_x + w_course * 0.5,
				cy,
				center.z + depth * 0.5 - 0.20,
				w_course,
				0.18,
				0.34,
				Parts.coat(preset.brick_a if i % 2 == 0 else preset.mortar, Finish.STONE),
				0.022
			)
	g.exposed = prev_exposed


static func recessed_opening(
	g: Parts,
	preset: Preset,
	x: float,
	bottom_y: float,
	front_z: float,
	width: float,
	height: float,
	recess_depth: float,
	warm_lit: bool,
	broken := false
) -> void:
	# Mounts a true 3D projecting reveal frame proud of front_z so the dark/warm cavity
	# never Z-fights or gets buried inside a solid masonry wall_bay behind it!
	var cy := bottom_y + height * 0.5
	var cavity_z := front_z + 0.03
	var rim_z := front_z + maxf(0.18, recess_depth * 0.65)
	var d_frame := rim_z - cavity_z
	var mid_z := (cavity_z + rim_z) * 0.5
	var frame := Parts.coat(preset.iron, Finish.IRON)
	var trim := Parts.coat(preset.timber if not broken else preset.shale, Finish.TIMBER)
	# Backing cavity (deep dark interior or warm glowing pane) cleanly in front of wall face
	g.box(x, cy, cavity_z + 0.02, width - 0.14, height - 0.12, 0.04, Parts.coat(preset.amber_glow, Finish.AMBER) if warm_lit else "1d1b28")
	# Projecting sill, lintel & side jambs cast real 38-deg shadows across the cavity!
	g.chamfer_box(x, bottom_y - 0.04, mid_z + 0.04, width + 0.18, 0.12, d_frame + 0.14, trim, 0.02)
	g.chamfer_box(x, bottom_y + height + 0.04, mid_z + 0.04, width + 0.18, 0.13, d_frame + 0.14, frame, 0.02)
	for side: float in [-1.0, 1.0]:
		g.chamfer_box(x + side * (width * 0.5 - 0.05), cy, mid_z, 0.11, height, d_frame + 0.04, frame, 0.015)
	# Mullions (clean crossbars or sagging broken frame + nailed salvage plank)
	if broken:
		g.box(x - width * 0.14, cy, cavity_z + 0.09, 0.06, height * 0.86, 0.06, preset.oxide, Basis(Vector3.BACK, 0.14))
		g.box(x + width * 0.08, cy + 0.08, cavity_z + 0.10, width * 0.72, 0.06, 0.06, frame, Basis(Vector3.BACK, -0.09))
		g.beam(Vector3(x - width * 0.42, bottom_y + 0.24, rim_z + 0.02), Vector3(x + width * 0.38, bottom_y + height * 0.66, rim_z + 0.02), 0.10, preset.timber)
	else:
		g.box(x, cy, cavity_z + 0.09, 0.055, height - 0.10, 0.06, frame)
		g.box(x, cy, cavity_z + 0.09, width - 0.10, 0.055, 0.06, frame)


static func corrugated_roof(
	g: Parts,
	preset: Preset,
	center: Vector3,
	width: float,
	depth: float,
	decay: float,
	seed_val := 23
) -> void:
	var prev_exposed := g.exposed
	g.exposed = true
	if decay < 0.72:
		var palette := [
			"8c4d39", "9e5b42", "496e70", "557878", "9a543c", "864835",
			"ab6448", "4d6f72", "8e4f3a", "9c5c43", "7f4837", "517374"
		]
		var n := clampi(int(round(width / 0.62)), 6, 16)
		var sheets: Array = []
		for i in n:
			sheets.append(palette[(i + seed_val) % palette.size()])
		Shop.roof(g, center, width, depth, sheets)
	else:
		# Ruined open-rafter iron canopy: surviving sheets on west end, exposed bent purlins on east end
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		var x0 := center.x - width * 0.5
		var n := maxi(6, int(round(width / 0.68)))
		var pitch := width / float(n)
		# Exposed steel beams underneath
		for dz: float in [-depth * 0.38, 0.0, depth * 0.38]:
			g.box(center.x, center.y - 0.14, center.z + dz, width, 0.10, 0.12, Parts.coat(preset.iron, Finish.IRON))
		for i in n:
			var x := x0 + (i + 0.5) * pitch
			g.box(x, center.y - 0.08, center.z, 0.07, 0.08, depth, Parts.coat(preset.oxide, Finish.IRON))
			# Drop ~40% of sheets near the collapsed east side
			if i > n * 0.55 and (i % 2 == 0 or rng.randf() < 0.45):
				continue
			var col := Parts.coat(preset.teal_paint if i % 3 == 0 else preset.oxide, Finish.IRON)
			var tilt := Basis(Vector3.BACK, rng.randf_range(-0.07, 0.04))
			g.box(x, center.y, center.z, pitch - 0.03, 0.045, depth * rng.randf_range(0.74, 1.0), col, tilt)
	g.exposed = prev_exposed


static func highway_debris(
	g: Parts,
	preset: Preset,
	pos: Vector3,
	kind: String,
	yaw := 0.0,
	seed_val := 31
) -> void:
	var prev_xform := g.xform
	var prev_exposed := g.exposed
	g.exposed = true
	g.xform = prev_xform * Transform3D(Basis(Vector3.UP, yaw), pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	match kind:
		"jersey_barrier":
			g.chamfer_box(0.0, 0.16, 0.0, 2.25, 0.32, 0.62, Parts.coat(preset.concrete, Finish.STONE), 0.04)
			g.chamfer_box(0.0, 0.54, 0.0, 2.22, 0.48, 0.34, Parts.coat(preset.mortar, Finish.STONE), 0.035)
			g.box(-0.62, 0.58, 0.175, 0.34, 0.14, 0.02, preset.oxide)
			g.box(0.58, 0.58, 0.175, 0.34, 0.14, 0.02, preset.faded_cream)
		"guardrail":
			for px: float in [-1.5, 0.0, 1.5]:
				g.box(px, 0.42, 0.0, 0.11, 0.84, 0.11, Parts.coat(preset.iron, Finish.IRON))
			g.chamfer_box(0.0, 0.64, 0.09, 3.4, 0.24, 0.07, Parts.coat(preset.steel, Finish.IRON), 0.02, Basis(Vector3.BACK, 0.04))
			g.box(0.0, 0.64, 0.13, 3.4, 0.05, 0.02, preset.oxide, Basis(Vector3.BACK, 0.04))
		"rail_ties":
			for i in 7:
				var x := -3.0 + i * 1.0
				var yaw_j := rng.randf_range(-0.08, 0.08)
				g.chamfer_box(x, 0.07, 0.0, 0.24, 0.14, 2.15, Parts.coat(preset.dark_wood, Finish.TIMBER), 0.015, Basis(Vector3.UP, yaw_j))
			for rz: float in [-0.72, 0.72]:
				g.box(0.0, 0.16, rz, 6.8, 0.09, 0.08, Parts.coat(preset.oxide, Finish.IRON))
		"rubble_pile":
			for i in 12:
				var r := rng.randf_range(0.12, 0.36)
				var rot := Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.BACK, rng.randf_range(-0.4, 0.4))
				g.chamfer_box(
					rng.randf_range(-1.1, 1.1),
					r * 0.42,
					rng.randf_range(-0.75, 0.75),
					r * 1.6,
					r * 0.85,
					r * 1.1,
					Parts.coat([preset.mortar, preset.shale, preset.brick_a, preset.concrete][i % 4], Finish.STONE),
					0.02,
					rot
				)
		"pipe_stack":
			for i in 3:
				var py := 0.18 if i < 2 else 0.48
				var pz := -0.20 + i * 0.40 if i < 2 else 0.0
				g.tube(0.0, py, pz, 0.17, 2.3, Parts.coat(preset.oxide if i == 1 else preset.steel, Finish.IRON), Vector3.RIGHT, 10)
		"wood_crate":
			g.chamfer_box(0.0, 0.34, 0.0, 1.12, 0.68, 0.78, Parts.coat(preset.timber, Finish.TIMBER), 0.025)
			for sx: float in [-0.46, 0.46]:
				g.box(sx, 0.34, 0.40, 0.11, 0.66, 0.04, preset.dark_wood)
			g.box(0.0, 0.69, 0.0, 1.16, 0.05, 0.82, Parts.coat(preset.dark_wood, Finish.TIMBER))
	g.exposed = prev_exposed
	g.xform = prev_xform


static func weathered_sign(
	parent: Node3D,
	preset: Preset,
	pos: Vector3,
	width: float,
	height: float,
	text_key: String,
	style := "enamel_rust",
	yaw := 0.0
) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Sign_" + text_key.replace(".", "_")
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)

	var g := Parts.new()
	g.exposed = true
	var board_col := preset.teal_paint
	var text_col := Color("f0e0c0")
	match style:
		"timber_board":
			board_col = preset.dark_wood
			text_col = Color("f2d59c")
			g.chamfer_box(0.0, 0.0, 0.0, width, height, 0.08, Parts.coat(board_col, Finish.TIMBER), 0.015)
		"stencil_concrete":
			board_col = preset.concrete
			text_col = Color("dfd3bc")
			g.chamfer_box(0.0, 0.0, 0.0, width, height, 0.09, Parts.coat(board_col, Finish.STONE), 0.015)
		"metal_post":
			board_col = "345258"
			text_col = Color("efe1c4")
			g.box(0.0, -height * 0.5 - 0.85, -0.05, 0.11, 1.85, 0.11, Parts.coat(preset.iron, Finish.IRON))
			g.chamfer_box(0.0, 0.0, 0.0, width, height, 0.07, Parts.coat(board_col, Finish.IRON), 0.012, Basis(Vector3.BACK, -0.03))
		_:
			# enamel_rust
			board_col = "30545a"
			text_col = Color("efe3c8")
			g.chamfer_box(0.0, 0.0, 0.0, width, height, 0.07, Parts.coat(board_col, Finish.IRON), 0.012)
			g.box(-width * 0.42, -height * 0.25, 0.04, width * 0.15, height * 0.45, 0.02, preset.oxide)
	g.bake(holder, "Board")

	var label := SignPlate.new()
	label.key = text_key
	label.max_width = width * 0.86
	label.position = Vector3(0.0, 0.0, 0.085)
	label.modulate = text_col
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Microsoft YaHei"])
	face.font_weight = 850
	label.font = face
	holder.add_child(label)
	return holder
