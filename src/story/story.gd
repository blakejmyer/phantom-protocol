class_name Story
## All narrative text: speakers, radio chatter, link conversations, briefings,
## cutscene scripts, memory shards and tutorial hints.

const SPEAKERS := {
	"sena": {"name": "SENA / HAZE", "look": "sena", "color": Color("e0a758")},
	"oyama": {"name": "DIRECTOR OYAMA", "look": "oyama", "color": Color("7fc7bb")},
	"moth": {"name": "MOTH", "look": "moth", "color": Color("9bd08a")},
	"kurobe": {"name": "KUROBE", "look": "kurobe", "color": Color("c9c7b4")},
	"ishimine": {"name": "DR. ISHIMINE", "look": "ishimine", "color": Color("b9d4c8")},
	"kagami": {"name": "KAGAMI", "look": "kagami", "color": Color("8ff0c0")},
	"guard": {"name": "UNKNOWN", "look": "patrol", "color": Color("c9c7b4")},
	"sys": {"name": "", "look": "", "color": Color("6f8078")},
}

const HINTS := {
	"move": "[move] to move. Hold [sneak] to walk silently. Running is fast, but guards hear it.",
	"cones": "The lit wedge is what a guard can see. [crouch] to crouch: low cover then hides you.",
	"takedown": "Get close to a guard who has not seen you and press [interact] for a silent takedown.",
}

const RADIO := {
	"s1_start": [["oyama", "Haze, you are on the ground. The dead drop is in the courier's back room, north-east."], ["sena", "Copy. Going quiet."]],
	"s1_yard": [["moth", "Two in the courtyard. Knock on something with [knock] if you need them to look away."]],
	"s1_wafer": [["sena", "I have the wafer."], ["oyama", "Then leave. A black van just stopped on the main street. The canal dock is your way out."]],
	"s1_gate": [["moth", "Back gate is open. Mind the puddles, they carry sound."]],
}

const LINK := {}
const SHARDS := {
	"1a": {"title": "COURIER'S NOTE", "text": "They do not delete you. That is the part nobody believes. They leave everything where it was and move one small thing."},
	"1b": {"title": "RECEIPT", "text": "Shirogane Cybernetics. Continuity service, tier three. Patient consent: on file."},
}


## Replace [action] tokens with the glyph for the device currently in use.
static func hint(key: String) -> String:
	return glyphs(HINTS.get(key, key))


static func glyphs(text: String) -> String:
	var out := text
	for a in ["move", "sneak", "crouch", "interact", "knock", "camo", "hack", "heal", "aim", "fire", "pause", "intel"]:
		out = out.replace("[" + a + "]", G.glyph(a))
	return out
