extends RefCounted
## Shared trim, in building-local metres. Geometry goes into the caller's static batch.
const Parts = preload("res://world/parts.gd")
const Finish = Parts.Finish
const IRON = "322e39"
const BRASS = "e3a555"


static func roof(g: Parts, center: Vector3, width: float, depth: float, sheets: Array) -> void:
	# The ridge tops stay at the former sheet elevation. Shallow standing seams
	# interrupt the finer 20 cm pressed flutes in the iron texture.
	var x0 := center.x - width * .5
	var y := center.y
	var z := center.z
	var pitch := width / sheets.size()
	var edge := z + depth * .5
	var origin := g.uv_offset
	g.box(center.x, y - .062, z, width, .06, depth, IRON)
	for i in sheets.size():
		var x := x0 + (i + .5) * pitch
		var color := Parts.coat(sheets[i], Finish.IRON)
		# Box tops use (Z,X). Advance by three pressed flutes per sheet,
		# keeping the fasteners aligned without stamping identical rust.
		g.uv_offset = origin + Vector2(0., fposmod(i * .6, 3.2))
		g.box(x, y - .045, z, pitch - .004, .044, depth, color)
		g.uv_offset = origin
		for j in 3:
			var rib := x - pitch * .5 + j * .20 + .065
			g.box(rib, y - .018, z, .041, .036, depth, Color(sheets[i]).lightened(.12))
			g.box(rib + .028, y - .023, z, .018, .014, depth, IRON)
		for dz: float in [.16, 2.25, depth - .18]:
			g.box(x - pitch * .5 + .065, y + .006, edge - dz, .067, .018, .053, "c8af8a")
	# A short, salvaged second course laps over the downhill edge.
	g.box(center.x, y + .005, edge - 2.25, width, .029, .082, "584440")
	g.box(center.x, y + .023, edge - 2.28, width, .019, .024, "bd8359")
	for i: int in [2, 3, sheets.size() - 3]:
		var x := x0 + (i + .5) * pitch
		var patch := Parts.coat(sheets[i + 1], Finish.IRON)
		g.box(x, y + .008, edge - 1.114, pitch - .02, .016, 2.21, patch)
		g.box(x, y + .024, edge - 1.114, .034, .026, 2.21, "ad9476")


static func door(
	g: Parts, x: float, front: float, width: float, top: float, depth: float,
	leaf: String, steel := false
) -> void:
	# Floor at .24. Jamb returns, threshold and lintel bridge the reveal
	# to a closed leaf so these entrances never appear traversable.
	var h := top - .24
	var mid := .24 + h * .5
	var face := front - depth
	var frame := "53706f" if steel else "925233"
	var trim := "95aaa0" if steel else "cb8c54"
	var paint := Parts.coat(leaf, Finish.ENAMEL if steel else Finish.TIMBER)
	g.box(x, mid, face - .05, width, h, .10, paint)
	g.box(x, .26, front - depth * .5, width, .08, depth, trim)
	g.box(x, top - .065, front - depth * .5, width, .13, depth, IRON)
	for side: float in [-1., 1.]:
		var post := x + side * (width * .5 - .063)
		g.box(post, mid, front - depth * .5, .126, h, depth, IRON)
		g.chamfer_box(post, mid, front + .025, .145, h, .12, frame, .018)
		g.box(post - side * .058, mid, front + .087, .026, h, .024, trim)
		g.box(post - side * .086, mid, face + .03, .054, h - .18, .062, frame)
	g.chamfer_box(x, top - .036, front + .052, width + .14, .15, .22, frame, .02)
	g.box(x, top + .028, front + .17, width + .15, .033, .035, trim)
	var pane_w := width - (.62 if steel else .49)
	var pane_h := .47 if steel else .62
	var cy := top - (.71 if steel else .65)
	g.box(x, cy, face + .034, pane_w + .135, pane_h + .134, .065, IRON)
	g.box(x, cy, face + .071, pane_w, pane_h, .026, Parts.coat("ffcb72", Finish.AMBER))
	g.box(x, cy - pane_h * .5 - .02, face + .092, pane_w + .10, .043, .07, trim)
	if steel:
		for offset: float in [-.36, .36]:
			for k: float in [-1., 1.]:
				g.tube(x + k * (width * .5 - .24), cy + offset, face + .08, .034, .04, trim, Vector3.BACK, 6)
		for i in 4:
			g.box(x, .53 + i * .081, face + .025, .56, .044, .065, IRON)
	else:
		g.box(x, cy, face + .102, .048, pane_h + .06, .05, frame)
		g.box(x, cy, face + .102, pane_w + .07, .047, .05, frame)
		for k: float in [-1., 1.]:
			var px := x + k * (width - .39) * .25
			g.box(px, .68, face + .012, (width - .46) * .5, .60, .037, IRON)
			g.chamfer_box(px, .68, face + .034, (width - .57) * .5, .53, .05, paint, .014)
	var handle := x - width * .5 + .244
	g.box(handle, 1.03, face + .083, .105, .21, .06, IRON)
	g.tube(handle, 1.06, face + .144, .064, .089, BRASS, Vector3.BACK, 8)
	g.box(handle, 1.09, face + .19, .058, .02, .01, "ffe3aa")
