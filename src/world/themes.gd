class_name Themes
## Visual themes: which atlas textures, light and weather each district uses.
## Wall entries are [lower texture, upper trim texture, top texture].

const DATA := {
	"street": {
		"f1": "asphalt", "f2": "sidewalk", "f3": "asphalt_line_h", "f4": "concrete",
		"w1": ["wall_conc", "up_pipe", "roof"],
		"w2": ["wall_brick", "up_window_dark", "roof_b"],
		"w3": ["shutter", "up_conc", "roof"],
		"tall": ["wall_conc_b", "tower_win", "roof"], "tall_h": 9.0,
		"tall2": ["shutter", "up_window", "roof_b"], "tall2_h": 7.0,
		"low": ["crate", "crate_top"], "low2": ["crate_metal", "crate_metal_top"],
		"ambient": Color(0.20, 0.27, 0.28), "sun": Color(0.10, 0.14, 0.16),
		"fog": Color("0b1415"), "fog_near": 21.0, "fog_far": 44.0,
		"rain": 1.0, "wet": 1.0, "bg": Color("070d0e"),
		"guard": "patrol",
	},
	# Daytime downtown at street level: raw grey concrete under flat haze, no
	# rain. Buildings are true scale (a storey is 2.5 m, two to five storeys)
	# and each one keeps a single facade type, so the street reads as separate
	# blocks of different shapes. Colour is rationed to a few signs and people.
	# A wall entry may list several textures to pick among.
	"tokyo_day": {
		"f1": "concrete", "f2": "sidewalk", "f3": "marble", "f4": "carpet",
		"w1": ["wall_conc", "up_conc", "roof"],
		"w2": [["bru_lo_shop", "bru_lo_shop", "bru_lo_wall", "bru_lo_shutter"], "bru_band", "roof_conc"],
		"w3": ["wall_office", "up_office", "roof"],
		"tall": [["bru_lo_shop", "bru_lo_wall", "bru_lo_shutter", "bru_lo_wall"], ["bru_ribbon", "bru_loggia", "bru_wall", "bru_grid", "bru_slit", "bru_loggia", "bru_ribbon"], "roof_conc"], "tall_h": 9.5,
		"tall2": [["bru_lo_wall", "bru_lo_shutter", "bru_lo_shop"], ["bru_grid", "bru_ribbon", "bru_loggia", "bru_wall", "bru_ribbon", "bru_slit"], "roof_conc"], "tall2_h": 7.0,
		"storey": 2.5, "tall_vary": true, "street_dress": true,
		"low": ["crate", "crate_top"], "low2": ["crate_metal", "crate_metal_top"],
		# after dark now: blue-violet dusk, the market lit by its own lamps
		"ambient": Color(0.25, 0.25, 0.42), "sun": Color(0.15, 0.13, 0.27),
		"fog": Color("17152e"), "fog_near": 22.0, "fog_far": 50.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("121026"), "outdoor": true,
		"guard": "corp",
	},
	# VR training space: bare panels and grid light, nothing dressed.
	"vr": {
		"f1": "metal_floor", "f2": "marble_dark", "f3": "concrete", "f4": "carpet",
		"w1": ["wall_server", "up_conc", "roof_b"],
		"w2": ["wall_metal", "up_metal", "roof"],
		"w3": ["wall_glass", "up_glass", "roof"],
		"tall": ["wall_metal", "up_metal", "roof"], "tall_h": 5.0,
		"tall2": ["wall_server", "up_conc", "roof_b"], "tall2_h": 4.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["crate", "crate_top"],
		"ambient": Color(0.30, 0.40, 0.42), "sun": Color(0.0, 0.0, 0.0),
		"fog": Color("061012"), "fog_near": 24.0, "fog_far": 50.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("030708"),
		"guard": "lab",
	},
	"tower": {
		"f1": "carpet", "f2": "marble_dark", "f3": "marble", "f4": "metal_floor",
		"w1": ["wall_office", "up_office", "roof"],
		"w2": ["wall_glass", "up_glass", "roof"],
		"w3": ["wall_server", "up_conc", "roof_b"],
		"tall": ["wall_glass", "tower_win_b", "roof"], "tall_h": 7.0,
		"tall2": ["wall_office", "up_office", "roof"], "tall2_h": 5.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["crate", "crate_top"],
		"ambient": Color(0.22, 0.27, 0.27), "sun": Color(0.0, 0.0, 0.0),
		"fog": Color("0a1213"), "fog_near": 22.0, "fog_far": 46.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("05090a"),
		"guard": "corp",
	},
	"port": {
		"f1": "concrete", "f2": "hazard", "f3": "asphalt", "f4": "wood",
		"w1": ["wall_metal", "up_metal", "roof"],
		"w2": ["wall_conc", "up_pipe", "roof_b"],
		"w3": ["shutter", "up_metal", "roof"],
		"tall": ["wall_metal", "up_metal", "roof"], "tall_h": 7.0,
		"tall2": ["wall_conc_b", "tower_win", "roof"], "tall2_h": 8.0,
		"low": ["crate", "crate_top"], "low2": ["crate_metal", "crate_metal_top"],
		"ambient": Color(0.17, 0.23, 0.25), "sun": Color(0.08, 0.11, 0.13),
		"fog": Color("0c1719"), "fog_near": 20.0, "fog_far": 42.0,
		"rain": 0.6, "wet": 0.7, "bg": Color("060c0e"),
		"guard": "dock",
	},
	"lab": {
		"f1": "tile_lab", "f2": "metal_floor", "f3": "concrete", "f4": "marble_dark",
		"w1": ["wall_lab", "up_lab", "roof"],
		"w2": ["wall_tile", "up_pipe", "roof"],
		"w3": ["wall_server", "up_lab", "roof_b"],
		"tall": ["wall_pipes", "up_pipe", "roof"], "tall_h": 5.0,
		"tall2": ["wall_lab", "up_lab", "roof"], "tall2_h": 5.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["bed", "bed"],
		"ambient": Color(0.19, 0.27, 0.24), "sun": Color(0.0, 0.0, 0.0),
		"fog": Color("08130f"), "fog_near": 22.0, "fog_far": 44.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("040907"),
		"guard": "lab",
	},
	"train": {
		"f1": "train_floor", "f2": "metal_floor", "f3": "carpet", "f4": "hazard",
		"w1": ["wall_train", "up_train", "roof"],
		"w2": ["wall_metal", "up_metal", "roof_b"],
		"w3": ["wall_server", "up_train", "roof"],
		"tall": ["wall_metal", "up_metal", "roof"], "tall_h": 3.0,
		"tall2": ["wall_train", "up_train", "roof"], "tall2_h": 3.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["crate", "crate_top"],
		"ambient": Color(0.22, 0.27, 0.28), "sun": Color(0.05, 0.07, 0.08),
		"fog": Color("0a1314"), "fog_near": 22.0, "fog_far": 44.0,
		"rain": 0.3, "wet": 0.0, "bg": Color("050a0b"),
		"guard": "corp",
	},
	"ministry": {
		"f1": "marble", "f2": "marble_dark", "f3": "carpet", "f4": "metal_floor",
		"w1": ["wall_gov", "up_gov", "roof"],
		"w2": ["wall_office", "up_office", "roof"],
		"w3": ["wall_server", "up_gov", "roof_b"],
		"tall": ["wall_gov", "up_gov", "roof"], "tall_h": 6.0,
		"tall2": ["wall_glass", "up_glass", "roof"], "tall2_h": 5.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["crate", "crate_top"],
		"ambient": Color(0.20, 0.26, 0.24), "sun": Color(0.0, 0.0, 0.0),
		"fog": Color("09120f"), "fog_near": 22.0, "fog_far": 46.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("040806"),
		"guard": "ministry",
	},
	"slum": {
		"f1": "dirt", "f2": "wood", "f3": "concrete", "f4": "tatami",
		"w1": ["wall_slum", "up_slum", "roof_b"],
		"w2": ["wall_wood", "up_slum", "roof"],
		"w3": ["wall_brick", "up_window", "roof"],
		"tall": ["wall_slum", "tower_win", "roof"], "tall_h": 8.0,
		"tall2": ["wall_conc_b", "up_window", "roof_b"], "tall2_h": 6.0,
		"low": ["crate", "crate_top"], "low2": ["crate_metal", "crate_metal_top"],
		"ambient": Color(0.19, 0.24, 0.24), "sun": Color(0.09, 0.12, 0.13),
		"fog": Color("0b1513"), "fog_near": 20.0, "fog_far": 42.0,
		"rain": 1.0, "wet": 1.0, "bg": Color("060c0b"),
		"guard": "seeker",
	},
	"core": {
		"f1": "marble_dark", "f2": "grate", "f3": "marble", "f4": "metal_floor",
		"w1": ["wall_gov", "up_gov", "roof"],
		"w2": ["stone_tree", "up_gov", "roof"],
		"w3": ["wall_server", "up_gov", "roof_b"],
		"tall": ["wall_gov", "wall_gov", "roof"], "tall_h": 9.0,
		"tall2": ["stone_tree", "wall_gov", "roof"], "tall2_h": 9.0,
		"low": ["crate_metal", "crate_metal_top"], "low2": ["crate", "crate_top"],
		"ambient": Color(0.14, 0.24, 0.22), "sun": Color(0.0, 0.0, 0.0),
		"fog": Color("06140f"), "fog_near": 20.0, "fog_far": 42.0,
		"rain": 0.0, "wet": 0.0, "bg": Color("030806"),
		"guard": "ministry",
	},
}

const LIGHT_COLORS := {
	"warm": Color(1.0, 0.78, 0.48),
	"sodium": Color(1.0, 0.66, 0.30),
	"cool": Color(0.62, 0.86, 0.92),
	"teal": Color(0.35, 0.95, 0.82),
	"green": Color(0.50, 1.0, 0.62),
	"white": Color(0.92, 0.96, 0.88),
	"red": Color(1.0, 0.25, 0.18),
	"blue": Color(0.40, 0.56, 1.0),
	"amber": Color(1.0, 0.70, 0.25),
	"violet": Color(0.62, 0.50, 1.0),
}


static func light_color(v: Variant) -> Color:
	if v is Color:
		return v
	return LIGHT_COLORS.get(String(v), Color.WHITE)
