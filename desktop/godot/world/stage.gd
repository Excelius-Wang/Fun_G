extends Node3D
const Travel = preload("res://actors/travel.gd")
const Garage = preload("res://world/garage.gd")
const Meadow = preload("res://world/meadow.gd")
const Rig = preload("res://actors/hauler.gd")
const Hd2dActor = preload("res://actors/hd2d_actor.gd")
const ROAD = preload("res://shaders/basin.gdshader")
const POST_SHADER = preload("res://shaders/hd2d_post.gdshader")
const DUST_SHADER = preload("res://shaders/hd2d_dust.gdshader")
const Parts = preload("res://world/parts.gd")
const Map = preload("res://world/streets.gd")
const WorldMap = preload("res://world/world_map.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const GreystoneQuarters = preload("res://world/maps/greystone_quarters.gd")
const GarageRoomStage = preload("res://world/maps/garage_room_stage.gd")
const BunkhouseStage = preload("res://world/maps/bunkhouse_stage.gd")
const KeeperRuinStage = preload("res://world/maps/keeper_ruin_stage.gd")
const WestDepotStage = preload("res://world/maps/west_depot_stage.gd")
var active_map := "greystone"
var greystone_root := Node3D.new()
var map_roots := {}
var map_roads := {}
var item_nodes := {}
var cam := Camera3D.new()
var truck := Rig.new()
var walker := Hd2dActor.new("cal")
var partner := Hd2dActor.new("mina")
var show_partner := true
var partner_pos := Vector2(1.36, 0.16)
var partner_moving := false
var partner_running := false
var trail: Array[Vector2] = []
var post_mat: ShaderMaterial
var boot_puffs: Array[Dictionary] = []
var road := ShaderMaterial.new()
var plants: ShaderMaterial
var cover: Array[ShaderMaterial] = []
var view := Vector2.ZERO
var horizon := preload("res://world/horizon.gd").new()
var elapsed := 0.
var in_dialogue := false
var framing := 0.
var pump: MeshInstance3D
var turbine_rotor: Node3D
var ambient_cast: Array = []
var wakes := PackedVector4Array()
var marks := PackedVector4Array()
var next_mark := 0
var next_wave := 0
var previous := Vector2.ZERO
var dust: Array[MeshInstance3D] = []
var next_dust := 0
var rng := RandomNumberGenerator.new()


func _ready():
	rng.seed = 91
	wakes.resize(10)
	marks.resize(64)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(1, -1.13, .62))
	sun.shadow_enabled = true
	sun.shadow_bias = .022
	sun.shadow_normal_bias = .16
	sun.shadow_blur = 2.4
	sun.directional_shadow_max_distance = 46.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 1.6
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 24.8
	cam.rotation.x = deg_to_rad(-Map.PITCH)
	cam.far = 120
	cam.current = true
	horizon.build(cam)
	# Full-screen Scheme I-1 HD-2D post-process quad attached to camera
	var post_quad := MeshInstance3D.new()
	post_quad.name = "Hd2dPost"
	var pq := QuadMesh.new()
	pq.size = Vector2(2.0, 2.0)
	post_quad.mesh = pq
	post_quad.extra_cull_margin = 16384.0
	post_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post_mat = ShaderMaterial.new()
	post_mat.shader = POST_SHADER
	post_quad.material_override = post_mat
	cam.add_child(post_quad)
	greystone_root.name = "Map_greystone"
	add_child(greystone_root)
	map_roots["greystone"] = greystone_root
	road.shader = ROAD
	road.set_shader_parameter("tex_road", preload("res://assets/world/arch_road.png"))
	road.set_shader_parameter("nrm_road", preload("res://assets/world/arch_road_normal.png"))
	road.set_shader_parameter("tex_sidewalk", preload("res://assets/world/arch_sidewalk.png"))
	road.set_shader_parameter("nrm_sidewalk", preload("res://assets/world/arch_sidewalk_normal.png"))
	road.set_shader_parameter("vehicle_scale", Travel.BODY_SCALE)
	road.set_shader_parameter("puddle", Travel.WATER)
	road.set_shader_parameter("radii", Travel.RADII)
	map_roads["greystone"] = road
	var basin := MeshInstance3D.new()
	var tile := PlaneMesh.new()
	tile.size = Vector2(120., 54.)
	basin.mesh = tile
	basin.position.z = 18.42
	basin.material_override = road
	greystone_root.add_child(basin)
	var built := Node3D.new()
	built.name = "Reoccupied blocks"
	built.scale.y = Map.ELEVATION
	greystone_root.add_child(built)
	var shed: Transform3D = Garage.new().build(built)
	preload("res://world/frontages.gd").new().draw(built, shed)
	var ruins := preload("res://world/reclaimed.gd").new()
	ruins.build(built, shed)
	var showcase := preload("res://world/showcase.gd")
	showcase.build_showcase(built, shed)
	var terrace := preload("res://world/terrace.gd")
	terrace.build_architecture(built, shed)
	showcase.build_street_props(greystone_root, shed)
	terrace.build_organic(greystone_root, shed)
	var quarters_info := GreystoneQuarters.build(greystone_root, built)
	turbine_rotor = quarters_info.turbine
	ambient_cast = quarters_info.ambient
	pump = ruins.salt_pump(built)
	preload("res://world/salvage.gd").new().debris(greystone_root)
	# Subtle v0.7 portal signposts (West Gate road sign to West Bank Depot + garage doorway mat)
	ArchKit.weathered_sign(greystone_root, Preset.oldshore_arid(), Vector3(-39.6, 1.85, 0.55), 2.7, 0.68, "sign.to_west_depot", "metal_post", 0.0)
	PropKit.place_portal_marker(greystone_root, "GarageDoorPortalMat", Vector3(-8.35, 0.0, 0.72), Vector2(1.45, 0.75), Color("ffcf86"))
	# Real 3D warm practical shopfront OmniLight3D rig: rich warm shop pools with tightened range
	# so shops glow warmly without turning the whole asphalt roadway orange.
	_add_shop_light("GarageBayLight", shed * Vector3(1.75, 2.55, 1.45), Color("ffd39a"), 2.00, 6.2, 1.46)
	_add_shop_light("GarageOfficeLight", shed * Vector3(-2.35, 2.15, 1.65), Color("ffcb8c"), 1.25, 5.0, 1.54)
	_add_shop_light("NoodleStallLight", Vector3(4.35, 2.10, 1.25), Color("ffc884"), 2.00, 6.0, 1.44)
	_add_shop_light("WaterStationLight", Vector3(17.25, 2.15, 1.15), Color("ffd59e"), 1.55, 5.8, 1.50)
	# Only static roof and salvage meshes can cut away. The player and
	# their truck use the same paint shader but separate materials.
	var facade_shader := preload("res://shaders/hd2d_facade.gdshader")
	for node in built.get_children() + greystone_root.get_children():
		if node is MeshInstance3D:
			var surface = node.material_override
			if surface is ShaderMaterial and (surface.shader == Parts.PAINT or surface.shader == facade_shader):
				cover.append(surface)
	plants = Meadow.plant(greystone_root, Travel.WATER, Travel.RADII)
	truck.scale = Vector3.ONE * Travel.BODY_SCALE
	add_child(truck)
	walker.can_run = true
	walker.l3_trigger_at = 4.6
	add_child(walker)
	partner.can_run = true
	partner.breeze_phase = 0.42
	partner.l3_trigger_at = 5.2
	add_child(partner)
	plants.set_shader_parameter("vehicle_scale", Travel.BODY_SCALE)
	var pebbles := Parts.new()
	for i in 385:
		var x := rng.randf_range(-49, 49)
		var z := rng.randf_range(-8., 35.)
		if Map.roadway(x, z) or (x < 0. and x > -11. and z < 0.):
			continue
		var r := rng.randf_range(.048, .35)
		pebbles.tube(
			x, 0, z, r, r * 1.45, ["9c6250", "db9462", "825350", "cc7957"][i % 4], Vector3.UP, 6
		)
	pebbles.bake(greystone_root, "Salt stones")

	# Build Scene Factory v1.2 maps (garage_room, bunkhouse, keeper_ruin interiors + west_depot yard), hidden until entered.
	for sub in [
		["garage_room", GarageRoomStage.build(self)],
		["bunkhouse", BunkhouseStage.build(self)],
		["keeper_ruin", KeeperRuinStage.build(self)],
	]:
		var mid: String = sub[0]
		var info: Dictionary = sub[1]
		(info.root as Node3D).visible = false
		map_roots[mid] = info.root
		for cid in info.item_nodes:
			item_nodes[cid] = info.item_nodes[cid]

	var depot_info := WestDepotStage.build(self)
	depot_info.root.visible = false
	map_roots["west_depot"] = depot_info.root
	map_roads["west_depot"] = depot_info.road
	for cid in depot_info.item_nodes:
		item_nodes[cid] = depot_info.item_nodes[cid]
	for i in 36:
		var puff := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(1, .74, .9)
		puff.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color("ecaa76")
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		add_child(puff)
		dust.append(puff)


func _add_shop_light(
	label_name: String, at: Vector3, col: Color, energy: float, radius: float, atten: float
) -> void:
	var l := OmniLight3D.new()
	l.name = label_name
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = atten
	l.shadow_enabled = false
	greystone_root.add_child(l)


func set_active_map(map_id: String) -> void:
	active_map = map_id
	for mid in map_roots:
		(map_roots[mid] as Node3D).visible = (mid == map_id)
	horizon.set_visible(not WorldMap.is_interior(map_id))


func sync_cargo(cargo: Cargo) -> void:
	if cargo == null:
		return
	for cid in item_nodes:
		var entry: Dictionary = item_nodes[cid]
		var n: Node3D = entry.node
		n.visible = cargo.count_at(Cargo.container_loc(cid), String(entry.item_id)) > 0


func reset(m: Travel):
	set_active_map(m.person_map)
	view = Vector2.ZERO if m.person_map != "west_depot" else (m.car if m.aboard else m.person)
	previous = m.car
	walker.reset_state()
	partner.reset_state()
	partner_pos = m.person + Vector2(1.36, 0.14)
	if not m.safe_on_foot(partner_pos):
		partner_pos = m.person + Vector2(-1.36, 0.14)
	if not m.safe_on_foot(partner_pos):
		partner_pos = m.person + Vector2(0.0, 0.9)
	trail.clear()
	trail.append(partner_pos)
	trail.append(m.person)
	partner_moving = false
	partner_running = false
	wakes.fill(Vector4.ZERO)
	marks.fill(Vector4.ZERO)
	for p in dust:
		p.hide()
	for bp in boot_puffs:
		(bp["node"] as Node).queue_free()
	boot_puffs.clear()


func _spawn_boot_dust(pos: Vector3, count: int, dir_bias: Vector3):
	for _i in count:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := ShaderMaterial.new()
		sm.shader = DUST_SHADER
		sm.set_shader_parameter("puff_color", Color(0.92, 0.74, 0.46, 0.62))
		sm.set_shader_parameter("alpha_scale", 1.0)
		sm.render_priority = 5
		mi.material_override = sm
		mi.position = pos + Vector3(rng.randf_range(-0.10, 0.10), rng.randf_range(0.04, 0.12), rng.randf_range(-0.08, 0.08))
		var s0 := rng.randf_range(0.10, 0.14)
		mi.scale = Vector3.ONE * s0
		add_child(mi)
		boot_puffs.append({
			"node": mi,
			"mat": sm,
			"vel": dir_bias + Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(0.24, 0.52), rng.randf_range(-0.18, 0.18)),
			"life": 0.0,
			"max_life": rng.randf_range(0.24, 0.34),
			"s0": s0,
			"s1": rng.randf_range(0.22, 0.30),
		})


func _update_boot_puffs(dt: float):
	var alive: Array[Dictionary] = []
	for bp in boot_puffs:
		var life := float(bp["life"]) + dt
		var max_l := float(bp["max_life"])
		var mi: MeshInstance3D = bp["node"]
		if life >= max_l:
			mi.queue_free()
			continue
		var u := life / max_l
		mi.position += (bp["vel"] as Vector3) * dt * (1.0 - u * 0.55)
		mi.scale = Vector3.ONE * lerpf(float(bp["s0"]), float(bp["s1"]), smoothstep(0.0, 1.0, u))
		(bp["mat"] as ShaderMaterial).set_shader_parameter("alpha_scale", (1.0 - u) * (1.0 - u * 0.45))
		bp["life"] = life
		alive.append(bp)
	boot_puffs = alive


func _sample_trail_behind(dist_back: float, fallback: Vector2) -> Vector2:
	if trail.is_empty():
		return fallback
	var acc := 0.0
	for i in range(trail.size() - 1, 0, -1):
		var seg_len := trail[i].distance_to(trail[i - 1])
		if acc + seg_len >= dist_back:
			var t := (dist_back - acc) / maxf(0.001, seg_len)
			return trail[i].lerp(trail[i - 1], t)
		acc += seg_len
	return trail[0]


func emit(p: Vector2, water: bool):
	var puff := dust[next_dust]
	next_dust = (next_dust + 1) % dust.size()
	puff.position = Vector3(p.x, .15, p.y)
	puff.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
	puff.scale = Vector3.ONE * (.079 if water else .126)
	puff.material_override.albedo_color = Color("abe9e3") if water else Color("ffa961")
	puff.set_meta(
		"velocity",
		Vector3(rng.randf_range(-.7, .7), 2.4 if water else .67, rng.randf_range(-.8, .8))
	)
	puff.set_meta("age", 0.)
	puff.set_meta("wet", water)
	puff.show()


func tracks(m: Travel, dt: float):
	for i in wakes.size():
		var w := wakes[i]
		wakes[i] = Vector4(w.x, w.y, w.z + dt * .92, maxf(0, w.w - dt * .82))
	for i in marks.size():
		marks[i].w = maxf(0, marks[i].w - dt * .17)
	if previous.distance_to(m.car) > .26:
		for side in [-1., 1.]:
			var direction := -1. if m.backing else 1.
			var p := (
				m.car
				+ Vector2(-Travel.AXLE * direction, side * Travel.HALF_TRACK).rotated(-m.angle)
			)
			marks[next_mark] = Vector4(p.x, p.y, m.angle, 1.)
			next_mark = (next_mark + 1) % marks.size()
			var front := p + m.forward() * 2. * Travel.AXLE * direction
			emit(p, m.wet(p))
			if m.wet(front):
				wakes[next_wave] = Vector4(front.x, front.y, 0., 1.)
				next_wave = (next_wave + 1) % wakes.size()
				emit(front, true)
		previous = m.car
	for puff in dust:
		if not puff.visible:
			continue
		var age: float = puff.get_meta("age") + dt
		var velocity: Vector3 = puff.get_meta("velocity")
		var wet: bool = puff.get_meta("wet")
		if wet:
			velocity.y -= age * 9.
		puff.position += velocity * dt
		puff.scale += Vector3.ONE * (.07 if wet else .29) * dt
		puff.material_override.albedo_color.a = maxf(0., .8 - age * (1.85 if wet else 1.12))
		puff.set_meta("age", age)
		if age > .73 or puff.position.y < 0.:
			puff.hide()
	var active_road: ShaderMaterial = map_roads.get(m.person_map, null)
	if active_road != null:
		active_road.set_shader_parameter("tracks", marks)
		active_road.set_shader_parameter("wakes", wakes)


func step_partner_follow(m: Travel, dt: float) -> Vector2:
	# Smooth hysteresis breadcrumb follow for companion Mina (speed matched 1:1 with Cal, zero jitter!)
	if not m.aboard:
		if trail.is_empty() or trail[trail.size() - 1].distance_to(m.person) >= 0.06:
			trail.append(m.person)
			if trail.size() > 160:
				trail.pop_front()
	var partner_vel := Vector2.ZERO
	if show_partner and not m.aboard:
		var target_pt := _sample_trail_behind(1.32, m.person + Vector2(1.32, 0.14))
		var to_t := target_pt - partner_pos
		var dist := to_t.length()
		if partner_moving:
			if dist < 0.07:
				partner_moving = false
		elif dist > 0.20:
			partner_moving = true

		var cal_moving := m.walking.length_squared() > 0.04
		if partner_moving:
			if m.running and cal_moving:
				partner_running = true
			elif dist > 1.25:
				partner_running = true
			elif (not m.running or not cal_moving) and dist < 0.50:
				partner_running = false
			var base_spd := Travel.RUN_SPEED if partner_running else Travel.FOOT_SPEED
			var catchup := clampf((dist - 0.30) * 2.0, 0.0, 1.35) if partner_running else clampf((dist - 0.25) * 1.4, 0.0, 0.65)
			var step_v := to_t.normalized() * minf(dist, (base_spd + catchup) * dt)
			partner_pos += step_v
			partner_vel = step_v / maxf(dt, 0.001)
		else:
			partner_running = false
	else:
		partner_pos = m.car + Vector2(-1.2, 0.2)
		partner_moving = false
		partner_running = false
	return partner_vel


func sync(m: Travel, dt: float, px: float):
	if active_map != m.person_map:
		set_active_map(m.person_map)
	elapsed += dt
	pump.rotation.z = -elapsed * .84 + .24 * sin(elapsed * 1.16)
	if m.person_map == "greystone":
		GreystoneQuarters.tick_ambient(ambient_cast, turbine_rotor, elapsed)
	var car_here := m.car_map == m.person_map
	truck.visible = car_here
	truck.position = Vector3(m.car.x, 0, m.car.y)
	truck.rotation.y = m.angle
	if car_here:
		truck.roll(m.speed * dt / Travel.BODY_SCALE, elapsed, m.speed)
	# Folded 38-deg billboard feet pin directly to the street (no camera-Z pull needed!).
	walker.position = Vector3(m.person.x, 0.015, m.person.y)
	walker.visible = not m.aboard
	walker.tick(m.walking, dt, m.running)
	if walker.just_skidded and not m.aboard:
		_spawn_boot_dust(Vector3(m.person.x + walker.just_skid_dir * 0.18, 0.04, m.person.y + 0.04), 3, Vector3(walker.just_skid_dir * 1.1, 0.25, 0.06))
	elif walker.just_stepped and not m.aboard:
		var sx := -signf(m.walking.x)
		_spawn_boot_dust(Vector3(m.person.x + sx * 0.16, 0.04, m.person.y + 0.04), 2, Vector3(sx * 0.85, 0.22, 0.05))

	var partner_vel := step_partner_follow(m, dt)
	partner.visible = show_partner and not m.aboard
	partner.position = Vector3(partner_pos.x, 0.015, partner_pos.y)
	partner.tick(partner_vel, dt, partner_running)
	if partner.just_skidded and show_partner and not m.aboard:
		_spawn_boot_dust(Vector3(partner_pos.x + partner.just_skid_dir * 0.16, 0.04, partner_pos.y + 0.04), 3, Vector3(partner.just_skid_dir * 1.05, 0.24, 0.06))
	_update_boot_puffs(dt)

	# Smooth camera zoom: cozy 14.2–15.6 indoors, crisp 24.8 on foot, 30.0 driving, 19.5 in dialogue!
	var is_indoor := WorldMap.is_interior(m.person_map)
	var indoor_size := 15.8 if m.person_map == "bunkhouse" else 14.2
	var want_cam := indoor_size if is_indoor else (30.0 if m.aboard else (19.5 if in_dialogue else 24.8))
	cam.size = lerpf(cam.size, want_cam, 1.0 - exp(-6.0 * maxf(dt, 0.001)))
	if post_mat:
		post_mat.set_shader_parameter("age", elapsed)
		post_mat.set_shader_parameter("cal_boots", Vector2(90.0, 90.0) if m.aboard else m.person)
		post_mat.set_shader_parameter("partner_boots", partner_pos if (show_partner and not m.aboard) else Vector2(90.0, 90.0))

	var car_on_map := m.car_map == m.person_map
	plants.set_shader_parameter("walker", m.person if (m.person_map == "greystone" and not m.aboard) else Vector2(99, 99))
	plants.set_shader_parameter("truck", m.car if m.car_map == "greystone" else Vector2(99, 99))
	plants.set_shader_parameter("angle", m.angle)
	var active_road: ShaderMaterial = map_roads.get(m.person_map, null)
	if active_road != null:
		active_road.set_shader_parameter("car", Vector3(m.car.x, m.car.y, m.angle) if car_on_map else Vector3(99.0, 99.0, 0.0))
		active_road.set_shader_parameter("feet", m.car if (m.aboard and car_on_map) else Vector2(99.0, 99.0))
		active_road.set_shader_parameter("clock", elapsed)
	plants.set_shader_parameter("clock", elapsed)
	if car_on_map:
		tracks(m, dt)
	var subject := m.car if m.aboard else m.person
	var span := m.forward() * Travel.AXLE if m.aboard else Vector2.ZERO
	for surface in cover:
		surface.set_shader_parameter("sight", Vector4(subject.x, subject.y, span.x, span.y))
		surface.set_shader_parameter("up_axis", cam.basis.y)
	var target := m.car + m.motion * .13 if m.aboard else m.person
	var overlook := 0.0
	if is_indoor:
		var lim_x := 1.6 if m.person_map == "bunkhouse" else 1.2
		target = Vector2(clampf(target.x * 0.25, -lim_x, lim_x), clampf(target.y * 0.25 - 0.55, -1.2, 0.6))
		overlook = 0.0
	elif m.person_map == "west_depot":
		target.x = clampf(target.x, -9.5, 8.5)
		target.y = clampf(target.y - 2.6, -5.2, 7.2)
		overlook = 1.45 * (1. - smoothstep(-3.0, 6.0, view.y))
	else:
		target.x = signf(target.x) * maxf(0., absf(target.x) - 3.3)
		target.y = clampf(target.y - 3.55, -2.6, 20.4)
		overlook = 1.88 * (1. - smoothstep(0., 8., view.y))
	# Make room for the conversation without hiding the speakers behind the text.
	framing = move_toward(framing, 1. if in_dialogue else 0., dt * 5.)
	target.y = lerpf(target.y, subject.y + .7, smoothstep(0., 1., framing))
	view = view.lerp(target, 1. - exp(-7.5 * dt))
	# Snap only the projected camera. Physics stays continuous.
	var focus := Vector3(0, 0.95 if is_indoor else 1.56, 0) + cam.basis.y * snappedf(overlook, 1. / px)
	cam.position = (
		focus
		+ cam.basis.z * 36.
		+ Vector3.RIGHT * snappedf(view.x, 1. / px)
		+ cam.basis.y * snappedf(view.y * cam.basis.y.z, 1. / px)
	)
	if post_mat:
		var focus_xz := m.car if m.aboard else m.person
		var focus_pt := Vector3(focus_xz.x, 1.15, focus_xz.y)
		var f_dist := maxf(18.0, (focus_pt - cam.position).dot(-cam.basis.z))
		post_mat.set_shader_parameter("focus_dist", f_dist)
	if not is_indoor:
		horizon.follow(view.x, view.y, px, elapsed)
