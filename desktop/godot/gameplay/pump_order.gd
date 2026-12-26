extends RefCounted
## Only durable story facts live here. Actions must come from the current
## speaker's page, so revisiting a shop cannot repeat a delivery.
const PEOPLE := {
	"garage": ["name.liang", "place.garage"],
	"stall": ["name.xu", "place.tea"],
	"station": ["name.lu", "place.water"],
}
const LEAVE := ["leave", "option.leave"]
var pump := "idle"
var supper := "none"
var motor := "none"   # where the motor from the depot is: "none" not found yet, "away" on the pickup elsewhere, "here". The game says so, it is not saved


func snapshot() -> Dictionary:
	return {"pump": pump, "supper": supper}


func restore(data: Dictionary) -> bool:
	var work = data.get("pump")
	var meal = data.get("supper")
	if work not in ["idle", "asked", "rubbing", "filed", "handed"]:
		return false
	if work in ["idle", "asked"]:
		if meal != "none":
			return false
	elif meal not in ["message", "lamp", "carrying", "delivered"] + ([] if work == "rubbing" else ["none"]):
		return false
	pump = work
	supper = meal
	return true


## Where the opening leaves off: the pump is down, the pickup is lent, and the bowls have found their people without him.
func after_opening() -> void:
	pump = "filed"
	supper = "none"


func page(who: String) -> Dictionary:
	match who:
		"garage":
			if pump == "idle":
				return line("liang.ask", [["accept", "option.accept"], ["leave", "option.later"]])
			if pump == "rubbing":
				return line("liang.return", [["file", "option.file"], ["leave", "option.wait"]])
			if pump == "filed" and motor == "here":
				return line("liang.motor", [["hand", "option.hand"], LEAVE])
			if pump == "filed" and motor == "away":
				return line("liang.away")
			return line({"asked": "liang.wait", "filed": "liang.done"}.get(pump, "liang.handed"))
		"station":
			return water_page()
		"stall":
			return kitchen_page()
	return {}


func water_page() -> Dictionary:
	if pump == "idle":
		return line("lu.idle")
	if pump == "asked":
		return line("lu.offer", [["take", "option.take"], ["leave", "option.comeback"]])
	if supper == "carrying":
		return line("lu.receive", [["deliver", "option.deliver"], LEAVE])
	if pump == "handed":
		return line("lu.handed")
	return line("lu.none" if supper == "none" else "lu." + supper)


func kitchen_page() -> Dictionary:
	if supper == "message":
		return line(
			"xu.ask", [["lamp", "option.lamp"], ["pack", "option.pack"], ["leave", "option.think"]]
		)
	return line("xu.idle" if supper == "none" else "xu." + supper)


func line(words: String, choices: Array = [LEAVE]) -> Dictionary:
	return {"words": words, "choices": choices}


func choose(who: String, action: String) -> String:
	for item in page(who).get("choices", []):
		if item[0] != action:
			continue
		match action:
			"accept":
				pump = "asked"
			"take":
				pump = "rubbing"
				supper = "message"
			"file":
				pump = "filed"
			"hand":
				pump = "handed"
			"lamp":
				supper = "lamp"
			"pack":
				supper = "carrying"
			"deliver":
				supper = "delivered"
			_:
				return ""
		return "reply." + action
	return ""


## Whether Mack has let Cal take the pickup.
func lent() -> bool:
	return pump in ["filed", "handed"]


func target() -> String:
	if supper == "carrying" or pump == "asked":
		return "station"
	if pump == "handed":
		return "stall" if supper == "message" else ""
	return "depot" if pump == "filed" and motor == "none" else "garage"


func task() -> String:
	match pump:
		"idle":
			return "task.start"
		"asked":
			return "task.asked"
		"rubbing":
			return "task.rubbing"
		"filed":
			return "task.filed" if motor == "none" else "task.motor"
	return "task.handed"


func entry() -> String:
	return "journal.motor" if pump == "filed" and motor != "none" else "journal." + pump


func errand() -> String:
	match supper:
		"message":
			return "supper.message"
		"carrying":
			return "supper.carrying"
		"lamp":
			return "supper.lamp"
		"delivered":
			return "supper.delivered"
	return ""


func notice(place: Array) -> String:
	if place[0] == "place.tea" and supper in ["lamp", "carrying", "delivered"]:
		return errand()
	if place[0] == "place.water" and supper == "delivered":
		return "notice.delivered"
	return place[1]
