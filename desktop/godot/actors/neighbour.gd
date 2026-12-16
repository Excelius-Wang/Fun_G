extends "res://actors/scavenger.gd"
## Same ground contact and gait as the player. Each trade has its own
## silhouette, palette and hand animation at the workbench.
const PALETTES := {
	"garage": ["b67a36", "774134", "f2b54d", "60403c"],
	"stall": ["ab4133", "66263a", "f18343", "e4c58f"],
	"station": ["355781", "293450", "6eb4bb", "457887"],
}
var trade: String
var dye: Color
var dark: Color
var edge: Color
var bib: Color


func _init(job: String):
	trade = job
	var cloth: Array = PALETTES[trade]
	dye = Color(cloth[0])
	dark = Color(cloth[1])
	edge = Color(cloth[2])
	bib = Color(cloth[3])


func scarf():
	if trade == "stall":
		stroke(mid + Vector2(-5, -6), mid + Vector2(-12, 6 + sin(phase) * 2), 4, dark)


func coat():
	var width := 10 if trade == "garage" else 8
	r(-width - 1, 1, 2 * width + 2, 20, LINE)
	r(-width, 2, 2 * width, 17, dark)
	r(-width + 1, 2, 2 * width - 3, 13, dye)
	r(-width + 1, 2, 2 * width - 3, 2, edge)
	r(-5, 2, 2, 7, bib)
	r(4, 2, 2, 7, bib)
	r(-6, 6, 13, 11, bib)
	r(-4, 8, 9, 5, dark)
	r(-4, 8, 9, 1, edge)
	r(-3, 7, 2, 4, SUN)
	if trade == "stall":
		shape([Vector2(-7, 14), Vector2(6, 14), Vector2(10, 29), Vector2(-9, 29)], LINE)
		shape([Vector2(-6, 14), Vector2(5, 14), Vector2(9, 28), Vector2(-8, 28)], bib)
		r(-6, 24, 14, 2, dye)
	else:
		r(-9, 15, 18, 4, BOOT)
		r(1, 15, 4, 3, STRING)
		r(-8, 15, 5, 6, BAG)
		r(-7, 15, 4, 1, SUN)


func satchel():
	if trade == "station":
		stroke(mid + Vector2(-5, 1), mid + Vector2(7, 16), 2, SAND)


func arm(signum: float):
	if moving:
		super.arm(signum)
		return
	var joint := mid + Vector2(8 * signum, 5)
	var elbow := mid + Vector2(signum * 11, 14)
	var u := .5 + .5 * sin(phase)
	var hand := mid + Vector2(4 * signum + side * 5, 12 - 4 * u)
	limb(joint, elbow, 4, 3, dye)
	stroke(elbow, hand, 5, edge)
	if signum > 0:
		match trade:
			"garage":
				var tip := hand + Vector2(6 - 4 * u, -9)
				stroke(hand, tip, 2, METAL)
				c.oval(tip, 3, 3, LINE)
				c.oval(tip, 2, 2, METAL)
				c.rect(tip.x, tip.y - 2, 1, 2, SUN)
			"stall":
				c.oval(hand - Vector2(2, 1), 6, 4, LINE)
				c.oval(hand - Vector2(2, 1), 5, 3, STRING)
				c.rect(hand.x - 7, hand.y - 3, 10, 2, PATINA)
				c.rect(hand.x - 5 + u * 3, hand.y - 4, 4, 3, Color("fff6d4"))
			"station":
				c.rect(hand.x - 6, hand.y - 6, 9, 12, LINE)
				c.rect(hand.x - 5, hand.y - 5, 7, 10, SAND)
				c.rect(hand.x - 4, hand.y - 4, 5, 6, STRING)
				c.rect(hand.x - 4, hand.y - 3 + u * 3, 4, 1, dark)
	c.oval(hand, 2.5, 2.5, LINE)
	c.oval(hand, 1.8, 1.8, SKIN)


func face():
	var anchor := mid
	mid.x += roundf(side * 2)
	var dx := roundi(side * 3)
	c.oval(mid + Vector2(0, -6), 8, 9, LINE)
	c.oval(mid + Vector2(dx, -5), 6, 6, SHADE)
	r(dx - 4, -9, 9, 7, SKIN)
	r(dx + 3, -6, 3, 2, SUN)
	r(dx - 5, -7, 8, 1, HAIR)
	r(dx - 1, -7, 2, 2, SKIN)
	r(dx + 2, -6, 2, 1 if phase > 5.7 else 2, LINE)
	if side < .9:
		r(dx - 3, -6, 1, 1 if phase > 5.7 else 2, LINE)
	r(dx, -2, 3, 1, UMBER)
	match trade:
		"garage":
			r(-7, -11, 4, 9, METAL)
			r(-6, -10, 2, 4, STRING)
			r(dx - 4, -3, 9, 4, METAL)
			r(dx - 3, 0, 7, 2, Color("aaa89b"))
			r(dx - 3, -3, 6, 1, STRING)
			r(dx, -2, 3, 1, BOOT)
			r(-7, -14, 13, 5, dye)
			r(-4, -15, 8, 1, edge)
			r(-8, -12, 16, 3, BOOT)
			for x in [-5, 1]:
				r(x, -13, 6, 5, LINE)
				r(x + 1, -12, 4, 3, COAT)
				r(x + 2, -12, 2, 1, STRING)
		"stall":
			c.oval(mid + Vector2(-7, -11), 5, 5, LINE)
			c.oval(mid + Vector2(-8, -12), 4, 3, dye)
			c.oval(mid + Vector2(0, -12), 7, 4, dark)
			r(-7, -13, 14, 4, dye)
			r(-6, -11, 13, 2, edge)
			r(-7, -10, 4, 6, HAIR)
			r(-6, -5, 2, 3, STRING)
			r(-4, -14, 7, 1, STRING)
		"station":
			r(-7, -14, 13, 6, dark)
			r(-5, -15, 10, 4, dye)
			r(-6, -13, 12, 2, edge)
			r(-3, -10, 14, 2, LINE)
			r(-2, -10, 12, 1, SAND)
			r(1, -14, 2, 3, STRING)
			r(-7, -8, 3, 6, HAIR)
			r(-7, 0, 14, 3, edge)
			r(-3, 2, 6, 2, PATINA)
	mid = anchor
