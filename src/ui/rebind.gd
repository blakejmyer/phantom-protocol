class_name Rebind
extends RefCounted
## Captures the next key or pad button for an action. Polled by Main._input.

static var waiting := ""
static var kind := "key"


static func begin(action: String, k: String) -> void:
	waiting = action
	kind = k


static func cancel() -> void:
	waiting = ""


## Returns true when the event was consumed as a new binding.
static func feed(event: InputEvent) -> bool:
	if waiting == "":
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			waiting = ""
			return true
		if kind == "key":
			G.rebind(waiting, "key", event.physical_keycode)
			waiting = ""
			return true
	if event is InputEventJoypadButton and event.pressed:
		G.rebind(waiting, "pad", event.button_index)
		waiting = ""
		return true
	return false
