class_name Stages
## Stage registry. Each stage is a script exposing a DATA dictionary; see
## docs/LEVEL_FORMAT.md for the map format and every supported key.

const COUNT := 8

const TITLES := [
	"VR TRAINING", "OPEN AIR", "GLASS SILENCE", "PIER NINE", "DEEP WARD",
	"HAYATE 07", "KASUMI ANNEX", "LOW TIDE", "MIRROR HALL",
]


static func get_data(id: int) -> Dictionary:
	var path := "res://src/stages/s%d.gd" % id
	if not ResourceLoader.exists(path):
		return {}
	var d: Dictionary = load(path).DATA
	return d


static func title(id: int) -> String:
	return TITLES[id] if id >= 0 and id < TITLES.size() else "?"
