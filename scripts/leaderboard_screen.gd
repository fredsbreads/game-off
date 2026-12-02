class_name LeaderboardScreen
extends Control
## The daily run's leaderboard (from its start and end screens): the top
## ten, and her own place under them if she's further down. It opens on
## today; arrows either side of the date (or Left / Right) step to earlier
## days and back. Drawn in code like the Credits screen; main.gd passes it
## every press while it's open (it fetches the day: day_changed). Any other
## key, click or tap closes it.

signal closed
signal day_changed(day: String)

## The first daily (no boards before it).
const FIRST_DAY := "2026-11-28"
const ARROW_SIZE := Vector2(40, 34)
const DAY_SIZE := 22    # the date, between its arrows
const DAY_ROW := 38.0   # that line's height (the arrows' boxes)
const ARROW_GAP := 18.0 # between the date and an arrow

const TITLE_SIZE := 44
const DATE_SIZE := 20
const ROW_SIZE := 24
const LINE := 36.0
const HINT_SIZE := 18
const HEAD_H := 24.0   # the column names over the rows
const FLAWLESS_X := 0.7   # where the flawless column's right edge is (of the width)

var day := ""          # the board shown
var today := ""        # (no later boards)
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
	today = for_day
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
	_pending_dir = 0
	visible = false
	closed.emit()


## While it's posting her time (her first clear: straight on from her name),
## presses do nothing (main.gd unlocks it once the board's in).
var locked := false

## Keys: the game's left inputs (A, J, Left, Left Shift) a day back, its
## right inputs (D, K, Right, Right Shift) a day on, both together closes it,
## as does any other key. Clicks and taps: on an arrow (a generous area
## round it), that day; anywhere else closes it.
func handle(event: InputEvent, pos := Vector2.ZERO) -> void:
	if locked:
		return
	if event is InputEventKey:
		var dir := 0
		if event.is_action_pressed("tp_vertical", true):
			dir = -1
		elif event.is_action_pressed("tp_forward", true):
			dir = 1
		if dir == 0:
			close()
		elif _pending_dir == -dir:   # (the other one, just now: both)
			_pending_dir = 0
			close()
		else:
			if _pending_dir == dir:
				_step(dir)   # (the same one again: the first counts at once)
			_pending_dir = dir
			_pending_t = BOTH_WINDOW
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		for dir in [-1, 1]:
			if _can_step(dir) and _arrow_hit(dir).has_point(pos):
				_step(dir)
				return
		close()


## A left or right key waits this long (seconds) for the other, both
## together closing the board (as the game's diagonal waits for its pair).
const BOTH_WINDOW := 0.08
var _pending_dir := 0
var _pending_t := 0.0


## Where a click or tap counts for an arrow: well beyond its box (half its
## size again each way, and a little more up and down on a phone).
func _arrow_hit(dir: int) -> Rect2:
	var r := _arrow_rect(dir)
	return r.grow_individual(r.size.x * 0.6, r.size.y * 0.6, r.size.x * 0.6, r.size.y * 0.6)


## Another day's board: a day back (-1) or on (1), not past today or before
## FIRST_DAY.
func _step(dir: int) -> void:
	if not _can_step(dir):
		return
	day = _day_plus(day, dir)
	status = "Loading..."
	top = []
	me = []
	day_changed.emit(day)
	queue_redraw()


func _can_step(dir: int) -> bool:
	return day > FIRST_DAY if dir < 0 else day < today


static func _day_plus(d: String, n: int) -> String:
	var t := Time.get_unix_time_from_datetime_string(d + "T12:00:00")
	return Time.get_date_string_from_unix_time(int(t) + n * 86400)


func _process(delta: float) -> void:
	if _pending_dir != 0:
		_pending_t -= delta
		if _pending_t <= 0.0:
			var dir := _pending_dir
			_pending_dir = 0
			if visible:
				_step(dir)
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.03))
	var rows := top.size() + (2 if not me.is_empty() and int(me[0]) > top.size() else 0)
	var block_h := TITLE_SIZE + 10.0 + DATE_SIZE + 6.0 + DAY_ROW + 18.0 + HEAD_H + LINE * maxf(rows, 1.0) + 26.0 + HINT_SIZE
	var block_w := 540.0
	var k := minf(1.0, minf((size.x - 32.0) / block_w, (size.y - 20.0) / block_h))
	var y := (size.y - block_h * k) / 2.0
	y = _centred("LEADERBOARD", TITLE_SIZE, MainMenu.TITLE_TEXT_RED, y, k, true)
	y += 10.0 * k
	y = _centred("Daily Speedrun", DATE_SIZE, Color(1, 1, 1, 0.55), y, k)
	y += 6.0 * k
	# The date, its arrows either side (a day back, a day on).
	_date_y = y
	_k = k
	var dl := _day_label()
	var ds := int(DAY_SIZE * k)
	var dw := font.get_string_size(dl, HORIZONTAL_ALIGNMENT_LEFT, -1, ds).x
	draw_string(font, Vector2((size.x - dw) / 2.0, y + DAY_ROW * k / 2.0 + ds * 0.35), dl, HORIZONTAL_ALIGNMENT_LEFT, -1, ds, Color(1, 1, 1, 0.9))
	for dir in [-1, 1]:
		if _can_step(dir):
			_draw_arrow(dir)
	y += (DAY_ROW + 18.0) * k
	if status != "":
		var shown := status
		if day != today and shown.begins_with("No Times Yet Today"):
			shown = "No Times That Day"
		_centred(shown, ROW_SIZE, Color(1, 1, 1, 0.8), y, k)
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
		_centred("Arrows: Other Days. Tap Elsewhere To Go Back" if Hud.is_touch() else "Left / Right: Other Days. Both Or Any Other Key To Go Back", HINT_SIZE, Color(1, 1, 1, 0.45), y, k)


var _date_y := 0.0   # (the date line's top, and the scale: laid out each draw)
var _k := 1.0

func _day_label() -> String:
	return day + ("  (Today)" if day == today else "")


## An arrow beside the date: a box with a chevron. (Placed for the date's
## widest label, with "(Today)", so they don't move as the day changes.)
func _arrow_rect(dir: int) -> Rect2:
	var s := ARROW_SIZE * _k
	var widest := ThemeDB.fallback_font.get_string_size(day + "  (Today)", HORIZONTAL_ALIGNMENT_LEFT, -1, int(DAY_SIZE * _k)).x
	var cx := size.x / 2.0 + dir * (widest / 2.0 + ARROW_GAP * _k + s.x / 2.0)
	return Rect2(Vector2(cx - s.x / 2.0, _date_y + (DAY_ROW * _k - s.y) / 2.0), s)


func _draw_arrow(dir: int) -> void:
	var r := _arrow_rect(dir)
	draw_rect(r, Color(1, 1, 1, 0.07))
	draw_rect(r, Color(1, 1, 1, 0.45), false, 2.0)
	var c := r.get_center()
	var w := r.size.y * 0.2
	var pts := PackedVector2Array([c + Vector2(w * 0.6 * dir * -1, -w), c + Vector2(w * 0.6 * dir, 0), c + Vector2(w * 0.6 * dir * -1, w)])
	draw_polyline(pts, Color.WHITE, 3.0 * maxf(_k, 0.6))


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
