extends RefCounted
## Unified spatial contract for every playable map (town street, interior room, expedition yard).
## Travel, SaveStore, Stage builders, and HUD read bounds, collision, portals, and containers here
## instead of hardcoding Greystone street constants.
const Streets = preload("res://world/streets.gd")
const Plan = preload("res://world/scenic/plan.gd")
const GaragePlan = preload("res://world/places/garage/plan.gd")
const START := "garage_yard"   # where a new game begins
const IDS := ["greystone", "garage_yard", "garage_room", "bunkhouse", "keeper_ruin", "west_depot"]
const FOOT_RADIUS := .34

var id := ""
var title_key := ""
var yard := Rect2()
var obstacles: Array[Rect2] = []
var water := Vector2(999.0, 999.0)
var radii := Vector2.ZERO
var vehicle_allowed := true
var foot_spawn := Vector2.ZERO
var car_spawn := Vector2.ZERO
var car_angle := 0.0
var portals: Array[Dictionary] = []
var containers: Array[Dictionary] = []
var scene := ""      # script of a place that draws itself, see world/scenic; the other maps share world/stage.gd
var plan: Plan       # its ground: turned blocks and heights. The other maps are flat and have straight ones


static func all_ids() -> PackedStringArray:
	return PackedStringArray(IDS)


static func has_map(map_id: String) -> bool:
	return map_id in IDS


static func is_interior(map_id: String) -> bool:
	return map_id in ["garage_room", "bunkhouse", "keeper_ruin"]


static func for_id(map_id: String):
	match map_id:
		"greystone":
			return _greystone()
		"garage_yard":
			return _garage_yard()
		"garage_room":
			return _garage_room()
		"bunkhouse":
			return _bunkhouse()
		"keeper_ruin":
			return _keeper_ruin()
		"west_depot":
			return _west_depot()
	return null


func open_ground(p: Vector2, r: float) -> bool:
	if not yard.grow(-r).has_point(p):
		return false
	for s in obstacles:
		var near := p.clamp(s.position, s.end)
		if near.distance_squared_to(p) < r * r:
			return false
	return plan == null or plan.roomy(p, r)


## Room to stand. A built place keeps less distance in depth, because the people in it are flat pictures.
func footing(p: Vector2) -> bool:
	if plan:
		return yard.has_point(p) and plan.clear(p)
	return open_ground(p, FOOT_RADIUS)


func floor_at(p: Vector2) -> float:
	return plan.floor_at(p) if plan else 0.0


## One step that is not up or down a wall.
func climbs(a: Vector2, b: Vector2) -> bool:
	return plan == null or plan.climbs(a, b)


func nearby_portal(pos: Vector2, aboard: bool) -> Dictionary:
	for portal in portals:
		if aboard and not bool(portal.get("allow_vehicle", false)):
			continue
		if not aboard and bool(portal.get("wheels_only", false)):
			continue
		var zone: Rect2 = portal.get("zone", Rect2())
		if zone.has_point(pos):
			return portal
	return {}


func nearby_container(pos: Vector2, aboard: bool) -> Dictionary:
	if aboard:
		return {}
	var best := {}
	var best_d := INF
	for c in containers:
		var d := pos.distance_to(c.pos)
		if d <= float(c.reach) and d < best_d:
			best = c
			best_d = d
	return best


func place(pos: Vector2) -> Array:
	if id == "greystone":
		return Streets.place(pos)
	return []


static func _greystone():
	var m := new()
	m.id = "greystone"
	m.title_key = "town"
	m.yard = Streets.YARD
	m.obstacles = Streets.obstacles()
	m.water = Streets.WATER
	m.radii = Streets.RADII
	m.vehicle_allowed = true
	m.foot_spawn = Vector2(-2.11, 3.58)
	m.car_spawn = Vector2(1.46, 3.12)
	m.car_angle = 0.0
	m.portals = [
		{
			"id": "to_garage_yard",
			"label_key": "portal.garage_yard",
			"zone": Rect2(-9.4, -0.1, 1.9, 1.55),
			"target_map": "garage_yard",
			"target_foot": Vector2(-3.05, 5.2),
			"allow_vehicle": false,
		},
		{
			"id": "drive_to_garage_yard",
			"label_key": "portal.garage_yard",
			"zone": Rect2(-9.6, 0.2, 5.6, 6.2),
			"target_map": "garage_yard",
			"target_foot": Vector2(-3.05, 5.2),
			"target_car": Vector2(6.4, 7.7),
			"target_angle": PI,
			"allow_vehicle": true,
			"wheels_only": true,
		},
		{
			"id": "to_bunkhouse",
			"label_key": "portal.enter_bunkhouse",
			"zone": Rect2(31.8, 15.3, 2.6, 1.55),
			"target_map": "bunkhouse",
			"target_foot": Vector2(0.0, 2.55),
			"allow_vehicle": false,
		},
		{
			"id": "to_keeper_ruin",
			"label_key": "portal.enter_keeper_ruin",
			"zone": Rect2(32.8, -0.45, 2.4, 1.55),
			"target_map": "keeper_ruin",
			"target_foot": Vector2(0.0, 2.15),
			"allow_vehicle": false,
		},
		{
			"id": "to_west_depot",
			"label_key": "portal.to_west_depot",
			"zone": Rect2(-41.0, 0.2, 4.4, 6.2),
			"target_map": "west_depot",
			"target_foot": Vector2(12.2, 3.1),
			"target_car": Vector2(11.4, 3.1),
			"target_angle": PI,
			"allow_vehicle": true,
		},
	]
	m.containers = []
	return m


## The shop from the front, drawn by its own scene. The pickup stands in the lit bay.
static func _garage_yard():
	var m := new()
	m.id = "garage_yard"
	m.title_key = "place.garage"
	m.scene = "res://world/places/garage/place.gd"
	m.plan = GaragePlan.new()
	m.yard = m.plan.yard
	m.vehicle_allowed = true
	m.foot_spawn = m.plan.spot
	m.car_spawn = GaragePlan.PARKED
	m.car_angle = GaragePlan.HEADING
	m.portals = [
		{
			"id": "to_garage_room",
			"label_key": "portal.enter_garage",
			"zone": Rect2(-4.6, -0.4, 1.2, 1.2),
			"target_map": "garage_room",
			"target_foot": Vector2(0.0, 2.25),
			"allow_vehicle": false,
		},
		{
			"id": "to_greystone_east",
			"label_key": "portal.street_east",
			"zone": Rect2(9.6, 2.8, 4.4, 8.6),
			"target_map": "greystone",
			"target_foot": Vector2(-1.9, 3.6),
			"target_car": Vector2(1.46, 3.12),
			"target_angle": 0.0,
			"allow_vehicle": true,
		},
		{
			"id": "to_greystone_west",
			"label_key": "portal.street_west",
			"zone": Rect2(-13.6, 2.9, 10.1, 8.5),
			"target_map": "greystone",
			"target_foot": Vector2(-13.0, 3.6),
			"target_car": Vector2(-15.0, 3.12),
			"target_angle": PI,
			"allow_vehicle": true,
		},
	]
	return m


static func _garage_room():
	var m := new()
	m.id = "garage_room"
	m.title_key = "map.garage_room"
	m.yard = Rect2(-4.8, -3.2, 9.6, 6.4)
	m.obstacles = [
		Rect2(-4.8, -3.2, 4.2, 1.55),
		Rect2(1.8, -3.2, 3.0, 1.65),
		Rect2(-4.8, 0.8, 1.4, 2.4),
	]
	m.vehicle_allowed = false
	m.foot_spawn = Vector2(0.0, 2.25)
	m.car_spawn = Vector2.ZERO
	m.car_angle = 0.0
	m.portals = [
		{
			"id": "to_garage_yard",
			"label_key": "portal.leave_garage",
			"zone": Rect2(-1.3, 1.85, 2.6, 1.35),
			"target_map": "garage_yard",
			"target_foot": Vector2(-4.0, 0.75),
			"allow_vehicle": false,
		},
	]
	m.containers = [
		{
			"id": "garage_bench",
			"label_key": "container.garage_bench",
			"pos": Vector2(-1.4, -1.25),
			"reach": 2.1,
		},
	]
	return m


static func _bunkhouse():
	var m := new()
	m.id = "bunkhouse"
	m.title_key = "map.bunkhouse"
	m.yard = Rect2(-6.0, -3.5, 12.0, 7.0)
	m.obstacles = [
		Rect2(-5.9, -3.4, 2.3, 4.4),
		Rect2(-1.8, -3.4, 3.6, 1.45),
		Rect2(3.5, -3.4, 2.4, 4.4),
		Rect2(-1.6, -0.35, 3.2, 1.35),
	]
	m.vehicle_allowed = false
	m.foot_spawn = Vector2(0.0, 2.55)
	m.car_spawn = Vector2.ZERO
	m.car_angle = 0.0
	m.portals = [
		{
			"id": "to_greystone",
			"label_key": "portal.leave_bunkhouse",
			"zone": Rect2(-1.4, 2.05, 2.8, 1.4),
			"target_map": "greystone",
			"target_foot": Vector2(33.1, 16.15),
			"allow_vehicle": false,
		},
	]
	m.containers = [
		{
			"id": "cal_tin_box",
			"label_key": "container.cal_tin_box",
			"pos": Vector2(3.6, -2.05),
			"reach": 2.0,
		},
	]
	return m


static func _keeper_ruin():
	var m := new()
	m.id = "keeper_ruin"
	m.title_key = "map.keeper_ruin"
	m.yard = Rect2(-4.4, -3.1, 8.8, 6.2)
	m.obstacles = [
		Rect2(1.4, -3.0, 2.9, 2.2),
		Rect2(-4.3, -3.0, 3.4, 1.55),
		Rect2(-4.3, 0.7, 1.8, 2.2),
	]
	m.vehicle_allowed = false
	m.foot_spawn = Vector2(0.0, 2.15)
	m.car_spawn = Vector2.ZERO
	m.car_angle = 0.0
	m.portals = [
		{
			"id": "to_greystone",
			"label_key": "portal.leave_keeper_ruin",
			"zone": Rect2(-1.3, 1.75, 2.6, 1.3),
			"target_map": "greystone",
			"target_foot": Vector2(34.0, 0.45),
			"allow_vehicle": false,
		},
	]
	m.containers = [
		{
			"id": "keeper_chest",
			"label_key": "container.keeper_chest",
			"pos": Vector2(-2.2, -1.65),
			"reach": 2.1,
		},
	]
	return m


static func _west_depot():
	var m := new()
	m.id = "west_depot"
	m.title_key = "map.west_depot"
	m.yard = Rect2(-18.0, -8.0, 34.0, 22.0)
	m.obstacles = [
		Rect2(-16.5, -7.8, 10.5, 4.6),
		Rect2(-2.0, -7.8, 9.2, 4.2),
		Rect2(-16.0, 6.2, 7.2, 4.2),
		Rect2(-1.8, 6.8, 4.8, 3.6),
		Rect2(6.8, 7.6, 5.4, 3.4),
	]
	m.water = Vector2(-8.2, 2.8)
	m.radii = Vector2(2.3, 1.1)
	m.vehicle_allowed = true
	m.foot_spawn = Vector2(12.2, 3.1)
	m.car_spawn = Vector2(11.4, 3.1)
	m.car_angle = PI
	m.portals = [
		{
			"id": "to_greystone",
			"label_key": "portal.to_greystone",
			"zone": Rect2(10.4, -0.5, 5.6, 7.2),
			"target_map": "greystone",
			"target_foot": Vector2(-36.2, 3.12),
			"target_car": Vector2(-35.2, 3.12),
			"target_angle": 0.0,
			"allow_vehicle": true,
		},
	]
	m.containers = [
		{
			"id": "depot_motor_crate",
			"label_key": "container.depot_motor_crate",
			"pos": Vector2(-10.5, -2.6),
			"reach": 2.4,
		},
		{
			"id": "depot_side_locker",
			"label_key": "container.depot_side_locker",
			"pos": Vector2(2.6, -3.0),
			"reach": 2.2,
		},
		{
			"id": "depot_scrap_bin",
			"label_key": "container.depot_scrap_bin",
			"pos": Vector2(-11.2, 5.6),
			"reach": 2.3,
		},
	]
	return m
