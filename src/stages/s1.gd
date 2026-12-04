extends RefCounted
## Stage 1 - RAINLINE. Kabuto Ward backstreets at night, in the rain.
## Teaches: movement, crouch and cover, vision cones, takedowns, knocking,
## vents, the sidearm. One objective (the dead drop), then extraction by boat.

const DATA := {
	"id": 1,
	"code": "RAINLINE",
	"place": "KABUTO WARD 11 - BACKSTREETS",
	"time": "02:14",
	"theme": "street",
	"music": "infil_a",
	"ambience": {"rain": 0.8, "city": 0.35},
	"par": 420.0,
	"floors": {"1": "wood", "2": "wood"},
	"kit": {"gun": true, "camo": false, "dive": false, "blind": false, "ammo": 6, "gel": 1},
	"start": "A", "start_dir": -90,
	# MAP-BEGIN
	"map": [
		# 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 
		"H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H H w w w H ",  # 0
		"H H H H H H H3H H H H H H H H H H1H H H H H H H2H H H H H H H4H H H H H H H w w w H ",  # 1
		"H # # # # # # # # # # # # W W W W W W W W W W W W W # # # # #T# # # # # # # w w w H ",  # 2
		"H q ; ; ; ; ; ; ; # v . # ; ; ; = = ; ; ; ; ; ; ; ; # 1t1 1 1 1 d d # . . . w w w H ",  # 3
		"H ; ; d d ; ; ; ; # . . ;C; ;d; ; ; ~ ; ; ; ; ; ;e; # 1 1 1 1 1 1 1 # . . . w w w H ",  # 4
		"H ; ; ; ; ; ;m; ; # .c. ; ; ; ; = ; ; ; ; p ;h; ; ; # 1 1 1 1 1 1 1 # . .j. w w w H ",  # 5
		"H ; ; ; ; ; ; ; ; D . . # ; ; ; = = ; ; ; p ; ; ; ; D 1 1 1 1 1 1 1 # ~ . . w w w H ",  # 6
		"H ; ; ; ; ; d d ; # . ~ # ; ; ; ; ; ; ; ; ; = = ; ; # 1 1 1 1 1 1 1 LX. . . w w w H ",  # 7
		"H ; ;u; ; ; ; ; ; # ~ . # ; ;g; ; ; ; ~ ; ; ; ; ;f; # = = 1 1 1 1 1 # . . . w w w H ",  # 8
		"H ; ; ; ; ; ; ; ; # . . # ; ; ; ; ; ; ; ; ; ; ; ; ; # # # # # # # # # . . = w w w H ",  # 9
		"H M M5M D M M M M # . . # # #6# # # ^ # # # #7# # # W W W W8W W W W M . . . w w w H ",  # 10
		"H , , , , ,a, , , , , , , , , , , , , , , , , , , , , , , , ,b, , , M . ~ . w w w H ",  # 11
		"H .p. . . . . c c . . . . . c c . . . . . . . . . . . . . . . . . . LY. . . w w w H ",  # 12
		"H . .o: . : . : . : . : . : . : . : . : . : c c . : . : . : . : .n: M = . . w w w H ",  # 13
		"H , , , , , , , , , , , , , , , , , , , , , , , , , , , , , , , , , M . . . w w w H ",  # 14
		"H # # . . # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # . .k. w w w H ",  # 15
		"H # # . . # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # . . q w w w H ",  # 16
		"H # # . ~ # ; ; ; ;r; #                                             # 2 2 2 w w w H ",  # 17
		"H # # . . ^ ; ; = ; ; #                                             # 2 2 2 w w w H ",  # 18
		"H # # . = # ; ; ;s; ; #                                             # 2 2Z2 w wBw H ",  # 19
		"H # # .A. # ; ; ; ; ; #                                             # 2 2 2 w w w H ",  # 20
		"H # # . . # # # # # # #                                             # # # # w w w H ",  # 21
		"H # # # # #                                                                 w w w H ",  # 22
	],
	# MAP-END
	"guards": [
		{"route": "ab", "pause": 2.5},
		{"route": "c", "dir": -90},
		{"route": "defg", "pause": 1.2},
		{"route": "h", "dir": 180, "scan": [180, 90, 180, 270]},
		{"route": "jk", "pause": 2.0},
		{"route": "m", "dir": 90, "scan": [90, 60, 120]},
		{"route": "n", "dir": 180, "scan": [180, 150, 210]},
	],
	"terminals": [
		{"at": "T", "id": "drop", "label": "DEAD DROP", "hold": 2.2, "objective": "wafer"},
	],
	"pickups": [
		{"at": "u", "kind": "ammo"},
		{"at": "r", "kind": "gel"},
		{"at": "s", "kind": "shard", "id": "1a"},
		{"at": "t", "kind": "shard", "id": "1b"},
	],
	"objectives": [
		{"id": "wafer", "text": "Recover the data wafer from the dead drop", "at": "T", "kind": "terminal"},
		{"id": "exit", "text": "Reach the canal dock and extract", "at": "Z", "kind": "exit"},
	],
	"reinforce": {"at": ["p", "o"], "waves": 1},
	"lights": [
		[[4, 6], "warm", 9.0, 0.95],
		[[19, 5], "cool", 11.0, 0.75],
		[[23, 4], "amber", 5.0, 0.7, 1.2],
		[[30, 5], "warm", 8.5, 0.95],
		[[36, 8], "teal", 7.5, 0.5],
		[[36, 14], "sodium", 8.0, 0.75],
		[[8, 18], "cool", 6.5, 0.5],
		[[3, 18], "sodium", 7.0, 0.7],
	],
	"props": [
		[[8, 11], "lamp"], [[16, 11], "lamp"], [[26, 11], "lamp"],
		[[3, 14], "lamp"], [[12, 14], "lamp"], [[21, 14], "lamp"], [[30, 14], "lamp"],
		["5", "sign", "ラーメン", "amber"],
		["6", "sign", "質", "red"],
		["7", "sign", "電脳修理", "teal"],
		["8", "sign", "薬", "green"],
		["1", "banner", "義体整備", "amber"],
		["2", "banner", "白銀電子", "blue"],
		["3", "banner", "酒", "red"],
		["4", "banner", "金融", "amber"],
		["B", "boat"],
		["Z", "exit"],
		[[2, 9], "cable", [9, 16], 5.5],
		[[14, 9], "cable", [14, 16], 6.0],
		[[25, 9], "cable", [28, 16], 5.5],
	],
	"events": [
		{"on": "start", "do": [["radio", "s1_start"], ["hint", "move"]]},
		{"on": "near:a:9", "do": [["hint", "cones"]]},
		{"on": "near:c:7", "do": [["hint", "takedown"]]},
		{"on": "near:C:3", "do": [["checkpoint"], ["radio", "s1_yard"]]},
		{"on": "obj:wafer", "do": [["unlock", "X"], ["unlock", "Y"], ["radio", "s1_wafer"], ["tense"],
			["spawn", {"route": "pa", "pause": 1.0, "temp": false}], ["spawn", {"route": "ob", "pause": 1.5, "temp": false}]]},
		{"on": "near:X:3", "do": [["radio", "s1_gate"]]},
	],
}
