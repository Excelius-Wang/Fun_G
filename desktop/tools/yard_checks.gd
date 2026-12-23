extends SceneTree
## Headless tests of the shop's yard: footing, steps and ramp, driving in and out, people in the way,
## and every way out of every map.
const Travel = preload("res://actors/travel.gd")
const WorldMap = preload("res://world/world_map.gd")
const Save = preload("res://persistence/save_store.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const Story = preload("res://gameplay/pump_order.gd")
const GaragePlan = preload("res://world/places/garage/plan.gd")
const Pickup = preload("res://actors/pickup/pickup.gd")
const DT := 1.0 / 60.0
const WAYS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]

var count := 0
var errors := 0


func expect(ok: bool, label: String):
	count += 1
	if not ok:
		print("FAIL ", label)
		errors += 1


## Holds a direction and says whether every frame on the way was a legal one.
func hold(sim: Travel, way: Vector2, frames: int, slow := false) -> bool:
	for i in frames:
		var before := sim.person
		sim.advance(way.normalized(), false, DT, slow)
		if sim.aboard:
			if not sim.fits(sim.car, sim.angle):
				return false
		elif not sim.safe_on_foot(sim.person) or absf(sim.map.floor_at(sim.person) - sim.map.floor_at(before)) > .3:   # across and down in one frame can take the side of a tread
			print("  stopped at ", before, " to ", sim.person, " height ", sim.map.floor_at(before), " ", sim.map.floor_at(sim.person), " legal ", sim.safe_on_foot(sim.person))
			return false
	return true


func from(at: Vector2, aboard := false, heading := 0.) -> Travel:
	var sim := Travel.new("garage_yard")
	sim.aboard = aboard
	if aboard:
		sim.car = at
		sim.angle = heading
	else:
		sim.person = at
	return sim


func test_start():
	var sim := Travel.new(WorldMap.START)
	expect(sim.person_map == "garage_yard" and sim.car_map == "garage_yard", "a new game starts at the shop with the pickup")
	expect(sim.fits(sim.car, sim.angle) and sim.car == GaragePlan.PARKED, "pickup stands in the lit bay")
	expect(sim.safe_on_foot(sim.person) and not sim.aboard, "Cal starts on foot")
	expect(sim.map.nearby_portal(sim.person, false).is_empty(), "no way out offered at the start")


func test_on_foot():
	var sim := from(Vector2(-3.05, 2.0))
	expect(hold(sim, Vector2.DOWN, 90) and sim.map.floor_at(sim.person) == GaragePlan.ROAD, "down the front steps")
	expect(hold(sim, Vector2.UP, 90) and sim.map.floor_at(sim.person) > -.01, "and up again")
	sim = from(Vector2(4.2, 2.3))
	expect(hold(sim, Vector2.DOWN, 90) and sim.person.y < GaragePlan.EDGE + .1, "the edge of the quay stops people")
	sim = from(Vector2(4.2, 4.5))
	expect(hold(sim, Vector2.UP, 90) and sim.person.y > GaragePlan.EDGE - .1, "nobody climbs the quay from the road")
	sim = from(Vector2(1.6, 2.35))
	expect(hold(sim, Vector2.DOWN, 90) and sim.person.y > 5., "down the ramp on foot")
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var legal := true
	for start: Vector2 in [Vector2(-3.05, 1.7), Vector2(3.0, 6.0), Vector2(9.5, .5)]:
		sim = from(start)
		expect(sim.safe_on_foot(start), "legal start %s" % start)
		for i in 90:
			legal = legal and hold(sim, WAYS[random.randi() % 8], random.randi_range(10, 80), random.randf() < .2)
	expect(legal, "wandering never ends up in a wall, in the car or over an edge")


func test_driving():
	var sim := from(GaragePlan.PARKED, true, GaragePlan.HEADING)
	expect(hold(sim, Vector2.DOWN, 170) and sim.car.y > 7., "out of the bay and down the ramp")
	expect(hold(sim, Vector2.RIGHT, 160) and sim.map.nearby_portal(sim.car, true).get("id", "") == "to_greystone_east", "east along the road")
	expect(hold(sim, Vector2.LEFT, 330) and sim.map.nearby_portal(sim.car, true).get("id", "") == "to_greystone_west", "west along the road")
	for x: float in [-1.8, -1.0, 0.0, 1.0, 2.2]:
		sim = from(Vector2(x, 7.2), true)
		expect(hold(sim, Vector2.UP, 200) and sim.car.y < .2, "up the ramp and into the bay from x %.1f" % x)
	var random := RandomNumberGenerator.new()
	random.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11
	var legal := true
	var stuck := 0
	for round in 3:
		sim = from(GaragePlan.PARKED, true, GaragePlan.HEADING)
		for i in 40:
			legal = legal and hold(sim, WAYS[random.randi() % 4], random.randi_range(10, 110), random.randf() < .2)
		# From wherever that ended there is still some way to go on
		var free := false
		for way in WAYS.slice(0, 4):
			var at := sim.car
			hold(sim, way, 60)
			free = free or sim.car.distance_to(at) > .3
		if not free:
			print("  stuck at ", sim.car, " heading ", rad_to_deg(sim.angle))
			stuck += 1
	expect(legal, "the pickup never overlaps a wall, a kerb or an edge")
	expect(stuck == 0, "the pickup never gets stuck")
	sim = from(Vector2(-3.05, 1.7))
	sim.person = Vector2(-1.98, .8)
	expect(sim.switch_seat() and sim.aboard, "board in the bay")
	expect(sim.switch_seat() and sim.safe_on_foot(sim.person), "get out in the bay")
	sim = from(Vector2(.2, 3.6), true, -PI * .5)
	if sim.fits(sim.car, sim.angle) and sim.switch_seat():
		expect(sim.safe_on_foot(sim.person) and absf(sim.map.floor_at(sim.person) - sim.map.floor_at(sim.car)) < .5, "get out on the ramp, not over its side")


func test_people():
	var sim := from(Vector2(-1., 7.4), true)
	sim.crowd = PackedVector2Array([Vector2(6., 7.4)])
	hold(sim, Vector2.RIGHT, 200)
	expect(sim.car.x > 0. and Travel.spacing(sim.crowd[0], sim.car, sim.angle) >= Travel.RADIUS, "the pickup stops for somebody in the road")
	sim.crowd = PackedVector2Array()
	hold(sim, Vector2.RIGHT, 100)
	expect(sim.car.x > 6., "and goes on when the road is clear")


func test_ramp_pitch():
	var plan := GaragePlan.new()
	var pickup := Pickup.new(StandardMaterial3D.new())
	pickup.stand(Vector2(.2, 3.8), -PI * .5, plan.floor_at)
	var nose := pickup.transform * Vector3(0, 0, 1)
	var tail := pickup.transform * Vector3(0, 0, -1)
	expect(nose.z > tail.z and nose.y < tail.y - .3, "nose down on the way down")
	pickup.stand(Vector2(2., 7.4), 0., plan.floor_at)
	nose = pickup.transform * Vector3(0, 0, 1)
	expect(nose.x > 2.9 and is_equal_approx(pickup.position.y, GaragePlan.ROAD) and is_equal_approx(nose.y, GaragePlan.ROAD), "level on the road")
	pickup.free()


func test_ways_out():
	for map_id in WorldMap.all_ids():
		for portal in WorldMap.for_id(map_id).portals:
			var label := "%s %s" % [map_id, portal.id]
			expect(WorldMap.has_map(portal.target_map), label + " leads somewhere")
			for locale in ["zh_CN", "en"]:
				var words: Translation = load("res://i18n/%s.po" % locale)
				expect(not String(words.get_message(portal.label_key)).is_empty(), "%s has a label in %s" % [label, locale])
			if not portal.get("wheels_only", false):
				var sim := Travel.new(map_id)
				expect(sim.use_portal(portal) and sim.person_map == portal.target_map and sim.safe_on_foot(sim.person), label + " on foot")
			if portal.allow_vehicle:
				var sim := Travel.new(map_id)
				sim.aboard = true
				expect(sim.use_portal(portal) and sim.car_map == portal.target_map and sim.fits(sim.car, sim.angle), label + " by car")


func test_saves():
	var folder := OS.get_cache_dir().path_join("oldshore-yard-%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(folder)
	var store := Save.new(folder)
	var sim := from(Vector2(-3.05, 1.7), true, 0.)
	sim.car = Vector2(4., 7.4)
	var cargo := Cargo.new()
	expect(store.write(Save.AUTO, sim, Story.new(), cargo), "save on the road below the shop")
	var back: Dictionary = store.read(Save.AUTO)
	expect(back.get("travel") != null and back.travel.person_map == "garage_yard" and back.travel.car.is_equal_approx(sim.car) and back.travel.aboard, "and load it")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


## The car before the pickup was 5.03 long and 2.43 wide.
func test_older_saves():
	var store := Save.new("")
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var tight := 0
	var lost := 0
	for map_id in ["greystone", "west_depot"]:
		var sim := Travel.new(map_id)
		var area: Rect2 = sim.map.yard
		for i in 6000:
			sim.car = area.position + Vector2(random.randf(), random.randf()) * area.size
			sim.angle = random.randi() % 4 * PI * .5
			var stood := true
			for part: float in [-1.304, 0., 1.304]:
				var p: Vector2 = sim.car + sim.forward() * part
				stood = stood and sim.map.open_ground(p, 1.214) and area.grow(-1.214).has_point(p)
			if not stood or sim.fits(sim.car, sim.angle):
				continue
			tight += 1
			sim.aboard = true
			var data := store.encode(sim, Story.new(), Cargo.new())
			if store.decode(data).is_empty():
				lost += 1
				print("  lost at ", map_id, " ", sim.car, " heading ", roundi(rad_to_deg(sim.angle)))
	expect(tight > 20, "found places where only the older car fitted (%d)" % tight)
	expect(lost == 0, "older saves close to a wall still load (%d of %d lost)" % [lost, tight])


func _init():
	test_start()
	test_older_saves()
	test_on_foot()
	test_driving()
	test_people()
	test_ramp_pitch()
	test_ways_out()
	test_saves()
	print("Yard checks: ", count, " failures: ", errors)
	quit(0 if errors == 0 else 1)
