extends RefCounted
## General-purpose fictional mission clock. Events are named, one-shot and cancellable.
signal expired(event_id: String)

var elapsed := 0.0
var events: Dictionary = {}

func schedule(event_id: String, seconds: float) -> bool:
	if event_id.is_empty() or events.has(event_id) or seconds <= 0.0:
		return false
	events[event_id] = {"deadline": elapsed + seconds, "state": "pending"}
	return true

func state(event_id: String) -> String:
	return str(events.get(event_id, {}).get("state", "missing"))

func cancel(event_id: String) -> bool:
	if state(event_id) != "pending":
		return false
	events[event_id]["state"] = "cancelled"
	return true

func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	elapsed += delta
	var due: Array[String] = []
	for key in events:
		if state(str(key)) == "pending" and elapsed >= float(events[key]["deadline"]):
			due.append(str(key))
	for event_id in due:
		if state(event_id) != "pending":
			continue
		events[event_id]["state"] = "expired"
		expired.emit(event_id)

func snapshot() -> Dictionary:
	return {"elapsed": elapsed, "events": events.duplicate(true)}

func restore(data: Dictionary) -> void:
	elapsed = maxf(0.0, float(data.get("elapsed", 0.0)))
	var saved_events: Dictionary = data.get("events", {})
	events = saved_events.duplicate(true)
