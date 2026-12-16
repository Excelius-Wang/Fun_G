extends Node3D
const Walker = preload("res://actors/traveller.gd")
const Painter = preload("res://actors/neighbour.gd")
const Parts = preload("res://world/parts.gd")
const Travel = preload("res://actors/travel.gd")
# Two work spots per resident on the same stretch of pavement. Distances are
# in street units. Stay off the driving line and leave both shop doors open.
const ROUTES := {
	"garage": [Vector2(-5.05, 1.32), Vector2(-7.2, 1.32), 5.0],
	"stall": [Vector2(5.6, 1.31), Vector2(3.55, 1.31), 4.1],
	"station": [Vector2(16.4, .99), Vector2(18.55, .99), 6.2],
}
const REACH := 2.65
var actors := {}
var spots := {}
var next := {}
var waits := {}
var bowls: MeshInstance3D
var lamp: MeshInstance3D
var light := OmniLight3D.new()
var boxes: MeshInstance3D
var counter: MeshInstance3D


func _ready():
	for job in ROUTES:
		var actor := Walker.new()
		actor.painter = Painter.new(job)
		actor.views = 3
		add_child(actor)
		actors[job] = actor
		spots[job] = ROUTES[job][0]
		next[job] = 1
		waits[job] = ROUTES[job][2]
		actor.idle_clock = fmod(waits[job], 2.)
	make_props()


func make_props():
	var g := Parts.new()
	for x in [3.22, 4.14]:
		g.tube(x, .94, .38, .20, .15, "f8e6b7")
		g.tube(x, 1.03, .38, .22, .055, "336387")
		g.tube(x, 1.06, .38, .17, .01, "f6d995")
	bowls = g.bake(self, "Reserved bowls")
	g = Parts.new()
	g.box(5.9, 1.04, .62, .13, .12, .14, "493442")
	g.box(5.9, 1.63, .62, .09, 1.1, .09, "493442")
	g.box(5.64, 2.16, .62, .61, .07, .08, "493442")
	g.tube(5.42, 1.82, .62, .18, .55, "c65b22")
	g.tube(5.42, 1.83, .62, .19, .37, "fff1a2")
	g.tube(5.42, 2.12, .62, .23, .09, "543238")
	lamp = g.bake(self, "Late shift lamp")
	light.position = Vector3(5.42, 1.8, .94)
	light.light_color = Color("ff9a42")
	light.light_energy = 3.
	light.omni_range = 2.
	add_child(light)
	g = Parts.new()
	g.box(19.42, .82, .06, 1.56, .16, .78, "b56841")
	for x in [18.8, 20.04]:
		g.box(x, .41, .06, .12, .82, .6, "513438")
	counter = g.bake(self, "Duty desk")
	g = Parts.new()
	for x in [19.07, 19.76]:
		g.box(x, 1.04, .07, .56, .28, .39, "54798b")
		g.box(x, 1.17, .07, .59, .09, .43, "ffe5ad")
	# Xu tied only the tin with extra scallions.
	g.box(19.07, 1.08, .07, .08, .32, .46, "d26939")
	g.box(19.07, 1.26, .07, .19, .07, .09, "d26939")
	boxes = g.bake(self, "Driver lunches")


func nearby(travel: Travel) -> String:
	if not travel.aboard:
		for job in spots:
			if travel.person.distance_to(spots[job]) <= REACH:
				return job
	return ""


func tick(
	dt: float,
	travel: Travel,
	speaker: String,
	supper: String,
	camera: Camera3D,
	road: ShaderMaterial
):
	bowls.visible = supper not in ["carrying", "delivered"]
	lamp.visible = supper == "lamp"
	light.visible = lamp.visible
	boxes.visible = supper == "delivered"
	var shadows := PackedVector2Array()
	for job in ROUTES:
		var actor: Walker = actors[job]
		var p: Vector2 = spots[job]
		var goal: Vector2 = ROUTES[job][next[job]]
		var new_spot := p
		if speaker == job:
			actor.facing = 1 if travel.person.x >= p.x else -1
			actor.pose_dir = 1
		else:
			waits[job] -= dt
			if waits[job] <= 0.:
				new_spot = p.move_toward(goal, dt * 1.12)
				if new_spot == goal:
					waits[job] = ROUTES[job][2]
					next[job] = 1 - next[job]
		# Step aside within the frontage if the player parks at a work spot.
		if not travel.safe_on_foot(new_spot):
			var alternative: Vector2 = ROUTES[job][1 - next[job]]
			if travel.safe_on_foot(alternative):
				new_spot = p.move_toward(alternative, 3. * dt)
			else:
				new_spot = p.move_toward(goal, 3. * dt)
		elif (
			not travel.aboard
			and absf(travel.person.y - p.y) < .62
			and absf(travel.person.x - new_spot.x) < 1.08
		):
			var offset := 1.1 if travel.person.x < p.x else -1.1
			var escape := Vector2(travel.person.x + offset, p.y)
			escape.x = clampf(
				escape.x,
				minf(goal.x, ROUTES[job][1 - next[job]].x) - .6,
				maxf(goal.x, ROUTES[job][1 - next[job]].x) + .6
			)
			new_spot = p.move_toward(escape, dt * 3.)
		spots[job] = new_spot
		shadows.append(new_spot)
		var motion := (new_spot - p) / maxf(.001, dt)
		if motion.is_zero_approx() and speaker != job:
			actor.pose_dir = 0
		actor.tick(motion, dt)
		actor.position = Vector3(new_spot.x, .05, new_spot.y) + camera.basis.z * .87
	road.set_shader_parameter("residents", shadows)
