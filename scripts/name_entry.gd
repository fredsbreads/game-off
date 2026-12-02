class_name NameEntry
extends Control
## The daily leaderboard's name entry: on a phone, the game's own keyboard
## on screen (taps); on a computer, just the box to type in (and Done). No
## skipping it: a cleared daily is always posted. Names are
## checked by NameFilter. Emits submitted(name) or skipped. Drawn in code;
## main.gd passes it every press while it's open.

signal submitted(name: String)
signal skipped

const ROWS := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
const BOTTOM := ["shift", "space", "del"]   # (Done is up by the name, away from the letters; no Skip)
const BOTTOM_W := {"shift": 1.7, "space": 5.0, "del": 2.2}   # in keys

var text := ""
var why := ""        # why the last try was refused, shown under the name
var upper := false   # capitals: off to start; Shift (Aa) turns them on until pressed again
var _keys: Array = []   # [[Rect2, id], ...] (a letter or digit, or a BOTTOM id), laid out each draw
var _buttons: Array = []   # (a computer's: Skip and Done under the box)
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


var header := ""   # over it, e.g. "Daily Clear: 36.50s"

func open(start := "", over := "") -> void:
	header = over
	text = start
	why = ""
	upper = false
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func handle(event: InputEvent, pos: Vector2) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
		match code:
			KEY_BACKSPACE:
				_press("del")
			KEY_ENTER, KEY_KP_ENTER:
				_press("done")
			_:
				var c := char(k.unicode) if k.unicode > 0 else ""
				if c == " ":
					_press("space")
				elif c != "" and ((c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9")):
					_type(c)
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		for key in _keys + _buttons:
			if (key[0] as Rect2).grow(2.0).has_point(pos):
				_press(key[1])
				return


func _press(id: String) -> void:
	match id:
		"shift":
			upper = not upper
		"space":
			if text.length() < NameFilter.MAX_LEN and text != "" and not text.ends_with(" "):
				text += " "
		"del":
			text = text.left(maxi(text.length() - 1, 0))
		"skip":
			close()
			skipped.emit()
		"done":
			var reasons: Array = []
			var name := NameFilter.check(text, reasons)
			if name == "":
				why = str(reasons.back()) if not reasons.is_empty() else "Try Another Name"
			else:
				close()
				submitted.emit(name)
		_:
			_type(id.to_upper() if upper else id.to_lower())   # (Shift stays as it is)
	queue_redraw()


func _type(c: String) -> void:
	if text.length() < NameFilter.MAX_LEN:
		text += c
		why = ""
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.03))   # (solid: nothing showing through)
	var kw := minf((size.x - 40.0) / 10.6, 68.0)   # one key's width
	var kh := minf(kw * 0.78, (size.y - 210.0) / 5.6)
	var gap := kw * 0.08
	var k := clampf(kh / 52.0, 0.55, 1.0)
	var y := maxf(size.y * (0.04 if Hud.is_touch() else 0.24), 8.0)   # (a computer's: no keyboard under it, so lower)
	if header != "":   # (what she's just done: her clear, and its time)
		var hs0 := int(22 * k)
		draw_string(font, Vector2((size.x - font.get_string_size(header, HORIZONTAL_ALIGNMENT_LEFT, -1, hs0).x) / 2.0, y + hs0 * 0.8), header, HORIZONTAL_ALIGNMENT_LEFT, -1, hs0, Color.WHITE)
		y += hs0 + 6.0 * k
	var title := "YOUR NAME"
	var ts := int(40 * k)
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	for i in 12:
		draw_string(font, Vector2((size.x - tw) / 2.0, y + ts * 0.8) + Vector2.RIGHT.rotated(i * TAU / 12.0) * 4.0, title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(MainMenu.TITLE_TEXT_RED, 0.08))
	draw_string(font, Vector2((size.x - tw) / 2.0, y + ts * 0.8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, MainMenu.TITLE_TEXT_RED)
	y += ts + 4.0
	var sub := "For The Leaderboard. It Can't Be Changed Later."
	var ss := int(18 * k)
	draw_string(font, Vector2((size.x - font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x) / 2.0, y + ss * 0.8), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Palette.setting_secondary())
	y += ss + 12.0 * k
	# The name, in its box, with a blinking cursor.
	var bw := minf(kw * 7.0, size.x - 40.0)
	var bh := kh * 1.1
	var done_w := kw * 2.2 if Hud.is_touch() else 0.0   # (a phone's Done: beside the box, away from the keys)
	var box := Rect2(Vector2((size.x - bw - done_w - gap * 2.0) / 2.0 if done_w > 0.0 else (size.x - bw) / 2.0, y), Vector2(bw, bh))
	draw_rect(box, Color(1, 1, 1, 0.06))
	draw_rect(box, Color(1, 1, 1, 0.6), false, 2.0)
	var ns := int(30 * k)
	var nw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
	var nx := box.position.x + (box.size.x - nw) / 2.0
	var ny := box.position.y + box.size.y / 2.0 + ns * 0.35
	draw_string(font, Vector2(nx, ny), text, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, Color.WHITE)
	if fmod(_t, 1.0) < 0.6:
		draw_rect(Rect2(Vector2(nx + nw + 3.0, ny - ns * 0.75), Vector2(3.0, ns * 0.85)), Palette.setting_secondary())
	_keys.clear()
	_buttons.clear()
	if done_w > 0.0:
		_key(Rect2(Vector2(box.end.x + gap * 2.0, y), Vector2(done_w, bh)), "done", "Done", true, k)
		_buttons = _keys.duplicate()
		_keys.clear()
	y += bh + 6.0
	var es := int(16 * k)
	var note := why if why != "" else "%d-%d Letters Or Numbers" % [NameFilter.MIN_LEN, NameFilter.MAX_LEN]
	draw_string(font, Vector2((size.x - font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, es).x) / 2.0, y + es * 0.8), note, HORIZONTAL_ALIGNMENT_LEFT, -1, es,
			Color(1, 0.45, 0.4) if why != "" else Color(1, 1, 1, 0.4))
	y += es + 12.0 * k
	if not Hud.is_touch():
		# A computer: type it. Done under it (Enter).
		var hint := "Type Your Name, Then Press Enter"
		var hs := int(18 * k)
		draw_string(font, Vector2((size.x - font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x) / 2.0, y + hs * 0.8), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(1, 1, 1, 0.7))
		y += hs + 22.0 * k
		var w := kw * 2.6
		_key(Rect2(Vector2((size.x - w) / 2.0, y), Vector2(w, kh)), "done", "Done", true, k)
		_buttons = _keys.duplicate()
		_keys.clear()
		return
	# The keys.
	for row in ROWS:
		var row_w: float = row.length() * kw + (row.length() - 1) * gap
		var x := (size.x - row_w) / 2.0
		for c in row:
			var label: String = c if (c >= "0" and c <= "9") or upper else c.to_lower()
			_key(Rect2(Vector2(x, y), Vector2(kw, kh)), c, label, false, k)
			x += kw + gap
		y += kh + gap
	var total := 0.0
	for id in BOTTOM:
		total += BOTTOM_W[id] * kw
	total += (BOTTOM.size() - 1) * gap
	var bx := (size.x - total) / 2.0
	for id in BOTTOM:
		var w: float = BOTTOM_W[id] * kw
		var label: String = {"shift": "Aa", "space": "Space", "del": "Delete", "skip": "Skip", "done": "Done"}[id]
		_key(Rect2(Vector2(bx, y), Vector2(w, kh)), id, label, id == "done" or (id == "shift" and upper), k)
		bx += w + gap


func _key(r: Rect2, id: String, label: String, lit: bool, k: float) -> void:
	var font := ThemeDB.fallback_font
	var primary := id == "done"
	draw_rect(r, Color(MainMenu.TITLE_RED, 0.35) if primary else Color(1, 1, 1, 0.16 if lit else 0.07))
	draw_rect(r, Color(1, 0.45, 0.5, 0.95) if primary else Color(1, 1, 1, 0.45), false, 2.0)
	var fs := int((24 if label.length() == 1 else 19) * k)
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(r.position.x + (r.size.x - w) / 2.0, r.position.y + r.size.y / 2.0 + fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	_keys.append([r, id])
