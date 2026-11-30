class_name LeaderboardScreen
extends Control
## Today's daily-run leaderboard (from the daily run's end screen): the top
## ten, and her own place under them if she's further down. Drawn in code like
## the Credits screen; main.gd passes it every press while it's open. Any key,
## click or tap closes it.

signal closed

const TITLE_SIZE := 44
const DATE_SIZE := 20
const ROW_SIZE := 24
const LINE := 36.0
const HINT_SIZE := 18
const HEAD_H := 24.0   # the column names over the rows
const FLAWLESS_X := 0.7   # where the flawless column's right edge is (of the width)

var day := ""
var status := ""      # "Loading...", an error, or "" once the board's in
var top: Array = []   # [[rank, name, seconds, peak flawless], ...]
var me: Array = []    # her own row, or []
var my_name := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open(for_day: String, name: String, first_status := "Loading...") -> void:
	day = for_day
	my_name = name
	status = first_status
	top = []
	me = []
	visible = true
	queue_redraw()


## The board's in (main.gd, from DailyBoard.fetch).
func show_board(board: Dictionary) -> void:
	top = board.get("top", [])
	me = board.get("me", [])
	status = board.get("error", "")
	if status == "" and top.is_empty():
		status = "No Times Yet Today. Easy First Place!"
	queue_redraw()


func close() -> void:
	visible = false
	closed.emit()


## While it's posting her time (her first clear: straight on from her name),
## presses do nothing (main.gd unlocks it once the board's in).
var locked := false

func handle(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton:
		close()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.03))
	var rows := top.size() + (2 if not me.is_empty() and int(me[0]) > top.size() else 0)
	var block_h := TITLE_SIZE + 10.0 + DATE_SIZE + 28.0 + HEAD_H + LINE * maxf(rows, 1.0) + 26.0 + HINT_SIZE
	var block_w := 540.0
	var k := minf(1.0, minf((size.x - 32.0) / block_w, (size.y - 20.0) / block_h))
	var y := (size.y - block_h * k) / 2.0
	y = _centred("LEADERBOARD", TITLE_SIZE, MainMenu.TITLE_TEXT_RED, y, k, true)
	y += 10.0 * k
	y = _centred("Daily Speedrun  " + day, DATE_SIZE, Color(1, 1, 1, 0.55), y, k)
	y += 28.0 * k
	if status != "":
		_centred(status, ROW_SIZE, Color(1, 1, 1, 0.8), y, k)
		y += LINE * k
	else:
		var left := (size.x - block_w * k) / 2.0
		_heads(left, y, block_w * k, k)
		y += HEAD_H * k
		for row in top:
			_row(row, left, y, block_w * k, k)
			y += LINE * k
		if not me.is_empty() and int(me[0]) > top.size():
			_centred("...", ROW_SIZE, Color(1, 1, 1, 0.4), y, k)
			y += LINE * k
			_row(me, left, y, block_w * k, k)
			y += LINE * k
	y += 26.0 * k - LINE * k + ROW_SIZE * k
	if not locked:   # (while it's posting, nothing to press)
		_centred("Tap To Go Back" if Hud.is_touch() else "Press Any Key To Go Back", HINT_SIZE, Color(1, 1, 1, 0.45), y, k)


## The columns' names, over their numbers.
func _heads(left: float, y: float, w: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var s := int(14 * k)
	var col := Color(1, 1, 1, 0.45)
	var fw := font.get_string_size("FLAWLESS", HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string(font, Vector2(left + w * FLAWLESS_X - fw, y + s), "FLAWLESS", HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
	var tw := font.get_string_size("TIME", HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string(font, Vector2(left + w - tw, y + s), "TIME", HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


## A place: its number, the name, her peak flawless streak, the time; hers lit up.
func _row(row: Array, left: float, y: float, w: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var s := int(ROW_SIZE * k)
	var mine := not me.is_empty() and int(row[0]) == int(me[0])
	if mine:
		draw_rect(Rect2(left - 10.0 * k, y - 4.0 * k, w + 20.0 * k, LINE * k - 2.0 * k), Color(Palette.setting_secondary(), 0.16))
	var col := Palette.setting_secondary() if mine else Color(1, 1, 1, 0.92)
	var base := y + s * 0.85
	var rank := "#%d" % int(row[0])
	draw_string(font, Vector2(left, base), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(col, 0.6 if not mine else 1.0))
	draw_string(font, Vector2(left + 70.0 * k, base), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
	var fl := str(int(row[3])) if row.size() > 3 else "-"
	var flw := font.get_string_size(fl, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string(font, Vector2(left + w * FLAWLESS_X - flw, base), fl, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(col, 0.75 if not mine else 1.0))
	var t: String = DailyBoard.board_time_text(float(row[2]))
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string(font, Vector2(left + w - tw, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


## A line of text centred across the screen at y (its top), scaled by k.
## Returns the y under it.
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
