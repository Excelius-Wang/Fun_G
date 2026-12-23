extends Node3D
const Hd2dActor = preload("res://actors/hd2d_actor.gd")
const Parts = preload("res://world/parts.gd")
const Showcase = preload("res://world/showcase.gd")
const Travel = preload("res://actors/travel.gd")
const GaragePlan = preload("res://world/places/garage/plan.gd")
# Unified Tier A cast mapping: every Greystone resident runs on Character Factory v2.2.
const CAST := {
	"garage": "mack",
	"stall": "nora",
	"station": "finn",
}
# Two work spots per resident on the same stretch of pavement. Distances are
# in street units. Stay off the driving line and leave both shop doors open.
const ROUTES := {
	"stall": [Vector2(5.6, 1.31), Vector2(3.55, 1.31), 4.1],
	"station": [Vector2(16.4, .99), Vector2(18.55, .99), 6.2],
}
const REACH := 2.65
# Which map each of them works on. Mack is in his own yard, drawn by that place.
const HOMES := {"garage": "garage_yard", "stall": "greystone", "station": "greystone"}
var actors := {}
var spots := {}
var next := {}
var waits := {}
var bowls: Node3D
var lamp: MeshInstance3D
var light := OmniLight3D.new()
var boxes: MeshInstance3D
var counter: MeshInstance3D


func _ready():
	var mack := Hd2dActor.new(CAST.garage)   # only for his face in a conversation
	mack.hide()
	add_child(mack)
	actors["garage"] = mack
	spots["garage"] = GaragePlan.MACK
	for job in ROUTES:
		var actor := Hd2dActor.new(String(CAST[job]))
		add_child(actor)
		actors[job] = actor
		spots[job] = ROUTES[job][0]
		next[job] = 1
		waits[job] = ROUTES[job][2]
		actor.idle_clock = fmod(waits[job], 2.)
	make_props()


func make_props():
	# 1:1 human-scale steaming blue-rimmed ceramic ramen bowls (Scheme S-1, replaces oversized 40cm cylinders!)
	bowls = Node3D.new()
	bowls.name = "Reserved bowls"
	add_child(bowls)
	for i in 2:
		var bx: float = [3.26, 4.08][i]
		Showcase.make_prop_sprite(
			bowls,
			"Bowl_%d" % i,
			"prop_ramen_bowl",
			Vector3(bx, 0.96, 0.24),
			Vector2(0.42, 0.36),
			false,
			false
		)
	var g := Parts.new()
	g.box(5.9, 1.04, .62, .13, .12, .14, "493442")
	g.box(5.9, 1.63, .62, .09, 1.1, .09, "493442")
	g.box(5.64, 2.16, .62, .61, .07, .08, "493442")
	g.tube(5.42, 1.82, .62, .18, .55, "c65b22")
	g.tube(5.42, 1.83, .62, .19, .37, "fff1a2")
	g.tube(5.42, 2.12, .62, .23, .09, "543238")
	lamp = g.bake(self, "Late shift lamp")
	light.position = Vector3(5.42, 2.02, 1.12)
	light.light_color = Color("ffd08c")
	light.light_energy = 1.35
	light.omni_range = 5.4
	light.omni_attenuation = 1.45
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
	# Nora tied only the tin with extra scallions.
	g.box(19.07, 1.08, .07, .08, .32, .46, "d26939")
	g.box(19.07, 1.26, .07, .19, .07, .09, "d26939")
	boxes = g.bake(self, "Driver lunches")


func nearby(travel: Travel) -> String:
	if not travel.aboard:
		for job in spots:
			# The office door is close to Mack, so there one has to walk up to him
			var reach := 1.6 if job == "garage" else REACH
			if HOMES[job] == travel.person_map and travel.person.distance_to(spots[job]) <= reach:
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
		var actor = actors[job]
		var is_hd2d := actor is Hd2dActor
		var p: Vector2 = spots[job]
		var goal: Vector2 = ROUTES[job][next[job]]
		var new_spot := p
		if is_hd2d:
			# Stationary Tier A residents tend their posts (garage / stall / station) cleanly.
			var near_post := (not travel.aboard) and travel.person.distance_to(p) <= REACH + 0.85
			actor.greeting = (speaker == job) or near_post
			actor.stall_lamp = lamp.visible and job == "stall"
			actor.facing = 1 if travel.person.x >= p.x else -1
			new_spot = ROUTES[job][0]
		elif speaker == job:
			actor.facing = 1 if travel.person.x >= p.x else -1
			actor.pose_dir = 1
		else:
			waits[job] -= dt
			if waits[job] <= 0.:
				new_spot = p.move_toward(goal, dt * 1.12)
				if new_spot == goal:
					waits[job] = ROUTES[job][2]
					next[job] = 1 - next[job]
		# Step aside within the frontage if the player parks at a work spot (legacy walkers only).
		if not is_hd2d and not travel.safe_on_foot(new_spot):
			var alternative: Vector2 = ROUTES[job][1 - next[job]]
			if travel.safe_on_foot(alternative):
				new_spot = p.move_toward(alternative, 3. * dt)
			else:
				new_spot = p.move_toward(goal, 3. * dt)
		elif (
			not is_hd2d
			and not travel.aboard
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
		shadows.append(Vector2(99.0, 99.0) if is_hd2d else new_spot)
		var motion := (new_spot - p) / maxf(.001, dt)
		if motion.is_zero_approx() and speaker != job:
			actor.pose_dir = 0
		actor.tick(motion, dt)
		if is_hd2d:
			actor.position = Vector3(new_spot.x, 0.015, new_spot.y)
		else:
			actor.position = Vector3(new_spot.x, .05, new_spot.y) + camera.basis.z * .87
	road.set_shader_parameter("residents", shadows)
