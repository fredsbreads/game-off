class_name DailyIntro
extends Control
## The daily run's start screen (the title screen's "Daily Speedrun"): what it
## is ("Race To Finish Level 25"), and Start, Leaderboard (once
## she's run a daily) and Back. Drawn in code like the Credits screen; main.gd
## passes it every press while it's open (handle() says which button).

const TITLE_SIZE := 52
const GOAL_SIZE := 30
const NOTE_SIZE := 18
const BUTTON_SIZE := Vector2(300, 64)
const BUTTON_GAP := 14.0
const WARN_GAP := 8.0   # between the note and "Not Beginner Friendly"
const BUTTONS_GAP := 22.0   # between the words and the buttons

var day := ""
var first_level := 21
var last_level := 25
var show_board := false  # the Leaderboard button (once she's run a daily)
var _sel := 0
var _keyboard := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open() -> void:
	_sel = 0
	_keyboard = false
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func _buttons() -> Array[String]:
	var b: Array[String] = ["start"]
	if show_board:
		b.append("board")
	b.append("back")
	return b


## A fresh press while it's open: "start", "board", "back" or "".
func handle(event: InputEvent, pos: Vector2) -> String:
	var ids := _buttons()
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		match code:
			KEY_UP:
				_keyboard = true
				_sel = posmod(_sel - 1, ids.size())
			KEY_DOWN:
				_keyboard = true
				_sel = posmod(_sel + 1, ids.size())
			KEY_ESCAPE, KEY_BACKSPACE, KEY_M:
				return "back"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT, KEY_LEFT, KEY_K, KEY_J, KEY_D, KEY_A, KEY_SHIFT:
				return ids[_sel]
		queue_redraw()
		return ""
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		for i in ids.size():
			if _button_rect(i).has_point(pos):
				_sel = i
				return ids[i]
	return ""


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


## The words over the buttons: title, goal, note, warning, and the gap under them.
func _head_h() -> float:
	return TITLE_SIZE + 30.0 + GOAL_SIZE + 14.0 + NOTE_SIZE + WARN_GAP + NOTE_SIZE + BUTTONS_GAP


func _layout_k() -> float:
	var h := _head_h() + _buttons().size() * (BUTTON_SIZE.y + BUTTON_GAP)
	return minf(1.0, minf((size.y - 24.0) / h, (size.x - 32.0) / 520.0))


func _top() -> float:
	var k := _layout_k()
	var h := _head_h() + _buttons().size() * (BUTTON_SIZE.y + BUTTON_GAP)
	return (size.y - h * k) / 2.0


func _button_rect(i: int) -> Rect2:
	var k := _layout_k()
	var y0 := _top() + _head_h() * k
	var s := BUTTON_SIZE * k
	return Rect2(Vector2((size.x - s.x) / 2.0, y0 + i * (s.y + BUTTON_GAP * k)), s)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.03))
	var k := _layout_k()
	var y := _top()
	y = _centred("DAILY SPEEDRUN", TITLE_SIZE, Palette.setting_secondary(), y, k, true)   # (the Flawless Color, as its button)
	y += 30.0 * k
	y = _centred("Race To Finish Level %d" % last_level, GOAL_SIZE, Color.WHITE, y, k)
	y += 14.0 * k
	y = _centred("From Level %d. Everyone Gets The Same Enemies." % first_level, NOTE_SIZE, Color(1, 1, 1, 0.6), y, k)
	y += WARN_GAP * k
	_centred("Not Beginner Friendly", NOTE_SIZE, Color(1, 0.45, 0.4, 0.9), y, k)   # (it starts at level 21)
	var ids := _buttons()
	for i in ids.size():
		var r := _button_rect(i)
		var primary := ids[i] == "start"
		var board := ids[i] == "board"   # (in the Flawless Color, as the title screen's Daily Speedrun)
		var gold := Palette.setting_secondary()
		var picked := _keyboard and i == _sel
		var fill := Color(MainMenu.TITLE_RED, 0.3) if primary else (Color(gold, 0.16) if board else Color(1, 1, 1, 0.07))
		if picked:
			fill = Color(fill, fill.a + 0.12)
		draw_rect(r, fill)
		var border := Color(1, 0.45, 0.5, 0.95) if primary else (Color(gold, 0.95) if board else Color(1, 1, 1, 0.55))
		draw_rect(r, Color.WHITE if picked else border, false, 2.0)
		var text: String = {"start": "START", "board": "Leaderboard", "back": "Back"}[ids[i]]
		var fs := int((30 if primary else MainMenu.LABEL_SIZE) * k)
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(r.position.x + (r.size.x - w) / 2.0, r.position.y + r.size.y / 2.0 + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold if board else Color.WHITE)


func _centred(text: String, fsize: int, col: Color, y: float, k: float, glow := false) -> float:
	var font := ThemeDB.fallback_font
	var s := int(fsize * k)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var at := Vector2((size.x - w) / 2.0, y + s * 0.8)
	if glow:
		for i in 12:
			draw_string(font, at + Vector2.RIGHT.rotated(i * TAU / 12.0) * 4.0, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(col, 0.08))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
	return y + s
