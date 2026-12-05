class_name Tex
## Procedural texture atlas. Every surface in the game is painted here at
## start-up, pixel by pixel, from a small muted palette. Nothing is imported,
## so the look stays cohesive and the art is entirely original.

const CELL := 32
const COLS := 16
const SIZE := CELL * COLS

static var image: Image
static var texture: ImageTexture
static var ids := {}
static var _next := 0
static var _rng := RandomNumberGenerator.new()
static var _im: Image

# Palette ------------------------------------------------------------------
const K_BLACK := Color("0c1312")
const K_SHADOW := Color("172221")
const K_ASPHALT := Color("2a3130")
const K_CONC_D := Color("454b45")
const K_CONC := Color("666c62")
const K_CONC_L := Color("8a8f80")
const K_BONE := Color("c4c2ad")
const K_TEAL_D := Color("1c3838")
const K_TEAL := Color("36625e")
const K_TEAL_L := Color("5a9a8e")
const K_GREEN_D := Color("2f4031")
const K_GREEN := Color("55704f")
const K_GREEN_L := Color("86a379")
const K_RUST_D := Color("4f2f24")
const K_RUST := Color("7d4a33")
const K_OCHRE := Color("a3863c")
const K_BLUE := Color("3b5578")
const K_RED := Color("9c382f")
const K_AMBER := Color("d89a3c")
const K_GLOW := Color("9fe0c8")
const K_STEEL_D := Color("333c3b")
const K_STEEL := Color("4d5957")
const K_STEEL_L := Color("73807b")


static func build() -> void:
	if texture != null:
		return
	image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 0, 1, 1))
	_rng.seed = 19980903
	_paint_all()
	texture = ImageTexture.create_from_image(image)


## UV rectangle of a named cell (slightly inset so neighbours never bleed).
static func uv(name: String) -> Rect2:
	var i: int = ids.get(name, 0)
	var x := float(i % COLS) * CELL
	var y := float(i / COLS) * CELL
	var e := 0.08
	return Rect2((x + e) / SIZE, (y + e) / SIZE, (CELL - 2.0 * e) / SIZE, (CELL - 2.0 * e) / SIZE)


static func has(name: String) -> bool:
	return ids.has(name)


# Painter primitives -------------------------------------------------------

static func _begin(seed_text: String) -> void:
	_im = Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	_rng.seed = hash(seed_text)


static func _end(name: String) -> void:
	var i := _next
	_next += 1
	ids[name] = i
	image.blit_rect(_im, Rect2i(0, 0, CELL, CELL), Vector2i((i % COLS) * CELL, (i / COLS) * CELL))


static func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < CELL and y < CELL:
		_im.set_pixel(x, y, c)


static func _gp(x: int, y: int) -> Color:
	return _im.get_pixel(clampi(x, 0, CELL - 1), clampi(y, 0, CELL - 1))


static func _mix(x: int, y: int, c: Color, a: float) -> void:
	if x >= 0 and y >= 0 and x < CELL and y < CELL:
		var o := _im.get_pixel(x, y)
		_im.set_pixel(x, y, Color(lerpf(o.r, c.r, a), lerpf(o.g, c.g, a), lerpf(o.b, c.b, a), o.a))


## Mark a rectangle as self-lit: the world shader reads alpha ~0.8 as "glows".
static func _emit(x: int, y: int, w: int, h: int, min_lum := 0.0) -> void:
	for j in h:
		for i in w:
			var px := x + i
			var py := y + j
			if px >= 0 and py >= 0 and px < CELL and py < CELL:
				var o := _im.get_pixel(px, py)
				if o.get_luminance() >= min_lum:
					_im.set_pixel(px, py, Color(o.r, o.g, o.b, 0.8))


static func _vary(c: Color, amt: float) -> Color:
	var v := 1.0 + _rng.randf_range(-amt, amt)
	return Color(c.r * v, c.g * v, c.b * v, c.a)


static func _fill(c: Color, vary := 0.06) -> void:
	for y in CELL:
		for x in CELL:
			_im.set_pixel(x, y, _vary(c, vary))


static func _rect(x: int, y: int, w: int, h: int, c: Color, vary := 0.0) -> void:
	for j in h:
		for i in w:
			_px(x + i, y + j, _vary(c, vary) if vary > 0.0 else c)


static func _frame(x: int, y: int, w: int, h: int, c: Color) -> void:
	for i in w:
		_px(x + i, y, c)
		_px(x + i, y + h - 1, c)
	for j in h:
		_px(x, y + j, c)
		_px(x + w - 1, y + j, c)


static func _hline(y: int, c: Color, a := 1.0, x0 := 0, x1 := CELL) -> void:
	for x in range(x0, x1):
		_mix(x, y, c, a)


static func _vline(x: int, c: Color, a := 1.0, y0 := 0, y1 := CELL) -> void:
	for y in range(y0, y1):
		_mix(x, y, c, a)


## Bevel: light on the top/left edge, dark on the bottom/right edge.
static func _bevel(x: int, y: int, w: int, h: int, a := 0.25) -> void:
	for i in w:
		_mix(x + i, y, Color.WHITE, a)
		_mix(x + i, y + h - 1, Color.BLACK, a * 1.4)
	for j in h:
		_mix(x, y + j, Color.WHITE, a * 0.7)
		_mix(x + w - 1, y + j, Color.BLACK, a)


static func _blotch(c: Color, n: int, rmin: float, rmax: float, a: float) -> void:
	for k in n:
		var cx := _rng.randf_range(0, CELL)
		var cy := _rng.randf_range(0, CELL)
		var r := _rng.randf_range(rmin, rmax)
		for y in range(int(cy - r), int(cy + r) + 1):
			for x in range(int(cx - r), int(cx + r) + 1):
				var d := Vector2(x - cx, y - cy).length() / r
				if d < 1.0:
					_mix(posmod(x, CELL), posmod(y, CELL), c, a * (1.0 - d * d) * _rng.randf_range(0.5, 1.0))


## Vertical drips, the water-stain language of the whole city.
static func _streaks(c: Color, n: int, a: float, lmin := 6, lmax := 22, y0 := 0) -> void:
	for k in n:
		var x := _rng.randi_range(0, CELL - 1)
		var y := y0 + _rng.randi_range(0, 4)
		var l := _rng.randi_range(lmin, lmax)
		for j in l:
			_mix(x, y + j, c, a * (1.0 - float(j) / l))
			if _rng.randf() < 0.25:
				_mix(x + 1, y + j, c, a * 0.4 * (1.0 - float(j) / l))


static func _speck(c: Color, n: int, a: float) -> void:
	for k in n:
		_mix(_rng.randi_range(0, CELL - 1), _rng.randi_range(0, CELL - 1), c, a * _rng.randf_range(0.4, 1.0))


static func _grad(top: float, bottom: float) -> void:
	for y in CELL:
		var m := lerpf(top, bottom, float(y) / (CELL - 1))
		for x in CELL:
			var o := _im.get_pixel(x, y)
			_im.set_pixel(x, y, Color(o.r * m, o.g * m, o.b * m, o.a))


static func _crack(n: int, c: Color, a: float) -> void:
	for k in n:
		var x := _rng.randf_range(2, CELL - 2)
		var y := _rng.randf_range(2, CELL - 2)
		var ang := _rng.randf_range(0, TAU)
		for s in _rng.randi_range(5, 14):
			_mix(int(x), int(y), c, a)
			ang += _rng.randf_range(-0.6, 0.6)
			x += cos(ang)
			y += sin(ang)


static func _rivets(points: Array, a := 0.35) -> void:
	for p in points:
		_mix(p[0], p[1], Color.WHITE, a)
		_mix(p[0] + 1, p[1] + 1, Color.BLACK, a)


## A block of pseudo-glyph strokes: reads as worn printed labelling.
static func _label(x: int, y: int, w: int, h: int, c: Color, a := 0.8) -> void:
	var cx := x
	while cx < x + w - 2:
		for j in h:
			for i in 3:
				if _rng.randf() < 0.55:
					_mix(cx + i, y + j, c, a)
		cx += 4


static func _window(x: int, y: int, w: int, h: int, lit: bool, warm := false) -> void:
	_rect(x, y, w, h, K_BLACK)
	if lit:
		var c := Color("b9c79a") if not warm else Color("d6b56a")
		_rect(x + 1, y + 1, w - 2, h - 2, c, 0.08)
		for j in range(1, h - 1):
			_mix(x + 1, y + j, K_BLACK, 0.25)
		# blinds / silhouettes
		for j in range(2, h - 1, 2):
			_hline(y + j, K_GREEN_D, 0.25, x + 1, x + w - 1)
		_vline(x + w / 2, K_BLACK, 0.8, y, y + h)
		_emit(x + 1, y + 1, w - 2, h - 2, 0.3)
		return
	else:
		_rect(x + 1, y + 1, w - 2, h - 2, K_TEAL_D, 0.1)
		_mix(x + 2, y + 2, K_TEAL_L, 0.35)
		_mix(x + 3, y + 2, K_TEAL_L, 0.2)
	_vline(x + w / 2, K_BLACK, 0.8, y, y + h)


const B_CONC := Color("787873")
const B_CONC_D := Color("5b5c58")
const B_CONC_L := Color("93928b")


## Board-marked concrete: pour lines, tie holes, rain and rust streaks.
static func _bru_base(c: Color) -> void:
	_fill(c, 0.045)
	_blotch(c.darkened(0.2), 4, 4, 10, 0.25)
	_blotch(c.lightened(0.15), 3, 3, 8, 0.18)
	for y in [0, 16]:
		_hline(y, K_SHADOW, 0.3)
		_hline(y + 1, Color.WHITE, 0.08)
	for y in [8, 24]:
		_hline(y, K_SHADOW, 0.1)
	_vline(0, K_SHADOW, 0.18)
	for p in [[5, 4], [21, 4], [5, 20], [21, 20]]:
		_mix(p[0], p[1], K_SHADOW, 0.45)
	_streaks(K_SHADOW, 5, 0.28)
	_streaks(K_RUST_D, 2, 0.3, 5, 14)


## One invented character: a few bars and a box inside a square.
static func _glyph(x: int, y: int, sz: int, c: Color) -> void:
	var e := sz - 1
	for k in _rng.randi_range(2, 3):
		var yy := y + _rng.randi_range(0, e)
		_hline(yy, c, 1.0, x + _rng.randi_range(0, 1), x + sz - _rng.randi_range(0, 1))
	for k in _rng.randi_range(1, 2):
		var xx := x + _rng.randi_range(0, e)
		_vline(xx, c, 1.0, y + _rng.randi_range(0, 2), y + sz)
	if _rng.randf() < 0.5:
		_frame(x + _rng.randi_range(0, 2), y + _rng.randi_range(0, 2), sz / 2 + 1, sz / 2 + 1, c)
	else:
		_px(x + e, y + e, c)
		_px(x, y + e, c)


# The atlas ----------------------------------------------------------------

static func _paint_all() -> void:
	# 0: plain white, used by vertex-coloured geometry
	_begin("white"); _fill(Color.WHITE, 0.0); _end("white")
	_begin("black"); _fill(K_BLACK, 0.0); _end("black")

	# ---- floors
	_begin("asphalt")
	_fill(K_ASPHALT, 0.10)
	_speck(K_CONC, 40, 0.25)
	_speck(K_BLACK, 50, 0.5)
	_blotch(K_BLACK, 3, 4, 9, 0.3)
	_blotch(K_TEAL_D, 2, 5, 10, 0.25)
	_crack(2, K_BLACK, 0.6)
	_end("asphalt")

	_begin("asphalt_line")
	_fill(K_ASPHALT, 0.10)
	_speck(K_BLACK, 50, 0.5)
	_rect(13, 0, 6, CELL, K_BONE, 0.08)
	_speck(K_ASPHALT, 46, 0.9)
	_blotch(K_ASPHALT, 4, 2, 5, 0.6)
	_end("asphalt_line")

	_begin("asphalt_line_h")
	_fill(K_ASPHALT, 0.10)
	_speck(K_BLACK, 50, 0.5)
	_rect(0, 13, CELL, 5, K_BONE, 0.08)
	_speck(K_ASPHALT, 46, 0.9)
	_blotch(K_ASPHALT, 4, 2, 5, 0.6)
	_end("asphalt_line_h")

	_begin("puddle")
	_fill(K_ASPHALT, 0.10)
	_speck(K_BLACK, 40, 0.5)
	_blotch(Color("0d1d1f"), 5, 6, 12, 0.95)
	_blotch(K_TEAL_D, 4, 3, 7, 0.5)
	for k in 7:
		var py := _rng.randi_range(4, CELL - 5)
		var px := _rng.randi_range(4, CELL - 12)
		_hline(py, K_TEAL_L, 0.35, px, px + _rng.randi_range(3, 7))
	_end("puddle")

	_begin("asphalt_cross")
	_fill(K_ASPHALT, 0.10)
	_speck(K_BLACK, 50, 0.5)
	for i in 4:
		_rect(0, 2 + i * 8, CELL, 4, K_BONE, 0.08)
	_speck(K_ASPHALT, 70, 0.9)
	_blotch(K_ASPHALT, 5, 2, 5, 0.6)
	_end("asphalt_cross")

	_begin("sidewalk")
	_fill(K_CONC, 0.07)
	_blotch(K_CONC_D, 4, 3, 8, 0.3)
	_blotch(K_GREEN_D, 2, 3, 6, 0.2)
	for i in [0, 16]:
		_hline(i, K_CONC_D, 0.8)
		_vline(i, K_CONC_D, 0.8)
		_hline(i + 1, K_CONC_L, 0.3)
		_vline(i + 1, K_CONC_L, 0.3)
	_speck(K_SHADOW, 20, 0.5)
	_end("sidewalk")

	_begin("concrete")
	_fill(K_CONC_D.lerp(K_CONC, 0.45), 0.07)
	_blotch(K_SHADOW, 4, 4, 10, 0.28)
	_blotch(K_CONC_L, 3, 3, 7, 0.14)
	_hline(0, K_SHADOW, 0.7)
	_vline(0, K_SHADOW, 0.7)
	_crack(2, K_SHADOW, 0.6)
	_speck(K_SHADOW, 24, 0.5)
	_end("concrete")

	_begin("metal_floor")
	_fill(K_STEEL, 0.05)
	_blotch(K_STEEL_D, 4, 4, 9, 0.3)
	for i in [0, 16]:
		_hline(i, K_SHADOW, 0.9)
		_vline(i, K_SHADOW, 0.9)
		_hline(i + 1, K_STEEL_L, 0.4)
		_vline(i + 1, K_STEEL_L, 0.4)
	_rivets([[3, 3], [12, 3], [3, 12], [12, 12], [19, 3], [28, 3], [19, 12], [28, 12], [3, 19], [12, 19], [3, 28], [12, 28], [19, 19], [28, 19], [19, 28], [28, 28]])
	_streaks(K_RUST, 3, 0.25, 4, 9)
	_end("metal_floor")

	_begin("grate")
	_fill(K_BLACK, 0.0)
	for y in CELL:
		for x in CELL:
			if x % 4 == 0 or y % 4 == 0:
				_px(x, y, _vary(K_STEEL, 0.08))
			elif x % 4 == 1 or y % 4 == 1:
				_px(x, y, _vary(K_STEEL_D, 0.08))
	_frame(0, 0, CELL, CELL, K_STEEL_L)
	_frame(1, 1, CELL - 2, CELL - 2, K_STEEL_D)
	_end("grate")

	_begin("tile_lab")
	_fill(Color("8fa193"), 0.04)
	for i in [0, 8, 16, 24]:
		_hline(i, Color("5d6f66"), 0.8)
		_vline(i, Color("5d6f66"), 0.8)
	_blotch(K_GREEN_D, 3, 3, 7, 0.18)
	_blotch(K_BONE, 3, 2, 5, 0.15)
	_speck(K_SHADOW, 12, 0.4)
	_end("tile_lab")

	_begin("carpet")
	_fill(Color("223a3b"), 0.05)
	for y in CELL:
		for x in CELL:
			if (x + y) % 4 == 0:
				_mix(x, y, K_TEAL, 0.22)
			if (x - y + 64) % 8 == 0:
				_mix(x, y, K_BLACK, 0.2)
	_end("carpet")

	_begin("marble")
	_fill(Color("6c756a"), 0.03)
	_blotch(K_CONC_L, 5, 4, 10, 0.2)
	_crack(4, K_BONE, 0.35)
	_crack(3, K_GREEN_D, 0.4)
	_frame(0, 0, CELL, CELL, Color("434c45"))
	_hline(1, K_BONE, 0.2)
	_vline(1, K_BONE, 0.2)
	_end("marble")

	_begin("marble_dark")
	_fill(Color("2c3a36"), 0.04)
	_blotch(K_TEAL, 4, 4, 9, 0.16)
	_crack(4, K_TEAL_L, 0.3)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_hline(1, K_TEAL_L, 0.15)
	_end("marble_dark")

	_begin("wood")
	_fill(Color("4f4335"), 0.06)
	for i in [0, 8, 16, 24]:
		_hline(i, K_SHADOW, 0.85)
		_hline(i + 1, Color("6b5c48"), 0.4)
	for k in 14:
		var y := _rng.randi_range(0, CELL - 1)
		_hline(y, K_SHADOW, 0.2, _rng.randi_range(0, 12), _rng.randi_range(16, CELL))
	_vline(11, K_SHADOW, 0.7, 0, 8)
	_vline(22, K_SHADOW, 0.7, 8, 16)
	_vline(6, K_SHADOW, 0.7, 16, 24)
	_vline(18, K_SHADOW, 0.7, 24, 32)
	_blotch(K_GREEN_D, 2, 3, 6, 0.25)
	_end("wood")

	_begin("train_floor")
	_fill(Color("343c3b"), 0.04)
	for y in range(2, CELL, 4):
		for x in range(2, CELL, 4):
			_mix(x, y, K_STEEL_L, 0.35)
			_mix(x + 1, y + 1, K_BLACK, 0.4)
	_end("train_floor")

	_begin("water")
	_fill(Color("102726"), 0.05)
	_blotch(K_TEAL_D, 5, 4, 9, 0.5)
	for k in 12:
		var y := _rng.randi_range(0, CELL - 1)
		var x := _rng.randi_range(0, CELL - 8)
		_hline(y, K_TEAL, 0.5, x, x + _rng.randi_range(3, 8))
	_speck(K_TEAL_L, 8, 0.6)
	_end("water")

	_begin("rooftop")
	_fill(Color("383d38"), 0.10)
	_speck(K_CONC, 60, 0.3)
	_speck(K_BLACK, 60, 0.4)
	_blotch(K_GREEN_D, 3, 4, 9, 0.25)
	_end("rooftop")

	_begin("hazard")
	_fill(K_ASPHALT, 0.06)
	for y in CELL:
		for x in CELL:
			if (x + y) % 16 < 8:
				_px(x, y, _vary(K_OCHRE, 0.07))
	_speck(K_ASPHALT, 80, 0.8)
	_blotch(K_SHADOW, 4, 3, 7, 0.4)
	_end("hazard")

	_begin("dirt")
	_fill(Color("3d3a2e"), 0.10)
	_blotch(K_SHADOW, 5, 3, 8, 0.35)
	_blotch(K_GREEN_D, 4, 3, 7, 0.3)
	_speck(K_CONC, 30, 0.3)
	_end("dirt")

	_begin("tatami")
	_fill(Color("6f6d48"), 0.05)
	for y in CELL:
		if y % 2 == 0:
			_hline(y, K_GREEN_D, 0.18)
	_frame(0, 0, CELL, CELL, K_GREEN_D)
	_vline(16, K_GREEN_D, 0.7)
	_end("tatami")

	# ---- walls (lower 2 m)
	_begin("wall_conc")
	_fill(K_CONC, 0.06)
	_blotch(K_CONC_D, 5, 4, 10, 0.3)
	_blotch(K_CONC_L, 3, 3, 8, 0.2)
	_hline(10, K_CONC_D, 0.45)
	_hline(21, K_CONC_D, 0.45)
	_streaks(K_SHADOW, 7, 0.4)
	_streaks(K_RUST_D, 3, 0.35)
	_grad(1.05, 0.72)
	_speck(K_SHADOW, 18, 0.4)
	_end("wall_conc")

	_begin("wall_conc_b")
	_fill(K_CONC.lerp(K_GREEN, 0.25), 0.06)
	_blotch(K_CONC_D, 5, 4, 10, 0.3)
	_vline(0, K_CONC_D, 0.7)
	_vline(16, K_CONC_D, 0.4)
	_streaks(K_SHADOW, 9, 0.45)
	_streaks(K_GREEN_D, 4, 0.4)
	_rect(4, 16, 9, 11, K_BONE, 0.06)
	_label(5, 18, 7, 2, K_RED, 0.7)
	_label(5, 22, 7, 2, K_SHADOW, 0.7)
	_grad(1.05, 0.7)
	_end("wall_conc_b")

	_begin("wall_brick")
	_fill(Color("5b4a3f"), 0.08)
	for y in range(0, CELL, 4):
		_hline(y, K_SHADOW, 0.7)
		var off := 0 if (y / 4) % 2 == 0 else 4
		for x in range(off, CELL, 8):
			_vline(x, K_SHADOW, 0.7, y, y + 4)
	_blotch(K_SHADOW, 4, 4, 9, 0.35)
	_blotch(K_GREEN_D, 3, 3, 7, 0.3)
	_streaks(K_SHADOW, 5, 0.35)
	_grad(1.0, 0.7)
	_end("wall_brick")

	_begin("wall_metal")
	_fill(K_STEEL, 0.04)
	for x in CELL:
		var m := x % 4
		if m == 0:
			_vline(x, K_STEEL_L, 0.5)
		elif m == 2:
			_vline(x, K_SHADOW, 0.5)
	_streaks(K_RUST, 8, 0.5)
	_streaks(K_RUST_D, 5, 0.5)
	_blotch(K_RUST_D, 3, 3, 6, 0.35)
	_hline(0, K_SHADOW, 0.8)
	_grad(1.0, 0.75)
	_end("wall_metal")

	_begin("wall_lab")
	_fill(Color("93a497"), 0.03)
	_frame(0, 0, 16, CELL, Color("64766c"))
	_frame(16, 0, 16, CELL, Color("64766c"))
	_rect(0, 20, CELL, 3, K_TEAL, 0.05)
	_hline(19, K_BONE, 0.5)
	_streaks(K_GREEN_D, 3, 0.2)
	_rivets([[2, 2], [13, 2], [18, 2], [29, 2], [2, 29], [13, 29], [18, 29], [29, 29]], 0.3)
	_grad(1.04, 0.8)
	_end("wall_lab")

	_begin("wall_office")
	_fill(Color("4b5551"), 0.03)
	for x in [0, 8, 16, 24]:
		_vline(x, K_SHADOW, 0.6)
		_vline(x + 1, K_STEEL_L, 0.25)
	_rect(0, 26, CELL, 6, Color("2a3231"), 0.04)
	_hline(25, K_BONE, 0.25)
	_grad(1.03, 0.85)
	_end("wall_office")

	_begin("wall_glass")
	_fill(Color("1d3c40"), 0.03)
	for y in CELL:
		for x in CELL:
			if (x + y * 2) % 23 < 5:
				_mix(x, y, K_TEAL_L, 0.16)
	_frame(0, 0, 16, CELL, K_STEEL_D)
	_frame(16, 0, 16, CELL, K_STEEL_D)
	_hline(15, K_STEEL_D, 0.9)
	_vline(1, K_TEAL_L, 0.3)
	_vline(17, K_TEAL_L, 0.3)
	_end("wall_glass")

	_begin("wall_gov")
	_fill(Color("56655c"), 0.05)
	for y in [0, 11, 22]:
		_hline(y, K_SHADOW, 0.85)
		_hline(y + 1, K_CONC_L, 0.25)
	_vline(0, K_SHADOW, 0.8, 0, 11)
	_vline(16, K_SHADOW, 0.8, 11, 22)
	_vline(8, K_SHADOW, 0.8, 22, 32)
	_vline(24, K_SHADOW, 0.8, 22, 32)
	_blotch(K_GREEN_D, 5, 3, 8, 0.3)
	_blotch(K_TEAL_D, 3, 4, 8, 0.25)
	_streaks(K_SHADOW, 5, 0.3)
	_grad(1.05, 0.72)
	_end("wall_gov")

	_begin("wall_train")
	_fill(Color("59645f"), 0.03)
	_rect(0, 22, CELL, 10, Color("3a4443"), 0.04)
	_window(3, 3, 26, 15, false)
	_bevel(2, 2, 28, 17, 0.2)
	_hline(21, K_BONE, 0.3)
	_end("wall_train")

	_begin("wall_slum")
	_fill(Color("4b4a3c"), 0.06)
	_rect(0, 0, 13, 20, K_RUST, 0.08)
	_rect(13, 6, 19, 26, Color("3c4a4a"), 0.07)
	_rect(0, 20, 13, 12, Color("5c5a47"), 0.07)
	for x in range(0, 13, 3):
		_vline(x, K_RUST_D, 0.5, 0, 20)
	for x in range(13, 32, 4):
		_vline(x, K_SHADOW, 0.5, 6, 32)
	_frame(0, 0, 13, 20, K_SHADOW)
	_frame(13, 6, 19, 26, K_SHADOW)
	_streaks(K_SHADOW, 8, 0.45)
	_streaks(K_RUST_D, 5, 0.45)
	_grad(1.0, 0.7)
	_end("wall_slum")

	_begin("wall_tile")
	_fill(Color("7f9389"), 0.04)
	for y in range(0, CELL, 4):
		_hline(y, Color("47554f"), 0.7)
	for x in range(0, CELL, 8):
		_vline(x, Color("47554f"), 0.7)
	_rect(0, 12, CELL, 4, K_TEAL, 0.06)
	_blotch(K_GREEN_D, 4, 3, 8, 0.3)
	_streaks(K_SHADOW, 6, 0.4)
	_grad(1.0, 0.68)
	_end("wall_tile")

	_begin("wall_pipes")
	_fill(K_CONC_D, 0.06)
	_streaks(K_SHADOW, 6, 0.4)
	for p in [[3, 5, K_STEEL], [10, 3, K_RUST], [15, 4, K_STEEL_D], [22, 6, K_TEAL]]:
		var x0: int = p[0]
		var w: int = p[1]
		var c: Color = p[2]
		_rect(x0, 0, w, CELL, c, 0.05)
		_vline(x0, Color.WHITE, 0.25)
		_vline(x0 + w - 1, Color.BLACK, 0.45)
		_hline(9, K_SHADOW, 0.6, x0 - 1, x0 + w + 1)
		_hline(10, c.lightened(0.2), 0.8, x0 - 1, x0 + w + 1)
		_hline(11, K_SHADOW, 0.6, x0 - 1, x0 + w + 1)
	_streaks(K_RUST_D, 5, 0.4)
	_grad(1.0, 0.75)
	_end("wall_pipes")

	_begin("wall_server")
	_fill(K_BLACK.lerp(K_STEEL_D, 0.5), 0.03)
	for i in 2:
		var x0 := i * 16
		_frame(x0, 0, 16, CELL, K_STEEL)
		for y in range(3, 29, 4):
			_rect(x0 + 2, y, 12, 3, K_SHADOW)
			_hline(y, K_STEEL_D, 0.8, x0 + 2, x0 + 14)
			var c := K_GLOW if _rng.randf() < 0.7 else K_AMBER
			_px(x0 + 3, y + 1, c)
			if _rng.randf() < 0.5:
				_px(x0 + 5, y + 1, K_TEAL_L)
			if _rng.randf() < 0.25:
				_px(x0 + 12, y + 1, K_RED)
			_emit(x0 + 3, y + 1, 10, 1, 0.3)
	_end("wall_server")

	_begin("shutter")
	_fill(Color("4c5a50"), 0.04)
	for y in range(0, CELL, 3):
		_hline(y, K_SHADOW, 0.55)
		_hline(y + 1, K_GREEN_L, 0.18)
	_streaks(K_RUST_D, 6, 0.4)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_rect(13, 27, 6, 3, K_STEEL_D)
	_grad(1.0, 0.8)
	_end("shutter")

	_begin("wall_wood")
	_fill(Color("3f372c"), 0.06)
	for x in range(0, CELL, 5):
		_vline(x, K_SHADOW, 0.7)
		_vline(x + 1, Color("5a4e3d"), 0.3)
	_streaks(K_SHADOW, 6, 0.35)
	_grad(1.0, 0.75)
	_end("wall_wood")

	# ---- upper wall strips (the top half is used as a 1 m trim)
	_begin("up_conc")
	_fill(K_CONC, 0.06)
	_rect(0, 0, CELL, 3, K_CONC_L, 0.05)
	_hline(3, K_SHADOW, 0.7)
	_blotch(K_CONC_D, 4, 3, 8, 0.3)
	_streaks(K_SHADOW, 8, 0.45, 5, 14, 4)
	_end("up_conc")

	_begin("up_pipe")
	_fill(K_CONC_D, 0.06)
	_rect(0, 0, CELL, 2, K_CONC_L, 0.05)
	_rect(0, 5, CELL, 4, K_RUST, 0.06)
	_hline(5, K_OCHRE, 0.35)
	_hline(8, K_SHADOW, 0.7)
	_rect(0, 11, CELL, 2, K_STEEL, 0.05)
	_hline(13, K_SHADOW, 0.6)
	for x in [6, 22]:
		_vline(x, K_SHADOW, 0.7, 4, 10)
		_vline(x + 1, K_RUST.lightened(0.2), 0.7, 4, 10)
	_streaks(K_RUST_D, 6, 0.4, 4, 9, 9)
	_end("up_pipe")

	_begin("up_window")
	_fill(K_CONC, 0.06)
	_streaks(K_SHADOW, 5, 0.4)
	_window(3, 3, 11, 11, true)
	_window(18, 3, 11, 11, false)
	_rect(2, 14, 13, 1, K_CONC_L)
	_rect(17, 14, 13, 1, K_CONC_L)
	_streaks(K_RUST_D, 3, 0.4, 4, 10, 15)
	_window(3, 19, 11, 11, false)
	_window(18, 19, 11, 11, true, true)
	_end("up_window")

	_begin("up_window_dark")
	_fill(K_CONC_D.lerp(K_CONC, 0.5), 0.06)
	_streaks(K_SHADOW, 5, 0.4)
	_window(3, 3, 11, 11, false)
	_window(18, 3, 11, 11, false)
	_rect(2, 14, 13, 1, K_CONC_L)
	_rect(17, 14, 13, 1, K_CONC_L)
	_window(3, 19, 11, 11, false)
	_window(18, 19, 11, 11, false)
	# an air conditioner under one window
	_rect(19, 13, 8, 5, K_BONE.darkened(0.25), 0.05)
	_frame(19, 13, 8, 5, K_SHADOW)
	_hline(15, K_SHADOW, 0.5, 20, 26)
	_end("up_window_dark")

	_begin("up_metal")
	_fill(K_STEEL, 0.04)
	for x in CELL:
		if x % 4 == 0:
			_vline(x, K_STEEL_L, 0.5)
		elif x % 4 == 2:
			_vline(x, K_SHADOW, 0.5)
	_rect(0, 0, CELL, 3, K_STEEL_D)
	_hline(3, K_SHADOW, 0.8)
	_streaks(K_RUST, 8, 0.5, 4, 12, 3)
	_end("up_metal")

	_begin("up_lab")
	_fill(Color("93a497"), 0.03)
	_rect(0, 0, CELL, 4, Color("64766c"))
	_rect(4, 7, 10, 5, K_SHADOW)
	for x in range(5, 13, 2):
		_vline(x, K_STEEL, 0.9, 8, 11)
	_rect(20, 6, 8, 3, K_GLOW, 0.05)
	_emit(20, 6, 8, 3)
	_frame(19, 5, 10, 5, K_STEEL_D)
	_end("up_lab")

	_begin("up_office")
	_fill(Color("4b5551"), 0.03)
	_rect(0, 0, CELL, 3, K_BLACK)
	_rect(3, 5, 26, 6, Color("d5dcc0"), 0.04)
	_emit(3, 5, 26, 6)
	_frame(2, 4, 28, 8, K_STEEL_D)
	_vline(16, K_STEEL_D, 0.9, 4, 12)
	_end("up_office")

	_begin("up_gov")
	_fill(Color("56655c"), 0.05)
	_rect(0, 0, CELL, 4, Color("7a8a7c"), 0.04)
	_hline(4, K_SHADOW, 0.8)
	_hline(5, K_BONE, 0.25)
	for x in range(2, CELL, 6):
		_rect(x, 7, 3, 6, Color("3d4a44"))
		_vline(x, K_BONE, 0.2, 7, 13)
	_hline(14, K_SHADOW, 0.6)
	_blotch(K_GREEN_D, 3, 3, 6, 0.3)
	_end("up_gov")

	_begin("up_glass")
	_fill(Color("1d3c40"), 0.03)
	for y in CELL:
		for x in CELL:
			if (x + y * 2) % 23 < 5:
				_mix(x, y, K_TEAL_L, 0.16)
	_frame(0, 0, 16, CELL, K_STEEL_D)
	_frame(16, 0, 16, CELL, K_STEEL_D)
	_rect(0, 0, CELL, 2, K_STEEL)
	_end("up_glass")

	_begin("up_train")
	_fill(Color("59645f"), 0.03)
	_rect(0, 0, CELL, 3, K_STEEL_D)
	_rect(2, 6, 28, 5, Color("c9d4b4"), 0.04)
	_emit(2, 6, 28, 5)
	_frame(1, 5, 30, 7, K_STEEL_D)
	_end("up_train")

	_begin("up_slum")
	_fill(Color("4b4a3c"), 0.06)
	_rect(0, 0, CELL, 2, K_RUST_D)
	_rect(2, 4, 12, 9, K_BLUE.darkened(0.2), 0.06)
	_label(3, 6, 10, 5, K_BONE, 0.8)
	_rect(18, 3, 11, 10, K_SHADOW)
	_rect(19, 4, 9, 8, Color("c2a763"), 0.08)
	_emit(19, 4, 9, 8)
	_vline(23, K_SHADOW, 0.9, 3, 13)
	_streaks(K_RUST_D, 6, 0.45, 4, 10, 2)
	_end("up_slum")

	_begin("tower_win")
	_fill(K_CONC_D, 0.05)
	for wy in 2:
		for wx in 3:
			_window(1 + wx * 10, 2 + wy * 16, 9, 11, _rng.randf() < 0.35, _rng.randf() < 0.4)
	_streaks(K_SHADOW, 4, 0.4)
	_end("tower_win")

	_begin("tower_win_b")
	_fill(K_TEAL_D.lerp(K_CONC_D, 0.5), 0.05)
	for wy in 4:
		_rect(0, 1 + wy * 8, CELL, 5, K_BLACK)
		for wx in 4:
			if _rng.randf() < 0.3:
				_rect(1 + wx * 8, 2 + wy * 8, 6, 3, Color("b9c79a"), 0.08)
				_emit(1 + wx * 8, 2 + wy * 8, 6, 3)
			else:
				_rect(1 + wx * 8, 2 + wy * 8, 6, 3, K_TEAL_D, 0.1)
	_end("tower_win_b")

	# ---- doors
	_begin("door")
	_fill(K_STEEL, 0.03)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_vline(15, K_SHADOW, 0.9)
	_vline(16, K_STEEL_L, 0.5)
	_rect(4, 5, 8, 8, K_TEAL_D)
	_rect(20, 5, 8, 8, K_TEAL_D)
	_frame(4, 5, 8, 8, K_SHADOW)
	_frame(20, 5, 8, 8, K_SHADOW)
	_rect(2, 24, 28, 3, K_OCHRE.darkened(0.2), 0.05)
	for x in range(2, 30, 6):
		_rect(x, 24, 3, 3, K_SHADOW)
	_bevel(1, 1, 14, 30, 0.15)
	_bevel(16, 1, 15, 30, 0.15)
	_end("door")

	_begin("door_locked")
	_fill(Color("463c3a"), 0.03)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_vline(15, K_SHADOW, 0.9)
	_vline(16, K_STEEL_L, 0.4)
	_rect(4, 5, 8, 8, K_BLACK)
	_rect(20, 5, 8, 8, K_BLACK)
	_rect(2, 24, 28, 3, K_RED.darkened(0.15), 0.05)
	_rect(13, 15, 6, 5, K_BLACK)
	_rect(14, 16, 4, 3, K_RED.lightened(0.2))
	_bevel(1, 1, 14, 30, 0.15)
	_bevel(16, 1, 15, 30, 0.15)
	_end("door_locked")

	_begin("door_top")
	_fill(K_STEEL_D, 0.04)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_end("door_top")

	# ---- shipping containers
	for spec in [["cont_red", K_RUST], ["cont_teal", K_TEAL], ["cont_ochre", K_OCHRE.darkened(0.15)], ["cont_grey", K_STEEL]]:
		var base: Color = spec[1]
		_begin(spec[0])
		_fill(base, 0.05)
		for x in CELL:
			if x % 4 == 0:
				_vline(x, base.lightened(0.18), 0.7)
			elif x % 4 == 2:
				_vline(x, base.darkened(0.35), 0.7)
		_rect(0, 0, CELL, 2, base.darkened(0.4))
		_rect(0, 30, CELL, 2, base.darkened(0.5))
		_streaks(K_RUST_D, 7, 0.5)
		_streaks(K_SHADOW, 5, 0.4)
		_rect(9, 9, 14, 7, K_BONE.darkened(0.1), 0.05)
		_label(10, 10, 12, 2, K_SHADOW, 0.85)
		_label(10, 13, 12, 2, K_SHADOW, 0.85)
		_blotch(K_RUST_D, 3, 2, 5, 0.4)
		_end(spec[0])
		_begin(String(spec[0]) + "_top")
		_fill(base.darkened(0.25), 0.05)
		for y in CELL:
			if y % 4 == 0:
				_hline(y, base.darkened(0.5), 0.7)
		_frame(0, 0, CELL, CELL, base.darkened(0.5))
		_blotch(K_RUST_D, 4, 3, 7, 0.4)
		_blotch(K_SHADOW, 3, 3, 7, 0.3)
		_end(String(spec[0]) + "_top")

	# ---- props
	_begin("crate")
	_fill(Color("5b5340"), 0.06)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_frame(1, 1, CELL - 2, CELL - 2, Color("756a52"))
	for i in range(3, 29):
		_mix(i, i, K_SHADOW, 0.7)
		_mix(i + 1, i, Color("756a52"), 0.5)
	_rect(18, 5, 9, 6, K_BONE.darkened(0.15), 0.05)
	_label(19, 6, 7, 2, K_RED, 0.8)
	_label(19, 9, 7, 1, K_SHADOW, 0.8)
	_blotch(K_SHADOW, 3, 3, 6, 0.3)
	_end("crate")

	_begin("crate_top")
	_fill(Color("5b5340"), 0.06)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_frame(1, 1, CELL - 2, CELL - 2, Color("756a52"))
	for x in [8, 16, 24]:
		_vline(x, K_SHADOW, 0.6)
	_blotch(K_SHADOW, 3, 3, 6, 0.3)
	_end("crate_top")

	_begin("crate_metal")
	_fill(K_GREEN_D.lerp(K_STEEL, 0.4), 0.04)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_bevel(1, 1, 30, 30, 0.22)
	_rect(4, 13, 24, 6, K_SHADOW)
	_rect(5, 14, 22, 4, K_OCHRE.darkened(0.1), 0.05)
	_label(7, 15, 18, 2, K_SHADOW, 0.9)
	_rivets([[3, 3], [28, 3], [3, 28], [28, 28]])
	_end("crate_metal")

	_begin("crate_metal_top")
	_fill(K_GREEN_D.lerp(K_STEEL, 0.4), 0.04)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_bevel(1, 1, 30, 30, 0.22)
	_frame(6, 6, 20, 20, K_SHADOW)
	_rivets([[3, 3], [28, 3], [3, 28], [28, 28]])
	_end("crate_metal_top")

	_begin("vend_front")
	_fill(Color("2c4a50"), 0.03)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_rect(3, 3, 19, 17, Color("cfe6d0"), 0.03)
	for y in [8, 13]:
		_hline(y, K_STEEL_D, 0.9, 3, 22)
	for x in range(4, 21, 3):
		for y in [4, 9, 14]:
			_rect(x, y, 2, 4, [K_RED, K_OCHRE, K_TEAL, K_BLUE, K_GREEN][_rng.randi_range(0, 4)])
	_rect(24, 4, 5, 9, K_BLACK)
	_px(25, 6, K_RED.lightened(0.3))
	_px(27, 6, K_GLOW)
	_rect(4, 23, 18, 6, K_BLACK)
	_label(5, 21, 16, 1, K_BONE, 0.8)
	_emit(3, 3, 19, 17)
	_end("vend_front")

	_begin("vend_side")
	_fill(Color("2c4a50"), 0.04)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_rect(6, 6, 20, 9, K_BONE.darkened(0.2), 0.05)
	_label(8, 8, 16, 5, K_RED, 0.8)
	_streaks(K_SHADOW, 4, 0.4)
	_grad(1.0, 0.75)
	_end("vend_side")

	_begin("terminal")
	_fill(K_STEEL_D, 0.03)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_rect(4, 3, 24, 16, K_BLACK)
	_rect(5, 4, 22, 14, Color("123a34"))
	for y in range(5, 17, 2):
		_hline(y, K_GLOW, 0.75, 6, 6 + _rng.randi_range(6, 20))
	_rect(6, 22, 20, 6, K_BLACK)
	for x in range(7, 25, 2):
		for y in [23, 25]:
			_px(x, y, K_STEEL_L)
	_px(27, 24, K_AMBER)
	_emit(5, 4, 22, 14)
	_emit(27, 24, 1, 1)
	_end("terminal")

	_begin("terminal_off")
	_fill(K_STEEL_D, 0.03)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_rect(4, 3, 24, 16, K_BLACK)
	_rect(5, 4, 22, 14, Color("0c1a18"))
	_hline(10, K_TEAL, 0.5, 6, 26)
	_rect(6, 22, 20, 6, K_BLACK)
	_end("terminal_off")

	_begin("steel_box")
	_fill(K_STEEL_D, 0.04)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_bevel(1, 1, 30, 30, 0.18)
	_end("steel_box")

	_begin("car_side")
	_fill(Color.WHITE, 0.03)
	_rect(0, 0, CELL, 13, K_BLACK)
	_rect(2, 2, 13, 10, K_TEAL_D, 0.06)
	_rect(17, 2, 13, 10, K_TEAL_D, 0.06)
	_hline(3, K_TEAL_L, 0.4, 3, 14)
	_hline(13, Color.BLACK, 0.5)
	_hline(22, Color.BLACK, 0.35)
	_rect(0, 28, CELL, 4, K_BLACK)
	_vline(16, Color.BLACK, 0.5, 13, 28)
	_end("car_side")

	_begin("car_front")
	_fill(Color.WHITE, 0.03)
	_rect(0, 0, CELL, 13, K_BLACK)
	_rect(2, 2, 28, 10, K_TEAL_D, 0.06)
	_hline(3, K_TEAL_L, 0.4, 3, 29)
	_rect(2, 17, 7, 4, Color("e6dfb0"))
	_rect(23, 17, 7, 4, Color("e6dfb0"))
	_rect(10, 18, 12, 4, K_BLACK)
	_rect(0, 27, CELL, 5, K_BLACK)
	_rect(11, 23, 10, 3, K_BONE)
	_end("car_front")

	_begin("car_back")
	_fill(Color.WHITE, 0.03)
	_rect(0, 0, CELL, 13, K_BLACK)
	_rect(2, 2, 28, 10, K_TEAL_D, 0.06)
	_rect(2, 17, 7, 3, K_RED)
	_rect(23, 17, 7, 3, K_RED)
	_rect(0, 27, CELL, 5, K_BLACK)
	_rect(11, 22, 10, 3, K_BONE)
	_end("car_back")

	_begin("car_roof")
	_fill(Color.WHITE, 0.03)
	_frame(0, 0, CELL, CELL, Color(0.6, 0.6, 0.6))
	_blotch(Color(0.7, 0.7, 0.7), 3, 4, 9, 0.5)
	_speck(Color(0.5, 0.5, 0.5), 20, 0.5)
	_end("car_roof")

	_begin("barrel_side")
	_fill(K_BLUE.darkened(0.25), 0.05)
	_hline(6, K_SHADOW, 0.7)
	_hline(7, K_BLUE.lightened(0.15), 0.6)
	_hline(24, K_SHADOW, 0.7)
	_hline(25, K_BLUE.lightened(0.15), 0.6)
	for x in CELL:
		var s := sin(float(x) / CELL * PI)
		_vline(x, Color.BLACK, 0.5 * (1.0 - s))
	_streaks(K_RUST, 5, 0.5)
	_rect(10, 12, 12, 7, K_OCHRE, 0.05)
	_label(11, 14, 10, 3, K_SHADOW, 0.9)
	_end("barrel_side")

	_begin("barrel_top")
	_fill(K_BLUE.darkened(0.35), 0.05)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_frame(3, 3, 26, 26, K_BLUE.darkened(0.1))
	_rect(8, 8, 4, 4, K_SHADOW)
	_blotch(K_RUST_D, 2, 3, 6, 0.4)
	_end("barrel_top")

	_begin("planter_side")
	_fill(K_CONC, 0.06)
	_rect(0, 0, CELL, 4, K_CONC_L, 0.05)
	_hline(4, K_SHADOW, 0.6)
	_streaks(K_GREEN_D, 8, 0.45, 5, 16, 4)
	_grad(1.0, 0.7)
	_end("planter_side")

	_begin("planter_top")
	_fill(K_GREEN_D, 0.15)
	_blotch(K_GREEN, 14, 2, 5, 0.6)
	_blotch(K_GREEN_L, 8, 1, 3, 0.4)
	_speck(K_BLACK, 40, 0.5)
	_frame(0, 0, CELL, CELL, K_CONC_L)
	_frame(1, 1, CELL - 2, CELL - 2, K_CONC_D)
	_end("planter_top")

	_begin("desk_top")
	_fill(Color("4a4f48"), 0.03)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_rect(4, 4, 11, 8, K_BONE, 0.04)
	_label(5, 6, 9, 4, K_SHADOW, 0.5)
	_rect(18, 5, 10, 7, K_BLACK)
	_rect(19, 6, 8, 5, Color("1c5248"))
	_hline(8, K_GLOW, 0.7, 20, 26)
	_emit(19, 6, 8, 5)
	_rect(17, 16, 12, 5, K_STEEL_D)
	_rect(6, 20, 5, 5, K_SHADOW)
	_end("desk_top")

	_begin("desk_side")
	_fill(Color("3a3f3a"), 0.03)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_rect(0, 0, CELL, 3, Color("5a6058"))
	_vline(16, K_SHADOW, 0.7)
	_rect(6, 10, 4, 2, K_STEEL_L)
	_rect(22, 10, 4, 2, K_STEEL_L)
	_grad(1.0, 0.75)
	_end("desk_side")

	_begin("seat_top")
	_fill(K_TEAL_D.lerp(K_BLUE, 0.3), 0.06)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_vline(15, K_SHADOW, 0.8)
	_vline(16, K_SHADOW, 0.8)
	_rect(1, 1, 30, 7, K_STEEL_D)
	for y in range(10, 30, 4):
		_hline(y, K_SHADOW, 0.3)
	_end("seat_top")

	_begin("seat_side")
	_fill(K_STEEL_D, 0.04)
	_rect(0, 0, CELL, 12, K_TEAL_D.lerp(K_BLUE, 0.3), 0.06)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_grad(1.0, 0.75)
	_end("seat_side")

	_begin("tank")
	_fill(Color("12302c"), 0.03)
	for x in CELL:
		var s := sin(float(x) / CELL * PI)
		_vline(x, Color("5fd0a6"), 0.34 * s)
	# a suspended shape: a brain case with trailing cables
	_rect(12, 7, 8, 7, Color("7fb89a"), 0.08)
	_rect(13, 6, 6, 1, Color("7fb89a"))
	_rect(14, 14, 4, 2, Color("5a8f78"))
	for k in 5:
		_vline(12 + k * 2, Color("3f7663"), 0.9, 16, 16 + _rng.randi_range(5, 12))
	for k in 9:
		_px(_rng.randi_range(3, 28), _rng.randi_range(2, 29), K_GLOW)
	_emit(0, 3, CELL, 25)
	_rect(0, 0, CELL, 3, K_STEEL_D)
	_rect(0, 28, CELL, 4, K_STEEL_D)
	_hline(3, K_BLACK, 0.8)
	_end("tank")

	_begin("tank_top")
	_fill(K_STEEL_D, 0.04)
	_frame(0, 0, CELL, CELL, K_BLACK)
	_frame(5, 5, 22, 22, K_STEEL)
	_rect(13, 13, 6, 6, Color("5fd0a6"))
	_end("tank_top")

	_begin("bed")
	_fill(Color("9aa89c"), 0.03)
	_frame(0, 0, CELL, CELL, K_STEEL_D)
	_rect(3, 3, 26, 8, K_BONE, 0.03)
	_rect(3, 13, 26, 16, Color("6f8f86"), 0.04)
	_hline(13, K_SHADOW, 0.4, 3, 29)
	_end("bed")

	_begin("roof")
	_fill(Color("1b2423"), 0.08)
	_blotch(K_BLACK, 4, 4, 9, 0.4)
	_speck(K_STEEL_D, 25, 0.5)
	_frame(0, 0, CELL, CELL, Color("2c3837"))
	_end("roof")

	_begin("roof_b")
	_fill(Color("242d2a"), 0.08)
	_blotch(K_BLACK, 4, 4, 9, 0.4)
	_rect(8, 8, 10, 10, K_STEEL_D, 0.06)
	_frame(8, 8, 10, 10, K_BLACK)
	for y in range(10, 17, 2):
		_hline(y, K_BLACK, 0.7, 9, 17)
	_frame(0, 0, CELL, CELL, Color("2c3837"))
	_end("roof_b")

	_begin("rail")
	_im.fill(Color(0, 0, 0, 0))
	_rect(0, 3, CELL, 3, K_STEEL)
	_hline(3, K_STEEL_L)
	_rect(0, 16, CELL, 2, K_STEEL_D)
	for x in [0, 15, 16, 31]:
		_vline(x, K_STEEL, 1.0, 3, CELL)
	_streaks(K_RUST, 3, 0.5, 2, 4, 3)
	_end("rail")

	_begin("fence")
	_im.fill(Color(0, 0, 0, 0))
	for y in CELL:
		for x in CELL:
			if (x + y) % 6 == 0 or (x - y + 60) % 6 == 0:
				_px(x, y, _vary(K_STEEL, 0.1))
	_rect(0, 0, CELL, 2, K_STEEL_L)
	_vline(0, K_STEEL_L)
	_vline(31, K_STEEL_D)
	_end("fence")

	_begin("glass")
	_im.fill(Color(0, 0, 0, 0))
	for y in CELL:
		for x in CELL:
			if (x + y) % 2 == 0:
				_px(x, y, Color("3f7a78"))
	for k in 9:
		for j in CELL:
			_px(clampi(4 + k + j / 2, 0, 31), j, Color("8fc9bd") if (j + k) % 2 == 0 else Color(0, 0, 0, 0))
	_frame(0, 0, CELL, CELL, K_STEEL)
	_frame(1, 1, CELL - 2, CELL - 2, K_STEEL_D)
	_end("glass")

	_begin("vent")
	_fill(K_CONC, 0.06)
	_streaks(K_SHADOW, 6, 0.4)
	_rect(4, 14, 24, 16, K_BLACK)
	_frame(3, 13, 26, 18, K_STEEL)
	for y in range(16, 30, 3):
		_hline(y, K_STEEL_D, 1.0, 5, 27)
	_grad(1.05, 0.75)
	_end("vent")

	_begin("sign_board")
	_fill(K_BONE.darkened(0.12), 0.04)
	_frame(0, 0, CELL, CELL, K_SHADOW)
	_streaks(K_RUST_D, 5, 0.35)
	_end("sign_board")

	_begin("screen")
	_fill(Color("0f2e2a"), 0.03)
	for y in range(0, CELL, 2):
		_hline(y, K_BLACK, 0.35)
	_frame(0, 0, CELL, CELL, K_STEEL_D)
	for y in range(4, 28, 3):
		_hline(y, K_GLOW, 0.7, 3, 3 + _rng.randi_range(8, 24))
	_emit(1, 1, 30, 30)
	_end("screen")

	_begin("light_panel")
	_fill(Color("dfe8cf"), 0.02)
	_frame(0, 0, CELL, CELL, K_STEEL_D)
	_vline(16, K_STEEL, 0.6)
	_emit(1, 1, 30, 30)
	_end("light_panel")

	_begin("lamp")
	_fill(Color("f0e6b8"), 0.02)
	_emit(0, 0, CELL, CELL)
	_end("lamp")

	_begin("skin")
	_fill(Color.WHITE, 0.0)
	_end("skin")

	_begin("boat")
	_fill(Color("3d4a40"), 0.06)
	for y in range(0, CELL, 5):
		_hline(y, K_SHADOW, 0.6)
	_rect(0, 0, CELL, 3, K_RUST)
	_streaks(K_SHADOW, 6, 0.4)
	_end("boat")

	_begin("tarp")
	_fill(Color("3f5661"), 0.06)
	for k in 6:
		var x := _rng.randi_range(0, 31)
		_vline(x, K_SHADOW, 0.3)
		_vline(x + 1, K_TEAL_L, 0.12)
	_blotch(K_SHADOW, 4, 3, 8, 0.3)
	_end("tarp")

	_begin("core")
	_fill(Color("0f2a26"), 0.04)
	for y in CELL:
		for x in CELL:
			var d := Vector2(x - 15.5, y - 15.5).length()
			if int(d) % 5 == 0:
				_mix(x, y, Color("6fe0b0"), 0.55)
	_rect(13, 13, 6, 6, Color("d8ffe6"))
	_emit(0, 0, CELL, CELL, 0.25)
	_end("core")

	# ---- daytime downtown: raw grey concrete, cast in boards, streaked by
	# rain and rust. One storey to a cell, so openings are person-sized.
	_begin("bru_wall")
	_bru_base(B_CONC)
	_end("bru_wall")

	_begin("bru_ribbon")
	# a long strip window sunk into the slab
	_bru_base(B_CONC)
	_rect(0, 8, CELL, 13, K_BLACK)
	_rect(0, 9, CELL, 11, Color("1d2b33"), 0.08)
	for x in range(0, CELL, 8):
		_vline(x, B_CONC_D, 1.0, 8, 21)
	_hline(9, Color("5d7a86"), 0.5)
	_hline(21, B_CONC_L, 0.8)
	_hline(22, K_SHADOW, 0.4)
	_streaks(K_SHADOW, 4, 0.35, 4, 9, 22)
	_end("bru_ribbon")

	_begin("bru_loggia")
	# a deep balcony: shadow behind, a thick concrete rail in front
	_bru_base(B_CONC)
	_rect(0, 3, CELL, 17, Color("121819"))
	_rect(3, 5, 9, 15, Color("1c2a30"), 0.08)
	_rect(19, 5, 8, 15, Color("232b2c"), 0.08)
	_vline(15, B_CONC_D, 1.0, 3, 20)
	_vline(16, B_CONC_D, 1.0, 3, 20)
	for i in 4:
		if _rng.randf() < 0.6:
			_rect(2 + i * 7, 4, 4, _rng.randi_range(3, 6), [B_CONC_L, K_BONE.darkened(0.15), Color("6f7f8c"), B_CONC_L][i], 0.05)
	_rect(0, 20, CELL, 9, B_CONC_L, 0.04)
	_hline(20, Color("b9b8b0"), 0.8)
	_hline(28, K_SHADOW, 0.6)
	_streaks(K_RUST_D, 4, 0.3, 4, 8, 21)
	_streaks(K_SHADOW, 4, 0.3, 4, 8, 21)
	_end("bru_loggia")

	_begin("bru_grid")
	# factory glazing: small panes in a steel frame
	_bru_base(B_CONC_D)
	_rect(2, 5, 28, 21, K_BLACK)
	for gy in 3:
		for gx in 4:
			var pane := Color("27363d") if _rng.randf() < 0.8 else Color("7d8a86")
			_rect(3 + gx * 7, 6 + gy * 7, 6, 6, pane, 0.1)
	_hline(26, B_CONC_L, 0.8, 2, 30)
	_streaks(K_RUST_D, 3, 0.35, 3, 6, 26)
	_end("bru_grid")

	_begin("bru_slit")
	# blank wall with narrow slots, a stair core or a plant floor
	_bru_base(B_CONC_L)
	for x in [6, 15, 24]:
		_rect(x, 6, 3, 18, Color("141b1d"))
		_vline(x + 3, Color("c2c1b8"), 0.5, 6, 24)
	_streaks(K_SHADOW, 5, 0.3)
	_end("bru_slit")

	_begin("bru_lo_shop")
	# ground floor: glazing set back under a concrete beam
	_bru_base(B_CONC_D)
	_rect(0, 0, CELL, 6, B_CONC, 0.04)
	_hline(6, K_SHADOW, 0.8)
	_rect(1, 7, 30, 25, Color("10171a"))
	_rect(2, 8, 13, 22, Color("1e2c33"), 0.07)
	_rect(17, 8, 13, 22, Color("22323a"), 0.07)
	_hline(9, Color("6a8792"), 0.35, 2, 30)
	_vline(15, B_CONC_D, 1.0, 7, 32)
	_vline(16, B_CONC_D, 1.0, 7, 32)
	_rect(0, 30, CELL, 2, B_CONC_D)
	_end("bru_lo_shop")

	_begin("bru_lo_shutter")
	_bru_base(B_CONC)
	_rect(3, 5, 26, 27, K_STEEL_D)
	for y in range(6, 32, 2):
		_hline(y, K_STEEL, 0.8, 4, 28)
	_frame(3, 5, 26, 27, K_SHADOW)
	_blotch(K_RUST_D, 2, 3, 6, 0.3)
	_end("bru_lo_shutter")

	_begin("bru_lo_wall")
	# blind ground-floor wall with a service door and conduit
	_bru_base(B_CONC)
	_rect(20, 9, 9, 23, K_STEEL_D, 0.05)
	_frame(20, 9, 9, 23, K_SHADOW)
	_px(27, 21, K_BONE)
	_rect(5, 12, 6, 7, K_STEEL, 0.05)
	_frame(5, 12, 6, 7, K_SHADOW)
	_vline(8, K_STEEL_D, 1.0, 0, 12)
	_grad(1.0, 0.82)
	_end("bru_lo_wall")

	_begin("bru_band")
	_bru_base(B_CONC_L)
	_hline(15, K_SHADOW, 0.5)
	_hline(16, Color("c2c1b8"), 0.4)
	_end("bru_band")

	_begin("roof_conc")
	_fill(B_CONC_D.lerp(K_STEEL_D, 0.35), 0.06)
	_blotch(K_SHADOW, 4, 4, 9, 0.25)
	_blotch(K_SHADOW, 2, 3, 6, 0.15)
	_hline(0, B_CONC_D, 0.6)
	_vline(0, B_CONC_D, 0.6)
	_speck(B_CONC_D, 20, 0.4)
	_end("roof_conc")

	_begin("ivy")
	# planting that spills over a parapet; the gaps are see-through
	_fill(Color(0, 0, 0, 0), 0.0)
	for x in CELL:
		var l := _rng.randi_range(6, 26)
		if _rng.randf() < 0.25:
			l = _rng.randi_range(2, 8)
		for y in l:
			if _rng.randf() < 0.82 - 0.5 * float(y) / l:
				_im.set_pixel(x, y, _vary([K_GREEN, K_GREEN_D, K_GREEN_L, K_GREEN][_rng.randi() % 4], 0.12))
	_end("ivy")

	# ---- shop signs. Each cell holds two: "sign_v*" side by side (tall),
	# "sign_h*" stacked (wide). The lettering is invented strokes.
	var sign_cols := [[K_BONE, K_RED], [K_RED, K_BONE], [K_AMBER, K_BLACK], [Color("2f6b4a"), K_BONE], [K_BONE, K_BLUE], [K_BLACK, K_AMBER], [K_RED.darkened(0.2), K_AMBER], [K_BONE, K_BLACK]]
	for k in 4:
		_begin("sign_v%d" % k)
		for half in 2:
			var sc: Array = sign_cols[(k * 2 + half) % sign_cols.size()]
			_rect(half * 16, 0, 16, CELL, sc[0], 0.04)
			_frame(half * 16, 0, 16, CELL, K_SHADOW)
			for g in 3:
				_glyph(half * 16 + 4, 3 + g * 9, 8, sc[1])
		_streaks(K_RUST_D, 3, 0.25)
		_end("sign_v%d" % k)
		_begin("sign_h%d" % k)
		for half in 2:
			var sc: Array = sign_cols[(k * 2 + half + 3) % sign_cols.size()]
			_rect(0, half * 16, CELL, 16, sc[0], 0.04)
			_frame(0, half * 16, CELL, 16, K_SHADOW)
			for g in 3:
				_glyph(3 + g * 9, half * 16 + 4, 8, sc[1])
		_streaks(K_RUST_D, 3, 0.2)
		_end("sign_h%d" % k)

	_begin("awning")
	# market canvas: a faded marigold, the street's one warm note
	_fill(Color("c8843a"), 0.04)
	_blotch(Color("a66c30"), 4, 3, 8, 0.2)
	_blotch(Color("d39a52"), 3, 3, 7, 0.18)
	_streaks(Color("8a6a36"), 4, 0.2)
	_end("awning")

	_begin("stone_tree")
	# a carved wall relief: branching channels, used in the final hall
	_fill(Color("4f6258"), 0.05)
	_blotch(K_GREEN_D, 4, 3, 8, 0.3)
	_vline(16, K_SHADOW, 0.9, 6, 32)
	_vline(15, K_GREEN_L, 0.3, 6, 32)
	for k in 7:
		var y := 6 + k * 3
		var l := _rng.randi_range(4, 12)
		var s := 1 if k % 2 == 0 else -1
		for i in l:
			_mix(16 + s * i, y - i / 2, K_SHADOW, 0.85)
			_mix(16 + s * i, y - i / 2 - 1, K_GREEN_L, 0.2)
	_end("stone_tree")

	# ---- VR space: black volumes drawn in light. Lines glow; faces stay dark.
	var vr_line := Color("7fe6ff")
	var vr_dim := Color("1d6f8c")
	_begin("vr_floor")
	_fill(Color("04090d"), 0.0)
	_hline(16, vr_dim, 0.4)
	_vline(16, vr_dim, 0.4)
	_hline(0, vr_line, 0.75)
	_vline(0, vr_line, 0.75)
	_hline(31, vr_dim, 0.5)
	_vline(31, vr_dim, 0.5)
	_emit(0, 0, CELL, CELL, 0.10)
	_end("vr_floor")

	_begin("vr_wall")
	_fill(Color("050c11"), 0.0)
	_grad(1.0, 1.6)
	for i in [15, 16]:
		_hline(i, vr_dim, 0.35)
		_vline(i, vr_dim, 0.35)
	for i in [0, 31]:
		_hline(i, vr_line, 1.0)
		_vline(i, vr_line, 1.0)
	_hline(1, vr_line, 0.5)
	_hline(30, vr_line, 0.5)
	_vline(1, vr_line, 0.5)
	_vline(30, vr_line, 0.5)
	_hline(2, vr_dim, 0.5)
	_hline(29, vr_dim, 0.5)
	_emit(0, 0, CELL, CELL, 0.12)
	_end("vr_wall")

	_begin("vr_top")
	_fill(Color("03070a"), 0.0)
	for i in [0, 31]:
		_hline(i, vr_line, 1.0)
		_vline(i, vr_line, 1.0)
	_hline(1, vr_line, 0.45)
	_hline(30, vr_line, 0.45)
	_vline(1, vr_line, 0.45)
	_vline(30, vr_line, 0.45)
	_emit(0, 0, CELL, CELL, 0.12)
	_end("vr_top")

	# coloured volumes: amber for low cover, magenta for walls to press against
	for spec in [["vr_cover", Color("ffb347"), Color("9a5a12"), Color("2a1703")], ["vr_block", Color("ff5fd2"), Color("8a2a78"), Color("21061c")]]:
		var ln: Color = spec[1]
		var dm: Color = spec[2]
		_begin(String(spec[0]))
		_fill(spec[3], 0.0)
		_grad(1.0, 1.9)
		_hline(16, dm, 0.5)
		_vline(16, dm, 0.5)
		for i in [0, 31]:
			_hline(i, ln, 1.0)
			_vline(i, ln, 1.0)
		for i in [1, 30]:
			_hline(i, ln, 0.5)
			_vline(i, ln, 0.5)
		_emit(0, 0, CELL, CELL, 0.0)
		_end(String(spec[0]))
		_begin(String(spec[0]) + "_top")
		_fill((spec[3] as Color).lightened(0.08), 0.0)
		for i in [0, 31]:
			_hline(i, ln, 1.0)
			_vline(i, ln, 1.0)
		for i in [1, 30]:
			_hline(i, ln, 0.45)
			_vline(i, ln, 0.45)
		_emit(0, 0, CELL, CELL, 0.0)
		_end(String(spec[0]) + "_top")
