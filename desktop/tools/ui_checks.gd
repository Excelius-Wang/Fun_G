extends SceneTree
## Every page in every state and both languages: the words fit, the fonts have the characters, the first key press only finishes a sentence.
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const WorldMap = preload("res://world/world_map.gd")
const Signs = preload("res://interface/signs.gd")
var count := 0
var failures := 0
var book := preload("res://interface/fieldbook.gd").new()
var hud := preload("res://interface/hud.gd").new()


func _initialize():
	run()


func expect(ok: bool, label: String):
	count += 1
	if not ok:
		failures += 1
		print("FAIL ", TranslationServer.get_locale(), " ", label)


func fits(which: Control, label: String):
	which.queue_redraw()
	book.voices.here = 1.
	await process_frame
	await process_frame
	expect(not which.overflow and not (book.mode == "talk" and book.voices.overflow), label)


func run():
	root.add_child(book)
	root.add_child(hud)
	book.order = Order.new()
	book.cargo = Cargo.new()
	await process_frame
	for locale in ["zh_CN", "en"]:
		TranslationServer.set_locale(locale)
		letters(locale)
		await talks()
		await pages()
		await walking()
	typed()
	print("Interface checks: ", count, " failures: ", failures)
	quit(1 if failures else 0)


## The fonts are cut down to what the texts need.
func letters(locale: String):
	var missing := {}
	var face := Signs.letters()
	var all := TranslationServer.get_translation_object(locale)
	for words in all.get_translated_message_list():
		for c in words:
			if c.unicode_at(0) > 32 and not face.has_char(c.unicode_at(0)):
				missing[c] = true
	expect(missing.is_empty(), "characters missing: " + "".join(missing.keys()))


func talks():
	for pump in ["idle", "asked", "rubbing", "filed", "handed"]:
		for supper in ["none", "message", "lamp", "carrying", "delivered"]:
			if not book.order.restore({"pump": pump, "supper": supper}):
				continue
			for motor in ["none", "away", "here"]:
				book.order.motor = motor
				for who in Order.PEOPLE:
					book.talk(who)
					book.typed_chars = 999.
					await fits(book, "%s %s %s %s" % [who, pump, supper, motor])
					for choice in book.page.choices:
						if choice[0] != "leave":
							var after := Order.new()
							after.restore(book.order.snapshot())
							after.motor = motor
							book.page = after.line(after.choose(who, choice[0]), [["leave", "hud.reply"]])
							book.typed_chars = 999.
							await fits(book, "reply to " + choice[0])
							book.page = book.order.page(who)
				book.open("journal")
				await fits(book, "journal %s %s %s" % [pump, supper, motor])
	book.open("")


func pages():
	for kind in ["menu", "reset", "unsaved"]:
		book.toast = "save.error"
		book.open(kind)
		await fits(book, kind)
	for map_id in ["garage_room", "bunkhouse", "keeper_ruin", "west_depot"]:
		for box in WorldMap.for_id(map_id).containers:
			var loc := Cargo.container_loc(box.id)
			book.cargo = Cargo.new()
			book.open_cargo(box, true)
			for thing: String in [""] + book.cargo.items_at(loc).keys():
				if thing != "":
					book.cargo.transfer(thing, loc, Cargo.PACK)
				for i in book.options().size():
					book.index = i
					await fits(book, "%s after %s, row %d" % [box.id, thing, i])
	# The page says beforehand what the rules would answer
	for loaded in [false, true]:
		book.cargo = Cargo.new()
		if loaded:
			book.cargo.transfer("spare_belt", "container:garage_bench", Cargo.PACK)
		book.open_cargo({"id": "depot_motor_crate", "label_key": "container.depot_motor_crate"}, true)
		var foreseen: bool = book.going(book._cargo_rows()[0])[1]
		expect(foreseen == not loaded and foreseen == book.cargo.transfer("pump_motor", "container:depot_motor_crate", Cargo.PACK).ok, "the pack foresees the motor, belt inside: %s" % loaded)
	for item_id in Cargo.ITEMS:
		expect(ResourceLoader.exists("res://assets/ui/kit/icon_%s.png" % item_id), "picture of " + item_id)
	book.open("")


func walking():
	var order := Order.new()
	for map_id in ["greystone", "garage_yard", "garage_room", "bunkhouse", "keeper_ruin", "west_depot"]:
		var map: WorldMap = WorldMap.for_id(map_id)
		var prompts: Array[String] = []
		for p in map.portals:
			prompts.append(tr("hud.portal").format({"dest": tr(p.label_key)}))
		var keys: Array[String] = [tr("hud.drive")]
		keys.append_array(tr("hud.vehicle").split("     "))
		keys.append(tr("hud.cargo"))
		keys.append_array(tr("hud.tools").split("     "))
		hud.arrive(tr(map.title_key), "")
		for pump in ["idle", "asked", "rubbing", "filed", "handed"]:
			order.pump = pump
			order.supper = "message" if pump != "idle" else "none"
			order.motor = "away" if pump == "filed" else "none"
			hud.tick(.5, false, {"task": tr(order.task()), "aside": tr(order.errand()), "arrow": Vector2.LEFT, "goal": Vector2(600, 300), "prompts": prompts, "prompt_at": Vector2(20, 300), "keys": keys, "note": ""})
			await fits(hud, "%s %s" % [map_id, pump])
	var none: Array[String] = []
	for key in TranslationServer.get_translation_object("zh_CN").get_message_list():
		if String(key).begins_with("notice."):
			hud.tick(1., false, {"task": "", "aside": "", "arrow": Vector2.ZERO, "goal": Vector2.INF, "prompts": none, "prompt_at": Vector2.ZERO, "keys": none, "note": String(key)})
			await fits(hud, String(key))


func typed():
	book.order.restore({"pump": "idle", "supper": "none"})
	book.talk("garage")
	expect(book.typing() and book.step(KEY_SPACE).is_empty() and book.order.pump == "idle" and not book.typing(), "first press finishes the sentence")
	# On a machine that only manages 20 frames a second the lamp still comes to rest by the chosen answer
	for frame in 60:
		if frame % 9 == 0:
			book.step(KEY_DOWN)
		book.voices._process(.05)
	book.index = 0
	for frame in 30:
		book.voices._process(.05)
	expect(absf(book.voices.lamp_y) < .5, "the lamp stands by the chosen answer")
	# Wherever the speaker stands, his words and the answers stay on the screen
	for at in [Vector2(0, 40), Vector2(1280, 60), Vector2(640, 700), Vector2(30, 690), Vector2(1250, 360)]:
		book.voices.head = at
		book.voices.feet = at + Vector2(0, 90)
		var slip: Rect2 = book.voices._slip()
		expect(Rect2(20, 20, 1240, 700).encloses(slip), "words on the screen %s" % at)
		expect(Rect2(20, 20, 1240, 690).encloses(book.voices._mine()), "answers on the screen %s" % at)
	expect(book.step(KEY_SPACE) == "save" and book.order.pump == "asked", "second press answers")
