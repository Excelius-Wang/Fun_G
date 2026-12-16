extends "res://actors/scavenger.gd"


func _init(id: String):
	super(id)


func coat():
	var o := anchor
	var w := (9.5 if job == "garage" else 7.) - side * 1.5
	poly(o, [-w - 1, 3, -4, -1, 4, -1, w + 1, 3, w + 1, 17, w - 2, 19, -w - 1, 18], LINE)
	poly(o, [-w, 3, -4, 1, 4, 0, w, 3, w, 16, w - 2, 18, -w, 17], fold)
	poly(o, [-w + 1, 3, -3, 1, 3, 0, w - 1, 3, 2, 13, -w, 15], fabric)
	box(o, -w, 3, 4, 2, edge)
	if job == "stall":
		poly(o, [-5, 5, 5, 5, 6, 13, 9, 25, -9, 25, -6, 14], BOOT)
		poly(o, [-4, 6, 4, 6, 5, 13, 8, 24, -8, 24, -5, 14], Color("c88960"))
		poly(o, [-4, 6, 2, 6, 1, 13, 4, 22, -7, 22, -5, 15], Color("ffdda0"))
		box(o, -5, 4, 1, 6, CREAM)
		box(o, 4, 3, 1, 5, CREAM)
		box(o, -5, 12, 11, 2, RUST)
		box(o, -3, 16, 6, 4, Color("d19a65"))
		box(o, -3, 16, 6, 1, CREAM)
		box(o, -7, 22, 14, 1, fabric)
	else:
		if job == "garage":
			box(o, -6, 3, 2, 8, BOOT)
			box(o, 4, 3, 2, 8, BOOT)
			box(o, -6, 7, 12, 11, LEATHER)
			box(o, -6, 7, 11, 1, TAN)
			box(o, -4, 9, 8, 4, BOOT)
			for x in [-5, 4]:
				box(o, x, 6, 2, 2, BUCKLE)
		else:
			box(o, -2, 3, 4, 10, deep)
			box(o, -5, 5, 4, 4, edge)
			box(o, -5, 6, 3, 2, fabric)
			box(o, -4, 5, 1, 1, CREAM)
		box(o, -w, 14, roundi(2. * w), 3, BOOT)
		box(o, 1, 14, 3, 2, TAN)
		box(o, 1, 14, 2, 1, BUCKLE)
		box(o, -7, 14, 4, 6, LEATHER)
		box(o, -7, 14, 4, 1, TAN)


func pack():
	if job == "station":
		stroke(anchor + Vector2(-5., 2.), hip + Vector2(5., -1.), 2, TAN)


func collar():
	if job == "station":
		box(anchor, -6, 0, 12, 3, deep)
		box(anchor, -5, 0, 10, 2, edge)
		box(anchor, -3, 2, 5, 1, fabric)
	if job == "stall":
		box(anchor, -3, 0, 7, 2, fold)
		box(anchor, -2, 0, 4, 1, edge)


func work(hand: Vector2):
	match job:
		"garage":
			var a := hand + Vector2(2. - 3. * sin(phase), -8.)
			stroke(hand, a, 2, Color("a7b7ba"))
			c.oval(a, 3, 3, LINE)
			c.oval(a, 2, 2, Color("bfd0c9"))
			c.oval(a, 1, 1, NAVY)
			box(a, -1, -2, 2, 2, CREAM)
		"stall":
			var a := hand - Vector2(3., 1.)
			c.oval(a, 6, 4, NAVY)
			c.oval(a - Vector2.DOWN, 5, 3, Color("86bcb0"))
			c.oval(a - 2 * Vector2.DOWN, 5, 2, Color("fff2c9"))
			box(a, -4, -2, 8, 1, Color("c49055"))
			box(a, -2, -3, 4, 1, Color("689865"))
		"station":
			box(hand, -7, -8, 9, 11, BOOT)
			box(hand, -6, -7, 7, 9, TAN)
			box(hand, -6, -7, 6, 8, CREAM)
			box(hand, -5, -6, 4, 1, LEATHER)
			box(hand, -5, -4, 4, 1, Color("b69166"))
			box(hand, -4, -2, 3, 1, Color("a69272"))
	box(hand, -1, 0, 3, 2, Color("ec955d"))
