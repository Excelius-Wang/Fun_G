extends "signs.gd"
## The journal, the pack and the menu. Conversations are drawn by voices.gd, this file decides what is said and chosen.
## All text is resolved at draw time so a language change also updates an
## open conversation or journal. Screen coordinates are in the 1280x720 canvas.
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const MENU := ["menu.continue", "menu.save", "menu.load", "menu.language", "menu.fight", "menu.new", "menu.quit"]
const HOTKEY := {"menu.save": "K", "menu.load": "L", "menu.language": "I"}

var order: Order
var cargo: Cargo
var cargo_container := {}
var cargo_near_truck := false
var mode := ""
var who := ""
var page := {}
var index := 0
var talk_replied := false
var active := true
var toast := ""
var remaining := 0.
var toast_t := 9.0
var open_t := 1.0                  # a page just opened comes in with a little swing

var typed_chars := 0.0
var last_locale := ""
var voices := preload("res://interface/voices.gd").new()


func _ready():
	super()
	voices.book = self
	add_child(voices)


func _process(dt: float):
	var d := minf(dt, 0.05)
	clock += d
	toast_t += d
	open_t = minf(1.0, open_t + d / .22)
	if mode != "talk":
		return
	var locale := TranslationServer.get_locale()
	if locale != last_locale:
		last_locale = locale
		if not page.is_empty():
			typed_chars = float(tr(page.words).length())

	var full_text := tr(page.words) if not page.is_empty() else ""
	var total_len := full_text.length()
	if typed_chars < float(total_len):
		var cps := 38.0 if locale.begins_with("zh") else 70.0
		typed_chars = minf(float(total_len), typed_chars + d * cps)


func tell(key: String):
	if remaining <= 0:
		toast_t = 0.
	toast = key
	remaining = 2.5


func open(kind: String):
	index = 0
	if mode != kind:
		open_t = 0.
	mode = kind
	who = ""
	page = {}


## Words are still being written.
func typing() -> bool:
	return mode == "talk" and not page.is_empty() and typed_chars < tr(page.words).length()


func talk(job: String):
	open("talk")
	who = job
	talk_replied = false
	page = order.page(job)
	typed_chars = 0.0
	last_locale = TranslationServer.get_locale()
	voices.begin(job)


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
				"item": item_id,
				"at": "box",
				"label": tr("cargo.take").format({
					"item": tr(meta.name_key),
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
				"item": item_id,
				"at": "pack",
				"label": tr("cargo.put").format({
					"item": tr(meta.name_key),
					"box": tr(cargo_container.label_key),
				}),
			})
		if cargo_near_truck:
			rows.append({
				"action": "load:" + item_id,
				"item": item_id,
				"at": "pack",
				"label": tr("cargo.load").format({
					"item": tr(meta.name_key),
				}),
			})
	if cargo_near_truck:
		var truck_items := cargo.items_at(Cargo.TRUCK)
		for item_id in truck_items:
			var meta: Dictionary = Cargo.ITEMS[item_id]
			rows.append({
				"action": "unload:" + item_id,
				"item": item_id,
				"at": "truck",
				"label": tr("cargo.unload").format({
					"item": tr(meta.name_key),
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
	if typing():   # the first press only finishes the sentence
		typed_chars = tr(page.words).length()
		return ""
	if key in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT, KEY_W, KEY_UP, KEY_A, KEY_LEFT]:
		index = posmod(index + (1 if key in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT] else -1), rows.size())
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
	var given := index
	var reaction := order.choose(who, action)
	if reaction.is_empty():
		open("")
		return ""
	talk_replied = true
	page = order.line(reaction, [["leave", "hud.reply"]])
	index = 0
	typed_chars = 0.0
	voices.answered(given)
	return "save"


func veil():
	on()
	draw_rect(Rect2(0, 0, WIDE, HIGH), Color(.05, .035, .09, .62 * open_t))


## A page comes up from a little below.
func rise(at: Vector2):
	on(at * P + Vector2(0, (1. - out(open_t)) * 46.))


func journal():
	rise(Vector2((WIDE - 540) / 2., 26))
	piece("journal", Vector2.ZERO)
	_page(24., tr("journal.pump"), "sketch_motor", tr(order.task()), tr(order.entry()), order.pump == "handed")
	_page(288., tr("journal.supper"), "sketch_bowls", "", tr(order.errand() if order.supper != "none" else "journal.empty"), order.supper in ["lamp", "delivered"])
	below(tr("journal.return"), 352.)


## Writing sits on the ruled lines of the book.
func _page(x: float, title: String, drawing: String, task: String, words: String, done: bool):
	plate(title, Vector2(x, 17))
	piece(drawing, Vector2(x + 48, 38))
	var used := 0
	if not task.is_empty():
		used = flow(task, Vector2(x, 104), 228., RED, 2)
	flow(words, Vector2(x, 104 + LINE * used), 228., INK, 8 - used)
	if done:
		var word := tr("journal.done")
		var across := ceilf(length(word)) + 17.
		box("stamp", Vector2(x + 222 - across, 258), Vector2(across, 26))
		write(word, Vector2(x + 222 - across + 9, 265), Color("a83022"))


## Keys for an open page, in the middle under it.
func below(text: String, y: float):
	var parts := text.split("     ", false)
	var across := -12.
	for p in parts:
		across += chip_length(p) + 12.
	on()
	var x := floorf((WIDE - across) / 2.)
	overflow = overflow or x < 6.
	for p in parts:
		x += chip(p, Vector2(x, y), CREAM, true) + 12.


## Where the chosen thing would go, and whether it still fits there: ["pack", true].
func going(row: Dictionary) -> Array:
	var op := String(row.action).get_slice(":", 0)
	if op not in ["take", "unload", "load"]:
		return ["", true]
	return ["truck" if op == "load" else "pack", cargo.can_fit(Cargo.TRUCK if op == "load" else Cargo.PACK, row.item, 1).is_empty()]


func cargo_panel():
	var rows := _cargo_rows()
	var row: Dictionary = rows[clampi(index, 0, rows.size() - 1)]
	var here := not cargo_container.is_empty()
	var pack_y := 96. if here else 22.
	var pocketed := cargo.items_at(Cargo.PACK).keys().filter(func(id): return Cargo.ITEMS[id].slots == 0)
	var tall := maxf(pack_y + 72. + (36. if not pocketed.is_empty() else 0.), 138. if cargo_near_truck else 172.) + 48.
	rise(Vector2((WIDE - 408) / 2., floorf((HIGH - 40 - tall) / 2.) + 8.))
	box("pad", Vector2.ZERO, Vector2(408, tall))
	if here:
		var loc := Cargo.container_loc(String(cargo_container.id))
		_shelf(tr(cargo_container.label_key), Vector2(24, 22), 4, 4, loc, "box", row)
		if cargo.items_at(loc).is_empty():
			var none := tr("cargo.empty_box")
			outlined(none, Vector2(24 + floorf((166. - length(none)) / 2.), 58))
	_shelf(tr("cargo.pack"), Vector2(24, pack_y), Cargo.TRIAL_PACK_SLOTS, 4, Cargo.PACK, "pack", row, Cargo.TRIAL_PACK_MAX_WEIGHT)
	for i in pocketed.size():
		piece("icon_" + pocketed[i], Vector2(28 + i * 42, pack_y + 75))
	_shelf(tr("cargo.truck"), Vector2(258, 22), Cargo.TRIAL_TRUCK_SLOTS, 3, Cargo.TRUCK, "truck", row, Cargo.TRIAL_TRUCK_MAX_WEIGHT, cargo_near_truck)
	var says := String(row.label)
	var heft := ""
	if row.has("item"):
		var meta: Dictionary = Cargo.ITEMS[row.item]
		heft = tr("cargo.heft").format({"w": meta.weight, "s": meta.slots})
	var across := maxf(ceilf(length(says)) + 14., 48.)
	var x := floorf((408. - across - (length(heft) + 8. if heft != "" else 0.) + 15.) / 2.)
	overflow = overflow or x < 22.
	var fits: bool = going(row)[1]
	if fits:
		lamp(Vector2(x - 15, tall - 33), .16)
	else:      # it will not go in: the lamp is out
		piece("lamp_small", Vector2(x - 15, tall - 33), Color(.42, .38, .42))
	box("ask_lit", Vector2(x, tall - 35), Vector2(across, 18), Color.WHITE if fits else Color(.72, .66, .68))
	write(says, Vector2(x + 7, tall - 32), CREAM if fits else Color("a08f86"))
	write(heft, Vector2(x + across + 8, tall - 32), FADED)
	below(tr("cargo.controls"), HIGH - 27)


## A row of pockets with what is in them, its name and how heavy it is.
func _shelf(title: String, at: Vector2, cells: int, across: int, loc: String, side: String, chosen: Dictionary, most := 0, open_now := true):
	const STEP := 42
	var tone := Color.WHITE if open_now else Color(.62, .58, .60)
	var end := at.x + across * STEP - 2.
	var named := plate(title, at, Color.WHITE, CREAM if open_now else Color("a08f86"))
	var top := at.y + 22.
	if most > 0:
		top += 8.
		var load_now := cargo.weight_of(loc)
		# What the chosen thing would add is shown before it is moved
		var plan := going(chosen)
		var then := load_now + (int(Cargo.ITEMS[chosen.item].weight) if plan[0] == side else 0)
		var says := tr("cargo.load_now").format({"w": then, "mw": most})
		write(says, Vector2(end - ceilf(length(says)), at.y + 4), RED if then > most else (INK if open_now else FADED), end - at.x - named)
		draw_rect(Rect2(at.x, at.y + 21, end - at.x, 5), NIGHT)
		draw_rect(Rect2(at.x + 1, at.y + 22, roundf((end - at.x - 2.) * minf(1., float(load_now) / most)), 3), (Color("d6964e") if load_now < most * .8 else Color("cf5b32")) if open_now else FADED)
		if then > load_now:
			var full := (end - at.x - 2.) / most
			draw_rect(Rect2(at.x + 1 + roundf(load_now * full), at.y + 22, roundf((minf(then, most) - load_now) * full), 3), Color("cf4a30") if then > most else Color("f6dfa0"))
		if not open_now:
			flow(tr("cargo.truck_far"), Vector2(at.x, top + ceilf(float(cells) / across) * STEP + 3.), end - at.x, RED, 2)
	for i in cells:
		piece("cell", Vector2(at.x + (i % across) * STEP, top + floorf(float(i) / across) * STEP), tone)
	var n := 0
	for item_id in cargo.items_at(loc):
		var takes := int(Cargo.ITEMS[item_id].slots)
		if takes == 0 and side == "pack":
			continue
		for copy in cargo.count_at(loc, item_id):
			var needs := maxi(takes, 1)
			if n % across + needs > across:   # two pockets side by side, never round the corner
				n += across - n % across
			var spot := Vector2(at.x + (n % across) * STEP, top + floorf(float(n) / across) * STEP)
			if needs > 1:
				box("cell", spot, Vector2(needs * STEP - 2, 40), tone)
			if copy == 0 and chosen.get("item", "") == item_id and chosen.get("at", "") == side:
				box("cell_lit", spot, Vector2(needs * STEP - 2, 40), tone)
				shine(spot + Vector2(needs * STEP / 2. - 1., 20), 90. + 30. * needs, .3)
			piece("icon_" + item_id, spot + Vector2(floorf((needs * STEP - 2. - pic("icon_" + item_id).get_width()) / 2.), 4), tone)
			n += needs


func menu():
	var rows := options()
	var hint := "menu.confirm" if mode == "reset" else "menu.auto"
	if mode == "unsaved":
		hint = toast
	var foot := 32. + rows.size() * 21.
	var paper := Vector2(244, foot + LINE * lines(tr(hint), 200.).get_line_count() + 18.)
	on(Vector2((WIDE - paper.x) / 2., floorf((HIGH - 50. - paper.y) / 2.) + 6.) * P - Vector2(0, (1. - out_back(open_t)) * 220.))
	box("pad", Vector2.ZERO, paper)
	var title := tr("menu.title")
	plate(title, Vector2(floorf((paper.x - length(title) - 12.) / 2.), -9))
	for i in rows.size():
		var y := 22. + i * 21.
		if i == index:
			lamp(Vector2(20, y + 1.), .16)
			box("ask_lit", Vector2(36, y), Vector2(paper.x - 54., 18))
		write(tr(rows[i]), Vector2(44, y + 3.), CREAM if i == index else INK, 150.)
		if HOTKEY.has(rows[i]):
			chip(HOTKEY[rows[i]] + "  ", Vector2(paper.x - 38., y))
	flow(tr(hint), Vector2(22, foot), 200., FADED, 3)
	below(tr("hud.move") + "     " + tr("hud.cargo") + "     " + tr("hud.tools"), HIGH - 50)
	below(tr("menu.controls"), HIGH - 27)


func _draw():
	wipe()
	if mode != "" and mode != "talk":
		veil()
		if mode == "journal":
			journal()
		elif mode == "cargo":
			cargo_panel()
		else:
			menu()
	if (
		remaining > 0
		and (active or mode != "")
		and (mode != "talk" or toast in ["save.error", "save.incompatible", "save.damaged"])
	):
		var caption := tr(toast)
		var across := ceilf(length(caption)) + 12.
		on(Vector2(floorf((WIDE - across) / 2.) * P, 22. - (1. - out_back(toast_t / .3)) * 70. - out(1. - remaining / .25) * 70. * float(remaining < .25)))
		plate(caption, Vector2.ZERO)
