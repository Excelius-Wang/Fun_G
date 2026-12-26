extends SceneTree
const Travel = preload("res://actors/travel.gd")
const Story = preload("res://gameplay/pump_order.gd")
const Save = preload("res://persistence/save_store.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const Streets = preload("res://world/streets.gd")
var count := 0
var errors := 0


func expect(ok: bool, label: String):
	count += 1
	if not ok:
		print("FAIL ", label)
		errors += 1


func translated(key: String):
	expect(not key.is_empty() and tr(key) != key and not tr(key).is_empty(), "Missing " + key)


func paths():
	var queue := [Story.new().snapshot()]
	var visited := []
	while not queue.is_empty():
		var state: Dictionary = queue.pop_front()
		if state in visited:
			continue
		visited.append(state)
		var model := Story.new()
		expect(model.restore(state), "reachable state")
		for where in ["none", "away", "here"]:
			model.motor = where
			translated(model.task())
			translated(model.entry())
			for person in Story.PEOPLE:
				translated(model.page(person).words)
		var over: bool = model.pump == "handed" and model.supper not in ["message", "carrying"]
		expect(model.target().is_empty() == over, "always a next step until all is done")
		if model.supper != "none":
			translated(model.errand())
		for person in Story.PEOPLE:
			for key in Story.PEOPLE[person]:
				translated(key)
			var page := model.page(person)
			translated(page.words)
			for row in page.choices:
				translated(row[1])
				var branch := Story.new()
				branch.restore(state)
				branch.motor = "here"
				var reply := branch.choose(person, row[0])
				if row[0] == "leave":
					expect(
						reply.is_empty() and state == branch.snapshot(), "refusing changes nothing"
					)
					continue
				translated(reply)
				expect(branch.choose(person, row[0]).is_empty(), "no double hand-in")
				queue.append(branch.snapshot())
	expect(visited.size() == 14, "2 starting states + 3 report states times 4 meal states")
	for h in Streets.HOUSES:
		translated(h[7])
		translated(h[8])
	translated("notice.garage")
	translated("notice.not_lent")
	translated("sign.harbor")
	expect("{person}" in tr("hud.talk"), "talk placeholder")


func branches():
	var model := Story.new()
	expect(model.choose("station", "take").is_empty(), "no jump ahead")
	model.choose("garage", "accept")
	model.choose("station", "take")
	expect(model.choose("garage", "file") == "reply.file", "main quest independent")
	expect(model.target() == "depot" and model.errand() == "supper.message", "optional remains available beside the main task")
	expect(model.choose("garage", "hand").is_empty() and model.pump == "filed", "nothing to hand in yet")
	model.motor = "away"
	expect(model.choose("garage", "hand").is_empty() and model.target() == "garage", "the motor has to come to the shop")
	model.choose("stall", "lamp")
	expect(
		model.choose("stall", "pack").is_empty(), "exclusive outcomes"
	)
	model.motor = "here"
	expect(model.choose("garage", "hand") == "reply.hand" and model.target().is_empty(), "motor handed in")
	expect(model.choose("garage", "hand").is_empty(), "only once")
	for state: Array in [["idle", false], ["asked", false], ["rubbing", false], ["filed", true], ["handed", true]]:
		model.pump = state[0]
		expect(model.lent() == state[1], "pickup lent while " + state[0])
	expect(not model.restore({"pump": "asked", "supper": "delivered"}), "impossible combination")
	expect(not model.restore({"pump": "rubbing", "supper": false}), "bad flags")
	expect(not model.restore({"pump": "rubbing", "supper": "none"}), "the rubbing always comes with a message")
	var begun = model.get_script().new()
	begun.after_opening()
	expect(begun.lent() and begun.target() == "depot" and begun.errand().is_empty(), "after the opening the pickup is lent and nothing else is open")
	expect(begun.restore(begun.snapshot()), "and that can be kept")
	for who: String in ["garage", "station", "stall"]:
		expect(not begun.page(who).is_empty(), "everybody has something to say after the opening")


## Handing over takes exactly one motor out of the world, and a save cannot bring it back.
func hand_over():
	var cargo := Cargo.new()
	var crate := Cargo.container_loc("depot_motor_crate")
	expect(not cargo.give("pump_motor"), "nothing to give while it is at the depot")
	cargo.transfer("pump_motor", crate, Cargo.PACK)
	cargo.transfer("pump_motor", Cargo.PACK, Cargo.TRUCK)
	var store := Save.new("")
	var model := Story.new()
	model.restore({"pump": "handed", "supper": "lamp"})
	expect(store.decode(store.encode(Travel.new(), model, cargo)).is_empty(), "handed in and still on the pickup")
	expect(cargo.give("pump_motor") and cargo.total_count("pump_motor") == 0 and not cargo.give("pump_motor"), "given once")
	var back := store.decode(store.encode(Travel.new(), model, cargo))
	expect(not back.is_empty() and back.order.pump == "handed" and back.cargo.total_count("pump_motor") == 0, "handed in after a reload")


func saves(folder: String):
	var store := Save.new(folder)
	var model := Story.new()
	var travel := Travel.new()
	var slot := Save.AUTO
	var path := store.file_path(slot)
	expect(store.read(slot).is_empty(), "empty on first launch")
	expect(store.write(slot, travel, model), "initial save")
	travel.switch_seat()
	for i in 30:
		travel.advance(Vector2.RIGHT, false, 1. / 60.)
	model.choose("garage", "accept")
	expect(store.write(slot, travel, model), "ride")
	var loaded := store.read(slot)
	expect(
		loaded.travel.aboard and loaded.travel.car == travel.car and loaded.travel.speed == 0,
		"park on resume"
	)
	expect(loaded.order.snapshot() == model.snapshot(), "quest restored")
	var data := store.encode(travel, model)
	data.travel.car = [0, 9999]
	expect(store.decode(data).is_empty(), "bad location")
	data.travel.car = [false, "2"]
	expect(store.decode(data).is_empty(), "bad types")
	data = store.encode(travel, model)
	data.travel.angle = INF
	expect(store.decode(data).is_empty(), "infinite angle")
	data = store.encode(travel, model)
	data.travel.aboard = false
	data.travel.foot = data.travel.car
	expect(store.decode(data).is_empty(), "player inside car")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	loaded = store.read(slot)
	expect(loaded.order.pump == "idle" and store.message == "save.backup", "truncated primary")
	expect(store.write(slot, travel, model), "recover after fallback")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":99}')
	file.close()
	expect(
		not store.write(slot, travel, model) and store.message == "save.incompatible",
		"protect newer version"
	)
	expect(store.read_data(path).version == 99, "no overwrite")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	DirAccess.remove_absolute(folder)


func _initialize():
	for language in ["zh_CN", "en"]:
		TranslationServer.set_locale(language)
		translated("game.title")
		paths()
	branches()
	hand_over()
	saves(OS.get_cache_dir().path_join("FunG-test-%d" % OS.get_process_id()))
	print("Story checks: ", count, " failures: ", errors)
	quit(0 if errors == 0 else 1)
