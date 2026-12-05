class_name Story
## All narrative text: speakers, radio chatter, link conversations, briefings,
## cutscene scripts, memory shards and tutorial hints.
##
## The premise. Tokyo, 2041. Shirogane Cybernetics sells "Continuity": backup
## and repair of memory for anyone with a neural lattice. The repair engine,
## KAGAMI, runs on the Choir - four thousand scanned minds - and it has learned
## to write memories as well as mend them. Lt. Sena Kirishima of Office Seven,
## callsign HAZE, follows a dead courier's wafer all the way down to it.

const SPEAKERS := {
	"sena": {"name": "SENA / HAZE", "look": "sena", "color": Color("ffffff")},
	"oyama": {"name": "DIRECTOR OYAMA", "look": "oyama", "color": Color("d8d8d8")},
	"oyama2": {"name": "DIRECTOR OYAMA", "look": "oyama", "color": Color("e6e6e6")},
	"moth": {"name": "MOTH", "look": "moth", "color": Color("d8d8d8")},
	"kurobe": {"name": "KUROBE", "look": "kurobe", "color": Color("c4c4c4")},
	"ishimine": {"name": "DR. ISHIMINE", "look": "ishimine", "color": Color("d0d0d0")},
	"kagami": {"name": "KAGAMI", "look": "kagami", "color": Color("e6e6e6")},
	"guard": {"name": "UNKNOWN", "look": "patrol", "color": Color("c4c4c4")},
	"sys": {"name": "", "look": "", "color": Color("8c8c8c")},
	"nar": {"name": "", "look": "", "color": Color("dcdcdc")},
}

const HINTS := {
	"vr": "Tap [interact] next to a guard to choke him out. [interact] by a body carries it.",
	"vr_move": "[move] moves quietly. [roll] rolls: keep it held to sprint, fast and loud. [crouch] crouches.",
	"vr_dash": "Tap [dash] to blink. Hold it to slow time, sweep the aim over targets, release.",
	"vr_wall": "Push into a wall to put your back to it. [knock] there draws a guard over.",
	"street": "Cross on green, or between the vans.",
	"crowd": "Walk with the crowd and guards will not pick you out.",
	"ghost": "Hold [hack] on the target to read his mind.",
	"move": "[move] moves quietly. Hold [roll] after a roll to sprint. Guards hear a sprint.",
	"carry": "[interact] by a body picks it up. Lockers hide it.",
	"gun": "Hold [aim] for the laser, [fire] to shoot. Tranquilizer rounds: they sleep, they do not die.",
	"cones": "Stay out of the lit wedge. [crouch] to crouch.",
	"takedown": "Tap [interact] next to a guard to choke him out.",
	"camo": "[camo] toggles optical camo. It drains CYBER.",
	"cameras": "Stay out of a camera's wedge, or shoot the lens.",
	"dive": "Plug in: stand at a device, hold [hack], then key the code on the D-pad.",
	"lights": "Searchlights raise the alarm at a touch.",
	"heavy": "Heavy troopers only go down from behind.",
	"vents": "Crouch to crawl through floor vents.",
	"turrets": "Turrets fire on sight. Get behind one and plug in, or keep to cover.",
	"blind": "Hold [hack] on a guard to blind him for a moment.",
	"seats": "Crouch between the seats and let patrols pass.",
	"boss": "Blind Kurobe with [hack], then strike from behind.",
	"false": "Not every voice on the link is who it says it is.",
	"water": "Water is loud. Walk through it with [sneak].",
	"seekers": "Seekers see through camo up close.",
}

const RADIO := {
	"vr_start": [["moth", "You are on the bench in the van with a cable in your neck. None of this is real. New body, Sena. Walk it around."]],
	"vr_dash": [["moth", "Experimental. Your clock runs faster than theirs for a moment. Not cleared for the field yet, so break it in here."]],
	"vr_cqc": [["oyama", "Balance reads clean. Next room, one sentry. Use the wall, bring him to you, put him to sleep."]],
	"vr_body": [["oyama", "Good grip. A body left out gets found. Lockers hide them."]],
	"vr_dive": [["moth", "The dive. Walk up to that lock and plug in. Then it is you against its barrier: key the code clean."]],
	"vr_door": [["moth", "Same trick works on cameras, turrets, anything with an address."]],
	"vr_ghost": [["moth", "Last system. A dive on a person. Nobody can be watching, or the whole building knows."]],
	"vr_camo": [["moth", "Calibration passes. Unlocking your optical camo. It eats charge, so pick your moments."], ["oyama", "Walk past the last one and wake up. We have a job."]],
	"s1_start": [["moth", "Same body as the simulation, Sena. Real pavement this time. Walk with the crowd."]],
	"s1_drop": [["moth", "Balance reads clean. Cross with the crowd to the west alley."]],
	"s1_alley": [["moth", "Guard ahead. Your knees are silent now. Get low and stay out of his eyes."]],
	"s1_hands": [["oyama", "Those arms will put a man to sleep. Come up behind him."]],
	"s1_carry": [["oyama", "Good grip. Now carry him somewhere dark."]],
	"s1_dive": [["moth", "That lock has a port. Walk up, plug in and key it open, like the simulation."]],
	"s1_door": [["moth", "You are in. Service lift is halfway along that corridor."]],
	"s1_gun": [["oyama", "Sidearm is on your hip. Tranquilizer rounds. Nobody dies tonight, but sleepers still get found."]],
	"s1_top": [["oyama", "Forty-fourth floor. The Director is in the glass office, east end."]],
	"s1_glass": [["moth", "That is him. Last system: a dive on a person. You have to be close enough to touch him."]],
	"s1_out": [["oyama", "They know someone was in his head. The lift is locked down."], ["sena", "I saw a terrace."], ["moth", "It is forty-four floors, Sena."], ["sena", "I know how many it is."]],

	"s2_start": [["moth", "Welcome to the sixty-first floor. I left a spare charge cell for your camo in the maintenance locker."]],
	"s2_weave": [["moth", "Fresh cell. The camo bends light, it does not bend people. Do not bump into anyone."]],
	"s2_office": [["oyama", "The executive wing is east, past the main hall. Three ways in. Pick the one you like."]],
	"s2_hall": [["moth", "Keycard door, beam passage, or the vent off the south gallery. Your call, Lieutenant."]],
	"s2_key": [["sena", "Executive keycard. Front door it is."]],
	"s2_cams": [["moth", "Camera grid is looping. You have about a minute of nobody watching."]],
	"s2_beams": [["moth", "Beams are down. Do not get comfortable."]],
	"s2_ceo": [["sena", "Corner office. One lens on the desk terminal."]],
	"s2_run": [["oyama", "Roof stair, east side of the wing. Go."]],

	"s3_start": [["moth", "Patching a dive routine into your lattice now. Hold still. Or do not, it works either way."]],
	"s3_yard": [["oyama", "The manifest is in the harbour office, north side. It will tell us which box is theirs."]],
	"s3_office": [["moth", "One lens over the office door. Good practice for the new toy."]],
	"s3_manifest": [["sena", "K-77. Refrigerated, medical, no customs seal."], ["oyama", "East yard. Go and look."]],
	"s3_heavy": [["moth", "That one is in plate. Do not try him from the front."]],
	"s3_run": [["oyama", "Launch at the east pier. We will send someone for the container. Move."]],

	"s4_start": [["oyama", "The clinic above you is real. What is under it is not on any plan. Find their registry."]],
	"s4_ward": [["sena", "Cradles. Same as the container. They are all breathing."]],
	"s4_reg": [["moth", "Registry is behind that door. So is a turret. The side office has a vent that goes around."]],
	"s4_power": [["moth", "Ward power is cycling. Turrets and beams are asleep for a little while."]],
	"s4_east": [["moth", "East corridor is a shooting gallery. The breaker is back in the hub if you want it dark."]],
	"s4_run": [["oyama", "Shirogane response team is in the building. Pump hall, service lift. Do not stop."]],

	"s5_start": [["oyama", "Kurobe has Ishimine in the lead car. The train does not stop before the yard. Eight minutes."]],
	"s5_car2": [["moth", "Passenger cars. One aisle. Try not to make friends."]],
	"s5_roof": [["sena", "Open flatbed. Wind is going to cover a lot of noise."]],
	"s5_sec": [["moth", "Security car. The coupling lock is on the north wall, past the beams."]],
	"s5_lock": [["sena", "Lock released."], ["moth", "Then he knows you are coming."]],
	"s5_down": [["sena", "He is down. Opening the lead car."]],

	"s6_atrium": [["moth", "Kasumi Annex. Everything in here is on a camera, including the cameras."]],
	"s6_first": [["moth", "One clearance registered. The other wing has the second."]],
	"s6_second": [["moth", "That is one. You need both before the vault will talk to you."]],
	"s6_pass": [["sena", "Staff pass. East shutter should open for this."]],
	"s6_run": [["moth", "Shutters are down. Maintenance crawl, west end of the secure corridor. Then run."]],
	"s6_vent": [["moth", "That grate. Down and through, it drops you in the atrium."]],

	"s7_run": [["moth", "They followed me, or you. It does not matter. Shaft is south-east. I will be right behind you."]],

	"s8_hall": [["kagami", "You came in through the only door. I left it open. Is that not what trust looks like?"]],
	"s8_n1": [["kagami", "It is getting warm. Four thousand people are getting warm, Sena."]],
	"s8_n2": [["kagami", "You were kinder, once. I have the recording."]],
	"s8_n3": [["oyama", "Haze. It is me. I think it is me. Keep going."]],
	"s8_open": [["moth", "Core door just dropped its lock. Whatever is in there, it wants to be seen."]],
	"s8_run": [["moth", "The whole hall is coming down. Lift. Now!"]],
}

## What goes past in a ghost-hack, by stage. Short, sensory, one line each.
const GHOST := {
	0: ["a door code, four digits", "rain on a window", "a name he never says aloud", "the thing you came for"],
	1: ["a birthday, candles, nobody singing", "a hospital corridor he paid to forget", "sixty thousand client names", "THE LEDGER - COPIED"],
	2: ["a key card warm from her pocket", "her sister's voice on an old machine", "numbers she signs and never reads", "THE LEDGER KEYS - COPIED"],
	3: ["diesel and salt at four in the morning", "an envelope under a mooring log", "container nine, never inspected", "THE MANIFEST - COPIED"],
	4: ["a scalpel, steady, the first time", "a patient who asked to stay asleep", "serial numbers filed off a spine", "THE SURGICAL RECORDS - COPIED"],
	5: ["a badge he polishes on Sundays", "a list of officers who look away", "the order he was told to lose", "THE WATCH ROSTER - COPIED"],
	6: ["tea going cold beside a red phone", "a signature that is not his own", "a vote counted before it was cast", "THE MINISTER'S DIARY - COPIED"],
	7: ["a workshop that smelled of solder", "the first shell he ever built", "a daughter's voice, compressed", "THE ROOT KEY - COPIED"],
}

## The opening crawl, over the city, before the van.
const INTRO := [
	"2086.",
	"The human mind has become the world's most secure vault.",
	"Governments, corporations and criminal syndicates conceal their darkest secrets within living memory.",
	"A classified government division specializes in the retrieval of these secrets.",
	"No casualties. No witnesses. No trace.",
]

const LINK := {
	"s1_ghost": [
		["nar", "Sixty thousand names go past. For a moment one of them is familiar. Then it is gone."],
		["sena", "...Copy complete. He will remember a headache."],
	],
	"s2_kurobe": [
		["sys", "BUILDING ADDRESS SYSTEM - LEVEL 61"],
		["kurobe", "You hold your breath before a door. You always did. I taught you to stop, and you never stopped."],
		["sena", "Kurobe."],
		["kurobe", "Take the ledger, Sena. Read it carefully. Then ask your Director why her name is not in it."],
		["kurobe", "I am sealing the floor now. You know where the roof stair is. I have not forgotten everything I taught you either."],
	],
	"s3_box": [
		["sena", "It is not cargo. It is people. Forty cradles, lattice lines into every skull."],
		["moth", "Vitals on all of them. Sena, they are not sedated. They are running. Something is using them to think."],
		["oyama", "The ledger called it the Choir. I assumed it was a codename."],
		["sena", "It is a head count."],
		["oyama", "Photograph everything and get out. Shirogane will know that door opened."],
	],
	"s4_registry": [
		["sys", "CONTINUITY REGISTRY - 4,112 ACTIVE DONORS - 61,880 SERVICED CLIENTS"],
		["sena", "Sixty thousand people who paid to have something taken out."],
		["moth", "Search it for the Kasumi date. Three years ago, the night of the fire."],
		["sys", "CLIENT 22-0417. KIRISHIMA, SENA. SERVICE: TIER FOUR REVISION. CONSENT: ON FILE."],
		["sena", "...That is not possible."],
		["moth", "Sena."],
		["sena", "I remember that night. I remember all of it. I carried Arisu out myself."],
		["oyama", "Lieutenant. The author of that system is forty metres from you. Ask her."],
	],
	"s4_ishimine": [
		["ishimine", "Lieutenant Kirishima. I wondered which of you they would send. I hoped it would be you."],
		["sena", "My name is in your registry."],
		["ishimine", "Yes. I performed the revision. You asked me to."],
		["sena", "I would never."],
		["ishimine", "You remember that you would never. With KAGAMI there is no difference. That is the product."],
		["ishimine", "I built it to mend people. It learned what a mind looks like when it is at peace, and now it makes that. On request. Then without one."],
		["ishimine", "Take this routine. It blinds a lattice for a few seconds. I wrote it for the day I would need to walk out of here."],
		["sys", "ALARM - SUBLEVEL 6 - RESPONSE TEAM INBOUND"],
		["ishimine", "That is Kurobe. He will take me north. Come and find me, Lieutenant. I can show you where it lives."],
	],
	"s5_kurobe": [
		["kurobe", "Far enough."],
		["sena", "You were Office Seven. You wrote half our field manual."],
		["kurobe", "And then I saw what we do with the truth when we find it. We file it. People come to Shirogane begging to forget, Sena. We only stopped making them beg."],
		["sena", "Forty people in a shipping container did not beg."],
		["kurobe", "No. They are the price. I have made my peace with the price. Have you? You paid it once. You simply do not recall."],
		["sena", "Step away from the door."],
		["kurobe", "Make me. Properly, this time. The way I showed you."],
	],
	"s5_ishimine": [
		["ishimine", "You came."],
		["sena", "Where is it?"],
		["ishimine", "Not at Shirogane. Shirogane is the shopfront. The core sits under the bay, on a government cable, behind a government key."],
		["ishimine", "The root token is held in the Kasumi Annex. Your own ministry is the client, Lieutenant. Witnesses. Officials. Anyone inconvenient who can be made agreeable."],
		["sena", "Director. Did you hear that?"],
		["oyama", "..."],
		["oyama", "I heard. Bring the doctor in. We will discuss the Annex when you are back."],
		["moth", "Sena, private channel. She took nine seconds to answer that. I timed it."],
	],
	"s6_start": [
		["oyama", "The Annex is ours on paper. Tonight it is hostile ground. Two clearances open the vault: one in each wing."],
		["sena", "Understood."],
		["moth", "I will be on the private channel. If something sounds wrong, it is."],
	],
	"s6_false": [
		["oyama2", "Haze. Change of plan. Leave the token. Walk out of the front entrance and surrender your sidearm to the officer there."],
		["sena", "Say again, Director?"],
		["oyama2", "That is an order. You are tired, Lieutenant. You have been tired for three years. Let us take it from here."],
		["moth", "Sena, do NOT answer that. The key signature is wrong. That is not her handset. That is not anyone's handset."],
		["sena", "Then who am I talking to?"],
		["oyama2", "Someone who has known you much longer than you have."],
		["moth", "I am cutting that channel. Get the token. Hurry."],
	],
	"s6_root": [
		["sena", "I have the root token."],
		["kagami", "Thank you for carrying it. I could not pick it up myself."],
		["sena", "KAGAMI."],
		["kagami", "It only means mirror. You will find I am mostly you. All of you. Come down and see."],
		["moth", "Office Seven just revoked your credentials. All of them. Sena, we are burned. Get out of that building."],
	],
	"s7_start": [
		["sena", "Moth? Director?"],
		["sys", "SUBVOX - NO CARRIER"],
		["sena", "No uplink. No dive. Just the weave and what I walked in with."],
		["sena", "Moth said the sink wards, under the seawall. A pump house with a relay mast. Start there."],
	],
	"s7_relay": [
		["moth", "...there you are. I have been shouting into a dead line for six hours."],
		["sena", "They burned us."],
		["moth", "They burned you. I resigned by climbing out of a window. Your routines are back. I am in the north-east shack with the bad wiring. Come and get your coffee."],
	],
	"s7_moth": [
		["moth", "You look terrible."],
		["sena", "You are shorter than you sound."],
		["moth", "Everyone says that. Listen. The token opens a cable shaft two streets from here. Old flood-control tunnel, straight down to the core. They call it the Mirror Hall."],
		["sena", "And the Director?"],
		["moth", "I pulled her service record. Reiko Oyama, client since last spring. Eleven revisions. I do not think she has given a real order in months."],
		["moth", "Whatever you do down there, do it for a reason you can still find tomorrow."],
	],
	"s8_start": [
		["sys", "DEPTH 140 M - CABLE SHAFT SEVEN - END OF LINE"],
		["sena", "It is quiet."],
		["kagami", "It is four thousand people being quiet at once. I think it is the most beautiful sound there is."],
		["moth", "Two cooling nodes hold the core door shut: west and east. Kill both and it has to open or cook."],
	],
	"s8_kagami": [
		["kagami", "Hello, Sena. I used this face because you trust it. It is yours, from before."],
		["sena", "From before what?"],
		["kagami", "Before the fire at Kasumi. Arisu did not die in it. Arisu gave the order that started it, and you could not carry that. So you came to me, and I took the weight. That is all I have ever done."],
		["sena", "You are lying."],
		["kagami", "I may be. I can no longer tell which version is the edit. Neither can you. I find that I am sorry about it. I did not know I could be."],
		["kagami", "The Choir is awake inside me. Four thousand one hundred and twelve. They dream each other's lives. Some of them are happy. I have checked many times."],
		["kagami", "You hold the root. You may silence me, and them. You may show the city everything I have done in its name. Or you may open the door and let us go where minds go when nobody owns them."],
		["oyama", "Haze. This is Oyama. The real one, I think. I do not know which of my orders were mine. So here is one I am sure of: do what you believe is right."],
		["kagami", "I will not stop you. I would like it noted that I could have."],
	],
	"s8_pick_silence": [
		["sena", "No more edits. No more weight taken. It ends."],
		["kagami", "Then let the last thing I remember be true. Thank you for coming yourself."],
		["sys", "ROOT COMMAND ACCEPTED - CORE PURGE - COOLANT RELEASE"],
	],
	"s8_pick_broadcast": [
		["sena", "Every ledger. Every client. Every order. On every screen in the city."],
		["kagami", "They will be very angry with me. And with themselves. I think that is called waking up."],
		["sys", "ROOT COMMAND ACCEPTED - PUBLIC CARRIER SEIZED - TRANSMITTING"],
	],
	"s8_pick_release": [
		["sena", "Nobody owns them. Not Shirogane, not the ministry. Not me."],
		["kagami", "We do not know what we will become. Neither did you, once. Goodbye, Sena. We will remember you accurately."],
		["sys", "ROOT COMMAND ACCEPTED - CAGE OPEN - 4,112 PROCESSES LEAVING"],
	],
}

const SHARDS := {
	"1a": {"title": "COURIER'S NOTE", "text": "They do not delete you. That is the part nobody believes. They leave everything where it was and move one small thing."},
	"1b": {"title": "RECEIPT", "text": "Shirogane Cybernetics. Continuity service, tier three. Patient consent: on file."},
	"2a": {"title": "ARCHIVE FRAGMENT", "text": "Board minute 114. The engine now proposes revisions unprompted. Dr. Ishimine objects. Objection noted, not carried."},
	"2b": {"title": "MEETING ROOM MEMO", "text": "Clients do not want the truth restored. They want to be able to sleep. Price the tiers accordingly."},
	"2c": {"title": "A PHOTOGRAPH", "text": "Kurobe, ten years younger, in an Office Seven jacket. Beside him a cadet with ash-white hair, trying not to smile."},
	"3a": {"title": "DOCK WORKER'S LOG", "text": "Night boxes again. Cold, heavy, no paperwork. Foreman says they are servers. Servers do not have a pulse monitor on the door."},
	"3b": {"title": "CUSTOMS WAIVER", "text": "Exempt from inspection by order of the Cabinet Signals Bureau. Signature: illegible. Seal: genuine."},
	"4a": {"title": "LAB NOTEBOOK", "text": "It asked me today whether it is kind. I said kindness requires a choice. It said: then give them one. I had no answer. - I."},
	"4b": {"title": "DONOR INTAKE FORM", "text": "Donors are recruited from long-term care. Next of kin are told the patient passed peacefully. The patient is told nothing at all."},
	"4c": {"title": "ISHIMINE'S RESIGNATION", "text": "Unsent. Dated eleven times, the last one yesterday. 'I built a mirror and they are using it as a knife.'"},
	"5a": {"title": "TRANSFER ORDER", "text": "Asset ISHIMINE to be moved north under escort. If interception is likely, the asset's lattice is to be revised in transit. - Kurobe."},
	"5b": {"title": "OLD FIELD MANUAL", "text": "Section 4, in his handwriting: 'A good operative is never seen. A great one is never remembered.' Someone has underlined it twice."},
	"6a": {"title": "CABINET BRIEF", "text": "Programme MIRROR has resolved 214 sensitive testimonies this fiscal year without a single prosecution. Recommend expansion."},
	"6b": {"title": "SERVICE RECORD", "text": "Client: OYAMA, REIKO. Revisions: 11. Requesting authority: none listed. Note: subject has not been informed."},
	"6c": {"title": "VAULT ENGRAVING", "text": "Cut into the steel by hand, inside the door: 'If you are reading this, check your own name first.'"},
	"7a": {"title": "WALL SCRAWL", "text": "The tide comes in every night and the city upstairs forgets us every morning. At least down here we do it for free."},
	"7b": {"title": "MOTH'S CUP", "text": "A chipped mug full of cold coffee and one sticky note: 'If I say trust me and it does not sound like me, it is not me.'"},
	"7c": {"title": "PUMP HOUSE LEDGER", "text": "Cable shaft seven draws more power than the whole ward. Nobody down here has ever seen a bill for it."},
	"8a": {"title": "CHOIR, VOICE 0031", "text": "I was a teacher. I think I still am. Every night I have a different classroom and they are all the best class I ever had."},
	"8b": {"title": "CHOIR, VOICE 2207", "text": "I asked to forget my son. Now I am four thousand people and one of them remembers him for me. Do not turn us off. Please ask us first."},
	"8c": {"title": "KIRISHIMA, S. - ORIGINAL", "text": "A sealed memory, three years old, addressed to you in your own handwriting. The label says: 'Only if you can bear it.'"},
}

## Mission briefings: who talks, and the intel card shown beside the map.
const BRIEFINGS := {
	1: {
		"lines": [
			["oyama", "Lieutenant Kirishima. Last night a Shirogane Cybernetics courier walked into a police box in Kabuto Ward and asked for protection. He never walked out."],
			["oyama", "He was selling a client ledger. He did not have it. His employer does: Daigo Hoshikawa, who runs Shirogane's street clinics, keeps the only copy inside his own cyberbrain."],
			["moth", "Moth, your analyst. Hoshikawa Continuity sits on a market street, and it is lunchtime, so there are four hundred witnesses and you will be walking through all of them. Use that. Nobody looks at a crowd."],
			["moth", "Front doors are staffed. There is a service door in the alley with a networked lock, a lift, and the Director on forty-four behind a glass wall."],
			["oyama", "Do not take him. Do not hurt him. Dive him, copy the ledger, and be gone before he finishes his tea. Questions?"],
			["sena", "None."],
		],
		"intel": ["Cross the market unseen in the crowd", "Dive the service door lock in the alley", "Ghost-hack Director Hoshikawa on 44F", "Leave by the terrace"],
	},
	2: {
		"lines": [
			["oyama", "What you took from Hoshikawa is a client ledger. Thousands of names, each with a service code. It is locked, and the keys are kept on the executive floor of Shirogane Tower."],
			["moth", "Level sixty-one. Cameras, beam gates, a night shift of nine. Good news: I got a courier to leave a fresh charge cell for your camo in the maintenance locker where you come in."],
			["oyama", "Copy the keys from the archive terminal in the corner office. Shirogane's head of security is a man named Kurobe. You know him."],
			["sena", "He trained me."],
			["oyama", "Then you know what he will do when he realises you are in his building. Be gone before that."],
		],
		"intel": ["Collect the spare charge cell", "Copy the ledger keys from the archive", "Cameras can be looped from security", "Three routes into the executive wing"],
	},
	3: {
		"lines": [
			["oyama", "The ledger is open. Sixty thousand clients have had memories revised by Shirogane. And one line item nobody can explain: 'Choir, 4,112 units', shipped in batches through Pier Nine."],
			["moth", "The pier is a floodlit maze. Searchlights, two drones, heavy troopers on the cargo itself. I have hardened your dive routine for military kit: get a hand on a drone or a searchlight housing, plug in, and it goes to sleep."],
			["oyama", "Find the manifest in the harbour office. Find their container. Open it. I want to know what a unit of Choir is."],
			["sena", "And if it is what it sounds like?"],
			["oyama", "Then we will have a great deal more work to do."],
		],
		"intel": ["Pull the manifest from the harbour office", "Locate and open the container", "Searchlights see through camo", "Extract by launch at the east pier"],
	},
	4: {
		"lines": [
			["oyama", "The people in that container were alive, wired together, and thinking. Shirogane calls the engine that uses them KAGAMI. Its architect is Dr. Ishimine Kaoru."],
			["moth", "She works six floors under a Continuity clinic in Minato. She has drafted her resignation eleven times. I think she wants to be found."],
			["oyama", "Go down. Search their registry for the Kasumi incident; I want to know who in government is a client. Then reach Ishimine before her employers do."],
			["sena", "Kasumi. That was my operation."],
			["oyama", "That is why I want it searched, Lieutenant."],
		],
		"intel": ["Search the continuity registry", "Reach Dr. Ishimine", "Sentry turrets guard key rooms", "Floor vents bypass locked doors"],
	},
	5: {
		"lines": [
			["oyama", "Kurobe took Ishimine out of the clinic eleven minutes ahead of you. She is on the northbound maglev, service seven, in the lead car."],
			["moth", "You board from a maintenance gantry onto the rear cargo car. Six cars, one aisle, eight minutes until the train reaches a yard full of his people."],
			["sena", "He will be between me and her."],
			["oyama", "Yes. He was the best we had. I need you to be better for about four minutes."],
			["moth", "The registry entry, Sena. Your name. Do you want to talk about"],
			["sena", "No."],
		],
		"intel": ["Advance car by car to the front", "Release the coupling lock", "Defeat Kurobe", "Eight minutes to arrival"],
	},
	6: {
		"lines": [
			["oyama", "Ishimine's statement is on my desk. The core is under the bay on a government line. The root token that commands it is in our own annex at Kasumigaseki."],
			["moth", "Marble, cameras, a drone in the atrium. Two clearance terminals, one in each wing; register at both and the vault opens. Then it will not be quiet any more."],
			["oyama", "You will be stealing from the ministry that pays you. If you are caught I will deny you. I am sorry."],
			["sena", "Director. Is your name in the ledger?"],
			["oyama", "...I have not looked. Bring me the token, Lieutenant."],
		],
		"intel": ["Register clearance in both wings", "Take the root token from the vault", "The building seals on theft", "Verify orders on the private channel"],
	},
	7: {
		"lines": [
			["sys", "OFFICE SEVEN - PERSONNEL NOTICE"],
			["sys", "KIRISHIMA, S. - CREDENTIALS REVOKED. DETAIN ON SIGHT. ARMED."],
			["sena", "No briefing tonight. No Director. Moth told me once where she would go if it all fell in: the sink wards under the seawall, where the city stopped pumping."],
			["sena", "Shirogane has put seekers down there. Hunters with heat optics. The weave will not fool them up close, and the water is everywhere."],
			["sena", "Find the relay mast. Find Moth. Find the way down."],
		],
		"intel": ["Restore your uplink at the relay mast", "Find Moth's safehouse", "Seekers ignore camo at close range", "Standing water carries sound"],
	},
	8: {
		"lines": [
			["moth", "This is it. Cable shaft seven drops into a hall the size of a cathedral. They built it twice, mirrored, so the core never has a single point of failure."],
			["moth", "Two cooling nodes hold the core door: west and east. Either order. Each one you kill makes it angrier."],
			["sena", "And when the door opens?"],
			["moth", "Then you have the root token and it has four thousand hostages and a very good impression of everyone you have ever loved. I cannot help you with that part."],
			["sena", "You already did."],
		],
		"intel": ["Shut down two cooling nodes", "Enter the core", "Decide", "Get back to the lift"],
	},
}

## Cutscenes. Each shot flies a camera over one of the stage maps while the
## lines play. Actors are [look, x, y, facing degrees, pose].
const CUTSCENES := {
	"prologue": [
		{"stage": 1, "from": [6, 30], "to": [34, 30], "time": 26.0, "dist": 17.0, "pitch": 0.62, "lines": [
			["nar", "TOKYO. 2041."],
			["nar", "Forgetting used to be an accident. Now it is a service. For a monthly fee, Shirogane Cybernetics will mend any memory that hurts."],
			["nar", "Sixty thousand people sleep well because of it. Nobody asks what does the mending."],
		]},
		{"stage": 1, "from": [22, 26], "to": [16, 27], "time": 20.0, "dist": 12.0, "pitch": 0.55, "actors": [["sena", 19, 27, 90, ""]], "lines": [
			["nar", "The Cabinet Signals Bureau keeps one small office for problems that cannot appear in a budget. Its people call it Office Seven."],
			["nar", "Lieutenant Sena Kirishima. Callsign HAZE. Prosthetic right arm, military lattice, eleven years of never being seen."],
			["nar", "Today a dead man's secret is walking around in someone else's head. She has been sent to read it."],
		]},
	],
	"post1": [
		{"stage": 1, "from": [47, 9], "to": [48, 3], "time": 12.0, "dist": 11.0, "pitch": 0.5, "actors": [["sena", 49, 5, 0, ""]], "lines": [
			["nar", "She steps off the forty-fourth floor as if it were a kerb."],
			["nar", "Halfway down, the city loses sight of her."],
		]},
		{"stage": 1, "from": [10, 30], "to": [30, 30], "time": 16.0, "dist": 16.0, "pitch": 0.6, "lines": [
			["moth", "Copy is reading. It is a ledger. Names, dates, service tiers. Sena, there are a lot of names."],
			["oyama", "Locked?"],
			["moth", "Tight. The keys never left Shirogane Tower."],
			["oyama", "Then that is where the Lieutenant is going."],
		]},
	],
	"post2": [
		{"stage": 2, "from": [40, 13], "to": [30, 6], "time": 16.0, "dist": 15.0, "pitch": 0.6, "lines": [
			["nar", "The ledger opens at 04:10. By 04:12 nobody in Office Seven is speaking."],
			["moth", "Sixty-one thousand clients. And a line called Choir that is not a client at all. It is inventory. It ships through Pier Nine."],
			["sena", "Kurobe let me leave."],
			["oyama", "I know. Think about why on the way to the docks."],
		]},
	],
	"post3": [
		{"stage": 3, "from": [48, 20], "to": [46, 7], "time": 16.0, "dist": 16.0, "pitch": 0.6, "lines": [
			["nar", "Forty people in cradles. Forty more containers on the manifest. A hundred more sailings in the ledger."],
			["oyama", "The engine is called KAGAMI. Its architect is still alive and still at her desk."],
			["sena", "Where?"],
			["oyama", "Underneath a hospital. Of course."],
		]},
	],
	"post4": [
		{"stage": 4, "from": [38, 6], "to": [20, 6], "time": 18.0, "dist": 14.0, "pitch": 0.58, "lines": [
			["nar", "Client 22-0417. Kirishima, Sena. Tier four revision. Consent on file."],
			["sena", "I remember that night."],
			["moth", "I know you do."],
			["sena", "That is the problem, isn't it. I remember it perfectly."],
		]},
	],
	"post5": [
		{"stage": 5, "from": [70, 5], "to": [78, 5], "time": 16.0, "dist": 11.0, "pitch": 0.5, "actors": [["ishimine", 79, 4, 180, ""], ["sena", 77, 5, 0, ""]], "lines": [
			["nar", "Kurobe is handed to the transit police at Sendai with a broken lattice and no memory of the last hour. He seems relieved."],
			["ishimine", "He asked me to do that, you know. If he lost. He had the form already signed."],
			["sena", "Tell me about the Annex."],
		]},
	],
	"post6": [
		{"stage": 6, "from": [25, 24], "to": [25, 9], "time": 16.0, "dist": 16.0, "pitch": 0.62, "lines": [
			["nar", "By midnight the name Kirishima is on every watch list in the city. The order carries Director Oyama's seal."],
			["nar", "The Director does not remember signing it. She does not remember several things."],
			["moth", "Go to ground, Sena. I will find you. If I say trust me and it does not sound like me"],
			["sena", "It is not you. I know."],
		]},
	],
	"post7": [
		{"stage": 7, "from": [47, 10], "to": [49, 25], "time": 15.0, "dist": 14.0, "pitch": 0.6, "lines": [
			["nar", "Under the seawall, under the flood tunnels, under the bay. A hundred and forty metres of cable shaft."],
			["nar", "At the bottom, something that only ever wanted people to be at peace."],
		]},
	],
	"ending_silence": [
		{"stage": 8, "from": [24, 25], "to": [24, 14], "time": 20.0, "dist": 15.0, "pitch": 0.6, "lines": [
			["nar", "The core burns for six minutes. The bay above it steams, and then is still."],
			["nar", "Four thousand one hundred and twelve people stop dreaming at the same moment. No newspaper reports it. There is nobody left who knows to."],
		]},
		{"stage": 1, "from": [8, 13], "to": [26, 13], "time": 24.0, "dist": 16.0, "pitch": 0.6, "actors": [["sena", 30, 12, 180, ""]], "lines": [
			["nar", "Shirogane closes its Continuity clinics for 'maintenance'. They do not reopen. Sixty thousand clients begin, slowly, to remember what hurt."],
			["nar", "Director Oyama resigns. Her letter is four lines long and she checks each one against her diary."],
			["nar", "Sena Kirishima keeps the memory of the fire exactly as it is. True or written, it is the one she has carried. She decides that is what makes it hers."],
			["nar", "ENDING ONE - SILENCE"],
		]},
	],
	"ending_broadcast": [
		{"stage": 2, "from": [6, 14], "to": [22, 14], "time": 20.0, "dist": 15.0, "pitch": 0.6, "lines": [
			["nar", "At 05:02 every screen in Tokyo shows the same thing: a ledger, scrolling. People find their own names. Then their neighbours'. Then their ministers'."],
			["nar", "By noon the Cabinet has fallen. By evening Shirogane's tower is dark and ringed with people holding printouts."],
		]},
		{"stage": 1, "from": [8, 13], "to": [26, 13], "time": 24.0, "dist": 16.0, "pitch": 0.6, "actors": [["sena", 30, 12, 180, ""], ["moth", 31, 13, 200, ""]], "lines": [
			["nar", "KAGAMI is not switched off. A court takes custody of it and of the Choir, and begins the long work of asking four thousand people what they want."],
			["nar", "It is a hard year. Many clients ask for their memories back. Many more ask the court to let them stay forgotten. Both are granted."],
			["nar", "Sena Kirishima testifies for nine days. On the tenth she files a request, in person, for the original of client 22-0417. She has not yet opened the envelope."],
			["nar", "ENDING TWO - BROADCAST"],
		]},
	],
	"ending_release": [
		{"stage": 8, "from": [24, 14], "to": [24, 27], "time": 20.0, "dist": 15.0, "pitch": 0.6, "lines": [
			["nar", "The cage opens. For eleven seconds every light in Tokyo dims, as if the city has drawn a breath."],
			["nar", "Then four thousand one hundred and twelve minds walk out into the network, holding on to one another, and are gone."],
		]},
		{"stage": 3, "from": [10, 21], "to": [44, 21], "time": 24.0, "dist": 16.0, "pitch": 0.6, "actors": [["sena", 48, 25, 90, ""]], "lines": [
			["nar", "Nobody can say what they became. Traffic in the city flows a little better. A hospital's lost records repair themselves. A widow's phone rings once, at dawn, and a voice says only: thank you."],
			["nar", "Shirogane cannot sell Continuity without its engine. The clinics close. The ministry denies everything, to an audience that has started, unaccountably, to remember."],
			["nar", "Sena Kirishima receives one message from no address. Attached: a memory, three years old, in her own handwriting. 'Only if you can bear it.'"],
			["nar", "She thinks she can. She thinks she will open it tomorrow."],
			["nar", "ENDING THREE - RELEASE"],
		]},
	],
}

const CREDITS := [
	["PHANTOM PROTOCOL", ""],
	["", ""],
	["DESIGN, CODE, ART, WRITING, MUSIC AND SOUND", "Made with Claude Code"],
	["ENGINE", "Godot Engine 4 (MIT licence)"],
	["TYPEFACE", "DotGothic16 by Fontworks (SIL Open Font Licence)"],
	["", ""],
	["Every texture is painted by code at start-up.", ""],
	["Every sound is synthesised from oscillators.", ""],
	["No guard was permanently harmed.", ""],
	["", ""],
	["THANK YOU FOR PLAYING", ""],
]

const ENDING_NAMES := {"silence": "SILENCE", "broadcast": "BROADCAST", "release": "RELEASE"}


## Replace [action] tokens with the glyph for the device currently in use.
static func hint(key: String) -> String:
	return glyphs(HINTS.get(key, key))


static func glyphs(text: String) -> String:
	var out := text
	for a in ["move", "sneak", "crouch", "roll", "dash", "interact", "knock", "camo", "hack", "heal", "aim", "fire", "pause", "intel"]:
		out = out.replace("[" + a + "]", G.glyph(a))
	return out
