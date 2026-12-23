extends Control
## All text is resolved at draw time so a language change also updates an
## open conversation or journal. Screen coordinates are in the 1280x720 canvas.
## Dialogue portraits follow Scheme P-2: crisp static v4 HD busts with smooth
## slide-in, speaker spotlight, 0.18s expression crossfade & snappy typewriter text.
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const BUST_SHADER := preload("res://shaders/live_bust.gdshader")
const GOLD := Color("ffcb77")
const PAPER := Color("fff0d0")
const INK := Color("161926")
const PALE := Color("a6d2c6")
const STRIPE := Color("c17b43")
const MENU := ["menu.continue", "menu.save", "menu.load", "menu.language", "menu.new", "menu.quit"]
const CAL_BASE_POS := Vector2(10.0, 210.0)
const NPC_BASE_POS := Vector2(952.0, 210.0)
const BUST_SIZE := Vector2(290.0, 316.0)

var font: Font
var order: Order
var cargo: Cargo
var cargo_container := {}
var cargo_near_truck := false
var mode := ""
var who := ""
var page := {}
var index := 0
var portrait: Texture2D
var talk_replied := false
var pin := Vector2.ZERO
var direction := ""
var active := true
var near := false
var toast := ""
var remaining := 0.
var overflow := false

var cal_pack := {}
var npc_packs := {}
var npc_thumb_crop := {
	"garage": Rect2(145, 26, 370, 458),
	"stall": Rect2(145, 52, 370, 458),
	"station": Rect2(145, 26, 370, 458),
}
var cal_view: TextureRect
var npc_view: TextureRect
var cal_mat: ShaderMaterial
var npc_mat: ShaderMaterial

var enter_t := 1.0
var crossfade_t := 1.0
var nod_t := 1.0
var nod_amp := 0.0
var typed_chars := 0.0
var last_locale := ""


func _make_bust_rect(base_pos: Vector2, rim_side: float) -> Dictionary:
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = base_pos
	rect.size = BUST_SIZE
	rect.show_behind_parent = true
	rect.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = BUST_SHADER
	mat.set_shader_parameter("rim_side", rim_side)
	rect.material = mat
	add_child(rect)
	return {"rect": rect, "mat": mat}


func _load_pack(cid: String, f_base: String, f_alt: String) -> Dictionary:
	var root_p := "res://assets/actors/" + cid + "/busts/"
	return {
		"base": load(root_p + f_base),
		"alt": load(root_p + f_alt),
	}


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cal_pack = _load_pack("cal", "cal_bust_neutral.png", "cal_bust_happy.png")
	npc_packs = {
		"garage": _load_pack("mack", "mack_bust_focused_nod.png", "mack_bust_hearty_laugh.png"),
		"stall": _load_pack("nora", "nora_bust_warm_smile.png", "nora_bust_cheerful_laugh.png"),
		"station": _load_pack("finn", "finn_bust_steady_talk.png", "finn_bust_relieved_smile.png"),
	}
	var c_ui := _make_bust_rect(CAL_BASE_POS, 1.0)
	cal_view = c_ui["rect"]
	cal_mat = c_ui["mat"]
	var n_ui := _make_bust_rect(NPC_BASE_POS, -1.0)
	npc_view = n_ui["rect"]
	npc_mat = n_ui["mat"]


func _bind_pack(view: TextureRect, mat: ShaderMaterial, pack: Dictionary, use_alt: bool, snap_fade: bool):
	if pack.is_empty() or pack.get("base") == null:
		view.visible = false
		return
	var next_tex: Texture2D = pack["alt"] if (use_alt and pack.get("alt") != null) else pack["base"]
	var prev_tex: Texture2D = next_tex if (snap_fade or view.texture == null) else view.texture
	view.texture = next_tex
	mat.set_shader_parameter("prev_tex", prev_tex)
	view.visible = true


func _process(dt: float):
	var d := minf(dt, 0.05)
	if mode != "talk":
		if cal_view:
			cal_view.visible = false
		if npc_view:
			npc_view.visible = false
		return

	var locale := TranslationServer.get_locale()
	if locale != last_locale:
		last_locale = locale
		if not page.is_empty():
			typed_chars = float(tr(page.words).length())

	enter_t = minf(1.0, enter_t + d / 0.20)
	crossfade_t = minf(1.0, crossfade_t + d / 0.18)
	nod_t = minf(1.0, nod_t + d / 0.30)
	var ease_in := 1.0 - pow(1.0 - enter_t, 3.0)
	var spring_y := sin(nod_t * PI * 2.0) * exp(-nod_t * 5.8) * nod_amp

	var full_text := tr(page.words) if not page.is_empty() else ""
	var total_len := full_text.length()
	if typed_chars < float(total_len):
		var cps := 38.0 if locale.begins_with("zh") else 70.0
		typed_chars = minf(float(total_len), typed_chars + d * cps)

	if cal_view and cal_view.visible:
		cal_view.position = CAL_BASE_POS + Vector2(-(1.0 - ease_in) * 22.0, spring_y * 0.35)
		cal_mat.set_shader_parameter("crossfade", crossfade_t)
		cal_mat.set_shader_parameter("is_speaker", 0.12 if not talk_replied else 0.55)
		cal_mat.set_shader_parameter("enter_alpha", ease_in)

	if npc_view and npc_view.visible:
		npc_view.position = NPC_BASE_POS + Vector2((1.0 - ease_in) * 22.0, spring_y)
		npc_mat.set_shader_parameter("crossfade", crossfade_t)
		npc_mat.set_shader_parameter("is_speaker", 1.0)
		npc_mat.set_shader_parameter("enter_alpha", ease_in)


func tell(key: String):
	toast = key
	remaining = 2.5


func open(kind: String):
	index = 0
	mode = kind
	who = ""
	page = {}
	if kind != "talk":
		if cal_view:
			cal_view.visible = false
		if npc_view:
			npc_view.visible = false


func talk(job: String, avatar: Texture2D):
	open("talk")
	who = job
	talk_replied = false
	page = order.page(job)
	portrait = avatar
	enter_t = 0.0
	crossfade_t = 1.0
	nod_t = 1.0
	nod_amp = 0.0
	typed_chars = 0.0
	last_locale = TranslationServer.get_locale()
	_bind_pack(cal_view, cal_mat, cal_pack, false, true)
	_bind_pack(npc_view, npc_mat, npc_packs.get(job, {}), false, true)


func open_cargo(container: Dictionary, near_truck: bool):
	open("cargo")
	cargo_container = container
	cargo_near_truck = near_truck


func _cargo_rows() -> Array:
	var rows: Array = []
	if cargo == null:
		return rows
	var has_box := not cargo_container.is_empty()
	if has_box:
		var cid := String(cargo_container.id)
		var loc := Cargo.container_loc(cid)
		var box_items := cargo.items_at(loc)
		for item_id in box_items:
			var meta: Dictionary = Cargo.ITEMS[item_id]
			rows.append({
				"action": "take:" + item_id,
				"label": tr("cargo.take").format({
					"item": tr(meta.name_key),
					"w": meta.weight,
					"s": meta.slots,
				}),
			})
	var pack_items := cargo.items_at(Cargo.PACK)
	for item_id in pack_items:
		var meta: Dictionary = Cargo.ITEMS[item_id]
		if meta.category == "quest":
			continue
		if has_box:
			rows.append({
				"action": "put:" + item_id,
				"label": tr("cargo.put").format({
					"item": tr(meta.name_key),
					"w": meta.weight,
					"box": tr(cargo_container.label_key),
				}),
			})
		if cargo_near_truck:
			rows.append({
				"action": "load:" + item_id,
				"label": tr("cargo.load").format({
					"item": tr(meta.name_key),
					"w": meta.weight,
					"s": meta.slots,
				}),
			})
	if cargo_near_truck:
		var truck_items := cargo.items_at(Cargo.TRUCK)
		for item_id in truck_items:
			var meta: Dictionary = Cargo.ITEMS[item_id]
			rows.append({
				"action": "unload:" + item_id,
				"label": tr("cargo.unload").format({
					"item": tr(meta.name_key),
					"w": meta.weight,
				}),
			})
	rows.append({"action": "close", "label": tr("cargo.close")})
	return rows


func options() -> Array:
	match mode:
		"menu":
			return MENU
		"reset":
			return ["menu.cancel", "menu.reset"]
		"unsaved":
			return ["menu.cancel", "menu.force"]
		"talk":
			return page.choices
		"cargo":
			return _cargo_rows()
	return []


func step(key: Key) -> String:
	if key == KEY_ESCAPE or (mode == "journal" and key == KEY_J) or (mode == "cargo" and key == KEY_B):
		open("")
		return ""
	var rows := options()
	if rows.is_empty():
		return ""
	if key in [KEY_S, KEY_DOWN, KEY_W, KEY_UP]:
		index = posmod(index + (1 if key in [KEY_S, KEY_DOWN] else -1), rows.size())
		return ""
	if key >= KEY_1 and key < KEY_1 + rows.size():
		index = key - KEY_1
	elif key not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return ""
	if mode == "cargo":
		return _run_cargo_action(String(rows[index].action))
	return answer(rows[index][0]) if mode == "talk" else rows[index]


func _run_cargo_action(act: String) -> String:
	if act == "close" or cargo == null:
		open("")
		return ""
	var parts := act.split(":", true, 1)
	if parts.size() != 2:
		return ""
	var op := parts[0]
	var item_id := parts[1]
	var res := {"ok": false, "error": ""}
	match op:
		"take":
			res = cargo.transfer(item_id, Cargo.container_loc(String(cargo_container.id)), Cargo.PACK)
		"put":
			res = cargo.transfer(item_id, Cargo.PACK, Cargo.container_loc(String(cargo_container.id)))
		"load":
			res = cargo.transfer(item_id, Cargo.PACK, Cargo.TRUCK)
		"unload":
			res = cargo.transfer(item_id, Cargo.TRUCK, Cargo.PACK)
	if res.ok:
		var next_rows := _cargo_rows()
		index = clampi(index, 0, maxi(0, next_rows.size() - 1))
		tell("cargo.moved")
		return "cargo.changed"
	tell(String(res.error))
	return ""


func answer(action: String) -> String:
	if action == "hand" and not cargo.give("pump_motor"):
		open("")
		return ""
	var reaction := order.choose(who, action)
	if reaction.is_empty():
		open("")
		return ""
	talk_replied = true
	page = order.line(reaction, [["leave", "hud.reply"]])
	index = 0
	crossfade_t = 0.0
	nod_t = 0.0
	nod_amp = 5.5
	typed_chars = 0.0
	_bind_pack(cal_view, cal_mat, cal_pack, true, false)
	_bind_pack(npc_view, npc_mat, npc_packs.get(who, {}), true, false)
	return "save"


func board(x: float, y: float, w: float, h: float):
	var rect := Rect2(x, y, w, h)
	draw_rect(Rect2(x + 4, y + 6, w, h), Color("141322aa"))
	draw_rect(rect, Color("191c29fa"))
	draw_rect(rect.grow(-4), Color("7e5941"), false, 1)
	draw_rect(Rect2(x + 8, y + 3, 54, 3), GOLD)
	draw_rect(Rect2(x + w - 62, y + h - 6, 54, 3), STRIPE)


func write_line(value: String, x: float, y: float, pt: int, color: Color, span: float):
	var text_size := pt
	while (
		text_size > 14
		and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > span
	):
		text_size -= 1
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > span:
		overflow = true
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)


func paragraph(key: String, x: int, y: int, w: int, h: int, pt: int, limit_chars := -1):
	var words := tr(key)
	while pt > 16 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, pt).y > h:
		pt -= 1
	if font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, pt).y > h:
		overflow = true
	var shown := words if (limit_chars < 0 or limit_chars >= words.length()) else words.substr(0, limit_chars)
	draw_multiline_string(font, Vector2(x, y), shown, HORIZONTAL_ALIGNMENT_LEFT, w, pt, -1, PAPER)


func draw_row(x: int, y: int, w: int, i: int, key: String):
	var chosen := i == index
	draw_rect(Rect2(x, y, w, 36), GOLD if chosen else Color("303142"))
	write_line(str(i + 1), x + 12, y + 25, 17, INK if chosen else PALE, 22)
	write_line(tr(key), x + 42, y + 25, 18, INK if chosen else PAPER, w - 53)


func conversation():
	board(60, 502, 1160, 198)
	draw_rect(Rect2(84, 532, 104, 130), Color("39414a"))
	draw_rect(Rect2(84, 630, 104, 32), Color("504041"))
	var pack: Dictionary = npc_packs.get(who, {})
	var nb: Texture2D = null
	if not pack.is_empty():
		nb = pack["alt"] if (talk_replied and pack.get("alt") != null) else pack.get("base")
	if nb != null:
		var crop: Rect2 = npc_thumb_crop.get(who, Rect2(145, 36, 370, 458))
		draw_texture_rect_region(nb, Rect2(85, 534, 102, 126), crop)
	else:
		draw_texture_rect_region(portrait, Rect2(85, 534, 102, 126), Rect2(15, 3, 34, 42))
	draw_rect(Rect2(84, 532, 104, 130), STRIPE, false, 2)
	var identity: Array = Order.PEOPLE[who]
	write_line(tr(identity[0]), 215, 551, 25, GOLD, 145)
	write_line(tr(identity[1]), 370, 550, 17, PALE, 320)
	paragraph(page.words, 215, 593, 545, 96, 20, int(typed_chars))
	draw_rect(Rect2(772, 524, 1, 148), Color("635049"))
	for i in page.choices.size():
		draw_row(792, 521 + i * 42, 404, i, page.choices[i][1])
	write_line(tr("hud.controls"), 794, 678, 16, PALE, 408)


func journal():
	board(260, 128, 760, 464)
	write_line(tr("journal.title"), 300, 193, 32, GOLD, 640)
	draw_rect(Rect2(301, 215, 671, 2), STRIPE)
	write_line(tr("journal.pump"), 302, 262, 21, PALE, 200)
	write_line(tr(order.task()), 506, 262, 19, GOLD, 468)
	paragraph(order.entry(), 302, 304, 663, 93, 19)
	write_line(tr("journal.supper"), 302, 418, 21, PALE, 290)
	write_line(
		tr(order.errand() if order.supper != "none" else "journal.empty"), 302, 460, 20, PAPER, 660
	)
	write_line(tr("journal.return"), 302, 557, 17, PALE, 638)


func draw_row_text(x: int, y: int, w: int, i: int, text_val: String):
	var chosen := i == index
	draw_rect(Rect2(x, y, w, 36), GOLD if chosen else Color("303142"))
	write_line(str(i + 1), x + 12, y + 25, 17, INK if chosen else PALE, 22)
	write_line(text_val, x + 42, y + 25, 18, INK if chosen else PAPER, w - 53)


func cargo_panel():
	board(220, 96, 840, 528)
	var heading := tr(cargo_container.label_key) if not cargo_container.is_empty() else tr("cargo.title")
	write_line(heading, 260, 152, 28, GOLD, 760)
	draw_rect(Rect2(260, 172, 760, 2), STRIPE)
	var pack_line := tr("cargo.pack_summary").format({
		"s": cargo.slots_of(Cargo.PACK),
		"ms": Cargo.TRIAL_PACK_SLOTS,
		"w": cargo.weight_of(Cargo.PACK),
		"mw": Cargo.TRIAL_PACK_MAX_WEIGHT,
	})
	var truck_line := (
		tr("cargo.truck_summary").format({
			"s": cargo.slots_of(Cargo.TRUCK),
			"ms": Cargo.TRIAL_TRUCK_SLOTS,
			"w": cargo.weight_of(Cargo.TRUCK),
			"mw": Cargo.TRIAL_TRUCK_MAX_WEIGHT,
		})
		if cargo_near_truck
		else tr("cargo.truck_far")
	)
	write_line(pack_line, 260, 210, 18, PAPER, 370)
	write_line(truck_line, 645, 210, 18, PALE if cargo_near_truck else Color("d88b62"), 375)
	var rows := _cargo_rows()
	var y0 := 238
	if not cargo_container.is_empty() and cargo.items_at(Cargo.container_loc(String(cargo_container.id))).is_empty():
		write_line(tr("cargo.empty_box"), 260, y0 + 20, 18, PALE, 760)
		y0 += 36
	var shown := mini(rows.size(), 7)
	for i in shown:
		draw_row_text(260, y0 + i * 42, 760, i, String(rows[i].label))
	write_line(tr("cargo.controls"), 260, 598, 16, PALE, 760)


func menu():
	board(367, 114, 546, 492)
	write_line(tr("menu.title"), 406, 170, 26, GOLD, 475)
	var rows := options()
	for i in rows.size():
		draw_row(404, 212 + i * 45, 471, i, rows[i])
	var hint := "menu.confirm" if mode == "reset" else "menu.auto"
	if mode == "unsaved":
		hint = toast
	paragraph(hint, 406, 514, 465, 52, 17)
	write_line(tr("menu.controls"), 406, 577, 16, PALE, 470)


func _draw():
	if mode == "talk":
		conversation()
	elif mode != "":
		draw_rect(Rect2(0, 0, 1280, 720), Color("100f1c80"))
		if mode == "journal":
			journal()
		elif mode == "cargo":
			cargo_panel()
		else:
			menu()
	elif active:
		var goal := order.target()
		if goal != "":
			var title := (
				order.task() if goal != "stall" and order.supper != "carrying" else order.errand()
			)
			# An errand that can wait stands below the thing to do
			if order.supper == "message" and goal != "stall":
				var aside := tr(order.errand())
				var wide := minf(543, font.get_string_size(aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 36)
				draw_rect(Rect2(1256 - wide, 64, wide, 30), Color("171924c8"))
				write_line(aside, 1274 - wide, 85, 15, PALE, wide - 24)
			var caption := direction + "  " + tr(title)
			var span := minf(
				543, font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 42
			)
			draw_rect(Rect2(1256 - span, 24, span, 38), Color("171924e8"))
			draw_rect(Rect2(1252, 24, 4, 38), GOLD)
			write_line(caption, 1274 - span, 50, 17, GOLD, span - 28)
			if pin.x > 10 and pin.x < 1270 and pin.y > 80 and pin.y < 612:
				var ink := PALE if near else GOLD
				var diamond := PackedVector2Array(
					[
						pin + Vector2(-8, 0),
						pin + Vector2(0, -10),
						pin + Vector2(8, 0),
						pin + Vector2(0, 10)
					]
				)
				draw_colored_polygon(diamond, INK)
				draw_polyline(
					PackedVector2Array(
						[diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]
					),
					ink,
					2
				)
				draw_rect(Rect2(pin.x - 2, pin.y - 2, 4, 4), ink)
	if (
		remaining > 0
		and (active or mode != "")
		and (mode != "talk" or toast in ["save.error", "save.incompatible", "save.damaged"])
	):
		var caption := tr(toast)
		var span := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30
		draw_rect(Rect2(640 - span * .5, 78, span, 35), Color("1c2934f3"))
		write_line(caption, 655 - span * .5, 102, 17, PALE, span - 20)
