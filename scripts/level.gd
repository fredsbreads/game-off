class_name Level
extends Node2D
## Owns the endless floor and ceiling and the enemies on them.
## Builds it ahead of the player by laying enemy chains end to end: the
## hand-made patterns for levels 1-3, generated chains from level 4 (see
## patterns.gd). Draws the visible part as grey boxes.
##
## The ground is still a strip of tiles so hazards (e.g. spikes) can come
## back later as pattern steps; for now it's all plain ground.

const AHEAD_TILES := 48            # always have this much level built ahead
const RUNWAY_TILES := 56.0 / 3.0   # the first enemy appears this far in (off screen at the start; 2/3 of the old 28)
const SIGN_EVERY := 50             # distance marker every N tiles

const GROUND_A := Color(0.36, 0.38, 0.44)
const GROUND_B := Color(0.32, 0.34, 0.40)
const GROUND_TOP := Color(0.55, 0.58, 0.66)
const SPIKE_COLOR := Color(0.85, 0.85, 0.9)
const SIGN_COLOR := Color(0.6, 0.62, 0.7, 0.6)

# The forest background (Settings.background "forest"): a night-forest
# parallax recoloured a muted sepia (assets/backgrounds/forest, far to near),
# trimmed and scaled so its forest floor sits on the floor and its canopy's
# edge at the ceiling; earth under the floor, grass along it; a wooden ceiling
# above. Muted so she and the enemies stand out on it.
const FOREST_LAYERS := [
	preload("res://assets/backgrounds/forest/0.png"), preload("res://assets/backgrounds/forest/1.png"),
	preload("res://assets/backgrounds/forest/2.png"), preload("res://assets/backgrounds/forest/3.png"),
]
const FOREST_GRASS := preload("res://assets/backgrounds/forest/grass.png")
const FOREST_FLOOR_ROW := 300.0   # the art's forest floor (its pixel row): on the floor
const FOREST_TOP_ROW := 95.0      # the canopy's edge: at the ceiling
const FOREST_PARALLAX := Vector2(0.06, 0.4)   # how much the farthest and nearest layers move with her
const EARTH := Color(0.22, 0.11, 0.09)
const EARTH_DEPTH := 24.0         # the least earth there is before its fade (a phone's little ground)
const FADE_STEPS := 8             # its fade into the dark, along the screen's bottom edge
const FADE_STEP_H := 10.0
const EARTH_DARK := Color(0.04, 0.03, 0.03)   # (only past the bottom edge)
const STONE_LAYERS := 3           # stones scattered down through the earth, in bands this deep
const STONE_LAYER_H := 40.0
const TURF := Color(0.16, 0.28, 0.15)   # the floor's top edge, under the grass
const TURF_H := 8.0
const GRASS_TINT := Color(1.45, 1.0, 0.5)   # the grass art's teal, to a muted olive
const WOOD := Color(0.21, 0.12, 0.08)       # the ceiling and everything above it
const FLOOR_VEIL := Color(0.32, 0.34, 0.40, 0.1)

var start_x := 0.0
var tiles := PackedByteArray()
var enemies: Array[Enemy] = []
## Enemies are added here (a layer above the grey freeze effect, so they
## keep their colour during the kill pause). Set by main.gd.
var enemy_parent: Node = self
## The level whose chains are being laid out (set by main.gd).
var level := 1
## Each chain laid so far: {start, row, name, enemies}. Used to rebuild what's
## ahead on a level-up, and to name the chain the player died in.
var sections: Array = []
# Killed enemies' bodies: they stay where they fell until well behind.
var corpses: Array = []

# Practice mode: no enemies at all (N key, or the button on the pause
# screen). Static, so it stays on across retries.
static var enemies_off := false

## How much more the progression bar can take before it's full (main.gd
## keeps it up to date). In the level before the knight's debut, once the
## chains already laid could fill it, no more are laid until it's decided: so
## the debut level starts on a clear screen, with the knight alone first.
var bar_room := INF
const HOLD_AT_LEVEL := Patterns.KNIGHT_DEBUT_LEVEL - 1
const NINJA_HOLD_AT_LEVEL := Patterns.NINJA_DEBUT_LEVEL - 1   # (the same for the ninja's debut)
const MASTER_HOLD_AT_LEVEL := Patterns.MASTER_DEBUT_LEVEL - 1   # (and the master's)
const SHADOW_HOLD_AT_LEVEL := Patterns.SHADOW_DEBUT_LEVEL - 1   # (and the Shadow's)
var _held := false
var _knight_intro_done := false   # the debut level opens with a knight alone, once
var _ninja_intro_done := false    # ...and his with a ninja alone
var _master_intro_done := false   # ...and the master's
var _shadow_intro_done := false   # ...and the Shadow's
var test_chain := ""   # (testing) the first chain, written out: see Patterns.parse_chain
var grunts_next := false   # the next chain laid is grunts only (after an auto-chain, see main.gd)
## Her debut waits while this is on (main.gd: while the auto-chain plays),
## so it never plays through her; knight-free chains come instead.
var debut_wait := false
## No new chains are laid while this is on (main.gd: during the auto-chain),
## so nothing new comes on screen mid-chain; when it's off again the next one
## starts past the screen's right edge.
var spawn_hold := false
var _started := false
var _cursor := RUNWAY_TILES        # where the next chain's first enemy goes
var _cursor_row := Rules.Row.FLOOR # ...and its row (the row the last one ended in)
var _rng := RandomNumberGenerator.new()
var _view_left := 0.0
var _view_size := Vector2(1024, 576)


func _ready() -> void:
	_rng.randomize()


func set_seed(value: int) -> void:
	_rng.seed = value


## The daily run (main.gd): everyone's chains the same that day. Each chain is
## made from its own seed (the day's, the level, and how many chains this
## level has laid so far), so a run that levels up sooner or later, or plays
## an auto-chain, still meets the same chains at each level. 0: off.
var daily_seed := 0
var _daily_laid := {}   # level -> chains laid at it


func _daily_reseed() -> void:
	var n: int = _daily_laid.get(level, 0)
	_rng.seed = ("%d/%d/%d" % [daily_seed, level, n]).hash()
	_daily_laid[level] = n + 1


func ensure_generated(player_x: float) -> void:
	while _cursor < player_x + AHEAD_TILES:
		if spawn_hold or _could_level_up(player_x):
			_held = true
			break
		if _held:
			# Picking up again (a level-up, or the chains that could have done
			# it were dropped): start just past the right edge of the screen,
			# never popping in.
			_held = false
			_cursor = maxf(_cursor, player_x + CameraRig.VIEW_TILES - CameraRig.HOME_TILES + 1.0)
		var laid_at := [level, int(_daily_laid.get(level, 0))]
		if daily_seed != 0:
			_daily_reseed()
		var pattern := _pick_pattern()
		if _is_debut(pattern.get("name", "")):
			_cursor_row = Rules.Row.FLOOR   # her debut: on the floor
		_append_pattern(pattern)
		if daily_seed != 0:
			sections.back()["daily"] = laid_at   # (thrown away, its number is used again)
	while tiles.size() < _cursor + Patterns.BREAK:
		tiles.append(Rules.Tile.GROUND)


## Levels 1-3: a weighted pick from that level's hand-made pool.
## Level 4+: a freshly generated chain.
func _pick_pattern() -> Dictionary:
	if not _started:
		_started = true
		_knight_intro_done = level > Patterns.KNIGHT_DEBUT_LEVEL   # a run started past it has no debut
		_ninja_intro_done = level > Patterns.NINJA_DEBUT_LEVEL
		_master_intro_done = level > Patterns.MASTER_DEBUT_LEVEL
		_shadow_intro_done = level > Patterns.SHADOW_DEBUT_LEVEL
	# A chain written out by hand (testing: --chain=, or ?chain= on the web):
	# the run's first chain.
	if test_chain != "":
		var p := Patterns.parse_chain(test_chain, _rng)
		test_chain = ""
		if p["errors"].is_empty():
			p["name"] = "test chain: " + str(p["steps"])
			return p
		push_warning("test chain: " + ", ".join(p["errors"]))
		print("TEST CHAIN ERRORS: ", ", ".join(p["errors"]))
	# Right after every other auto-chain (main.gd): a chain of grunts only.
	# A debut due now comes first; the grunts follow it.
	if grunts_next and not _debut_due():
		grunts_next = false
		var grunts := Patterns.generate(level, _rng, false, false, false, false)
		grunts["name"] = "grunts after auto: " + str(grunts["steps"])
		return grunts
	# Her debut: the first chain from level 5 on (later, if the power-up held
	# it back past then), and no knight before it.
	if level >= Patterns.KNIGHT_DEBUT_LEVEL and not _knight_intro_done:
		if debut_wait:
			return Patterns.generate(level, _rng, false, false)
		_knight_intro_done = true
		return Patterns.knight_alone(_rng)
	# The same for the ninja's debut (level 10).
	if level >= Patterns.NINJA_DEBUT_LEVEL and not _ninja_intro_done:
		if debut_wait:
			return Patterns.generate(level, _rng, true, false)
		_ninja_intro_done = true
		return Patterns.ninja_alone(_rng)
	# And the master's (level 15).
	if level >= Patterns.MASTER_DEBUT_LEVEL and not _master_intro_done:
		if debut_wait:
			return Patterns.generate(level, _rng, true, true, false)
		_master_intro_done = true
		return Patterns.master_alone(_rng)
	# And the Shadow's (level 20).
	if level >= Patterns.SHADOW_DEBUT_LEVEL and not _shadow_intro_done:
		if debut_wait:
			return Patterns.generate(level, _rng, true, true, true, false)
		_shadow_intro_done = true
		return Patterns.shadow_chain(level, _rng, true)
	if level >= Patterns.FIRST_GENERATED_LEVEL:
		return Patterns.generate(level, _rng, _knight_intro_done or level < Patterns.KNIGHT_DEBUT_LEVEL, _ninja_intro_done, _master_intro_done, _shadow_intro_done)
	var pool := Patterns.pool_for_level(level)
	var total := 0.0
	for entry in pool:
		total += float(entry["weight"])
	var roll := _rng.randf() * total
	var chosen: Dictionary = pool.back()["pattern"]
	for entry in pool:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			chosen = entry["pattern"]
			break
	var parsed := Patterns.parse(chosen["steps"])
	parsed["name"] = chosen["name"]
	return parsed


## True if the enemies still ahead of her could, at best (every one killed,
## a PERFECT), fill the rest of the bar. Ones she's already left behind
## (a dropped chain's leftovers) don't count: they can't level her up.
func _could_level_up(player_x: float) -> bool:
	# Levels flow straight into each other, except into a debut.
	if level != HOLD_AT_LEVEL and level != NINJA_HOLD_AT_LEVEL and level != MASTER_HOLD_AT_LEVEL and level != SHADOW_HOLD_AT_LEVEL:
		return false
	var best := 0.0
	for e in enemies:
		if not is_instance_valid(e) or not e.alive or Rules.knight_passed(e.tile_x - player_x):
			continue
		var k := e as Knight
		best += float(Rules.KNIGHT_POINTS * k.hits_left()) if k else 1.0
	best *= float(Progression.MULTIPLIER["PERFECT"])
	return best > 0.0 and best >= bar_room - 0.001


func _append_pattern(pattern: Dictionary) -> void:
	var section := {"start": _cursor, "row": _cursor_row, "name": pattern["name"], "enemies": [], "ids": []}
	var shape: Array = pattern["enemies"]
	var knights: Array = pattern.get("knights", [])
	var last_row := _cursor_row
	var knight: Knight = null
	var by_group := {}   # each teleporter, by her group (two teleporters' spots can interleave)
	for i in shape.size():
		var e: Vector2 = shape[i]
		var row: int = _cursor_row if int(e.y) == 0 else 1 - _cursor_row
		last_row = row
		if enemies_off:
			continue   # keep the layout the same, just empty
		var group: int = int(knights[i]) if not knights.is_empty() else -1
		if group >= 0 and by_group.has(group):
			by_group[group].path.append(Vector2(_cursor + e.x, row))   # one of her later spots
			continue
		var enemy: Enemy
		if group >= 0:
			if Patterns.is_shadow_group(group):
				var sh := Shadow.new()
				for path in pattern.get("shadow_paths", []):
					var abs_path: Array[Vector2] = []
					for c in path:
						abs_path.append(Vector2(_cursor + c.x, _cursor_row if int(c.y) == 0 else 1 - _cursor_row))
					sh.rounds.append(abs_path)
				knight = sh
			elif Patterns.is_master_group(group):
				knight = Master.new()
			elif Patterns.is_ninja_group(group):
				knight = Ninja.new()
			else:
				knight = Knight.new()
			knight.debut = _is_debut(pattern["name"])
			by_group[group] = knight
			knight.path.append(Vector2(_cursor + e.x, row))
			enemy = knight
		else:
			enemy = Enemy.new()
		enemy.tile_x = _cursor + e.x
		enemy.row = row
		enemy_parent.add_child(enemy)
		enemies.append(enemy)
		section["enemies"].append(enemy)
		section["ids"].append(enemy.get_instance_id())
	sections.append(section)
	var last: Vector2 = shape.back()
	_cursor += last.x + Patterns.break_gap(level) + float(pattern.get("tail", 0.0))   # (the Shadow's: room so nothing else shows while she's fought)
	_cursor_row = last_row


## True if the next chain laid would be a debut (one due at this level, not
## held back by debut_wait).
func _debut_due() -> bool:
	if debut_wait:
		return false
	return (level >= Patterns.KNIGHT_DEBUT_LEVEL and not _knight_intro_done) \
			or (level >= Patterns.NINJA_DEBUT_LEVEL and not _ninja_intro_done) \
			or (level >= Patterns.MASTER_DEBUT_LEVEL and not _master_intro_done) \
			or (level >= Patterns.SHADOW_DEBUT_LEVEL and not _shadow_intro_done)


## True while a debut (the knight's, the ninja's) is still to come at this
## level, or is laid but not yet reached (so it can be moved, see main.gd _add_charge).
func debut_pending() -> bool:
	if level < Patterns.KNIGHT_DEBUT_LEVEL:
		return false
	if not _knight_intro_done:
		return true
	if level >= Patterns.NINJA_DEBUT_LEVEL and not _ninja_intro_done:
		return true
	if level >= Patterns.MASTER_DEBUT_LEVEL and not _master_intro_done:
		return true
	if level >= Patterns.SHADOW_DEBUT_LEVEL and not _shadow_intro_done:
		return true
	for e in enemies:
		var k := e as Knight
		if k and k.debut and k.alive and not k.engaged:
			return true
	return false


## The auto-chain cut down a debut (main.gd _kill): it doesn't count, she's
## laid again, alone, as the next chain (the one after the auto-chain), and
## fought by hand. (Nothing is laid during the auto-chain: see spawn_hold.)
func redo_debut(k: Knight) -> void:
	if k is Shadow:
		_shadow_intro_done = false
	elif k is Master:
		_master_intro_done = false
	elif k is Ninja:
		_ninja_intro_done = false
	else:
		_knight_intro_done = false


## A teleporter's debut chain (one alone, opening its level).
static func _is_debut(name: String) -> bool:
	return name.begins_with("knight alone") or name.begins_with("ninja alone") or name.begins_with("master alone") \
			or name.begins_with("shadow alone")


## No chain starts before x (tiles): a breather (after an auto-chain).
func push_cursor(x: float) -> void:
	_cursor = maxf(_cursor, x)


## Lays enemies at exact spots: each Vector2 is (tiles from x, 0 = `row` /
## 1 = the other row). The tutorial's, where step notation's 6-tile steps
## don't fit.
func lay_shape(shape: Array, name: String, x: float, row: int) -> void:
	var enemies: Array[Vector2] = []
	for v in shape:
		enemies.append(v)
	_cursor = x
	_cursor_row = row
	_append_pattern({"enemies": enemies, "name": name})


## Lays a hand-made chain (step notation, see Patterns.parse) with its first
## enemy at x in `row` (the tutorial's). The next chain goes after it as usual.
func lay(steps: String, name: String, x: float, row: int) -> void:
	var p := Patterns.parse(steps)
	p["name"] = name
	_cursor = x
	_cursor_row = row
	_append_pattern(p)


## Switches enemies off (removes every one) or back on (enemies spawn again
## from from_x, e.g. just off the right edge of the screen).
func set_enemies_off(off: bool, from_x: float) -> void:
	enemies_off = off
	if off:
		for e in enemies:
			if is_instance_valid(e):
				e.queue_free()
		enemies.clear()
		for section in sections:
			section["enemies"] = []
	else:
		rebuild_ahead(from_x)


## On a level-up: throw away every chain that starts beyond `from_x` (not on
## screen yet) and lay new ones at the current level. Chains already on
## screen stay as they are.
func rebuild_ahead(from_x: float) -> void:
	while not sections.is_empty() and float(sections.back()["start"]) > from_x:
		var section: Dictionary = sections.pop_back()
		if section["name"].begins_with("knight alone"):
			_knight_intro_done = false   # her debut was thrown away unmet: it's laid again
		if section["name"].begins_with("ninja alone"):
			_ninja_intro_done = false
		if section["name"].begins_with("master alone"):
			_master_intro_done = false
		if section["name"].begins_with("shadow alone"):
			_shadow_intro_done = false
		if section["name"].begins_with("grunts after auto"):
			grunts_next = true   # (thrown away unmet: laid again)
		if section.has("daily"):
			var lv: int = section["daily"][0]
			_daily_laid[lv] = mini(int(_daily_laid.get(lv, 0)), int(section["daily"][1]))
		for enemy in section["enemies"]:
			var e: Enemy = enemy
			if is_instance_valid(e):
				enemies.erase(e)
				e.queue_free()
		_cursor = section["start"]
		_cursor_row = section["row"]


func tile_at(x: float) -> int:
	var i := int(floor(x))
	if i < 0 or i >= tiles.size():
		return Rules.Tile.GROUND
	return tiles[i]


## Live enemies in `row` that `move` landing at x would kill.
func enemies_hit_by(move: int, x: float, row: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for e in enemies:
		if e.alive and e.row == row and Rules.in_kill_zone(move, e.tile_x, x):
			found.append(e)
	return found


func enemies_at(x: float, radius: float, row: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for e in enemies:
		if e.alive and e.row == row and absf(e.tile_x - x) < radius:
			found.append(e)
	return found


func hazard_between(from_x: float, to_x: float) -> bool:
	for i in range(int(floor(from_x)) + 1, int(floor(to_x))):
		if i >= 0 and i < tiles.size() and Rules.is_hazard(tiles[i]):
			return true
	return false


## The instance ids of every enemy in the spawned chain (section) that the
## enemy with instance id `id` belongs to, or [] if it's not in one.
func section_ids_of(id: int) -> Array:
	for section in sections:
		if section["ids"].has(id):
			return section["ids"]
	return []


func section_name_at(x: float) -> String:
	for i in range(sections.size() - 1, -1, -1):
		if float(sections[i]["start"]) <= x:
			return "%s (starts at %.1f)" % [sections[i]["name"], sections[i]["start"]]
	return "runway"


## Frees enemies that are dead or scrolled off the left edge, and forgets
## chains that are well behind.
func prune(min_x: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.tile_x < min_x:
			e.queue_free()
			enemies.remove_at(i)
	for i in range(corpses.size() - 1, -1, -1):
		var c: Enemy = corpses[i]
		if not is_instance_valid(c) or c.tile_x < min_x:
			if is_instance_valid(c):
				c.queue_free()
			corpses.remove_at(i)
	while sections.size() > 1 and float(sections[1]["start"]) < min_x - 30.0:
		sections.pop_front()


## left_px and size are the visible area in world pixels.
func set_view(left_px: float, size: Vector2) -> void:
	_view_left = left_px
	_view_size = size
	queue_redraw()


func _draw() -> void:
	var t := Rules.TILE
	var gy := Rules.GROUND_Y
	var bottom := gy + _view_size.y + 64.0  # comfortably past the bottom of any screen
	var first := int(floor(_view_left / t)) - 1
	var last := first + int(_view_size.x / t) + 3
	var forest := Settings.forest()
	if forest:
		_draw_forest(bottom)

	for i in range(first, last + 1):
		var x0 := i * t
		var tile := tile_at(i)
		if not forest:
			draw_rect(Rect2(x0, gy, t, bottom - gy), GROUND_A if i % 2 == 0 else GROUND_B)
			draw_rect(Rect2(x0, gy, t, 4), GROUND_TOP)
		if tile == Rules.Tile.SPIKES:
			for s in 2:
				var sx := x0 + s * t * 0.5
				draw_colored_polygon(PackedVector2Array([
					Vector2(sx + 2, gy), Vector2(sx + t * 0.25, gy - t * 0.45), Vector2(sx + t * 0.5 - 2, gy)
				]), SPIKE_COLOR)

	# Ceiling: a solid band above the ceiling surface, mirroring the floor.
	var cy := Rules.CEILING_Y
	var roof := cy - _view_size.y - 64.0
	for i in range(first, last + 1):
		if forest:
			break   # (the forest has its own: _draw_forest)
		var x0 := i * t
		draw_rect(Rect2(x0, roof, t, cy - roof), GROUND_A if i % 2 == 0 else GROUND_B)
		draw_rect(Rect2(x0, cy - 4, t, 4), GROUND_TOP)

	# Distance markers, so speed and progress are readable.
	if not Hud.SHOW_DISTANCE_UI:
		return
	var font := ThemeDB.fallback_font
	var first_sign := int(ceil((first - start_x) / SIGN_EVERY))
	var last_sign := int(floor((last - start_x) / SIGN_EVERY))
	for n in range(maxi(first_sign, 1), last_sign + 1):
		var sx := (start_x + n * SIGN_EVERY) * t
		draw_line(Vector2(sx, gy), Vector2(sx, gy - 90), SIGN_COLOR, 3.0)
		draw_string(font, Vector2(sx + 6, gy - 76), "%d m" % (n * SIGN_EVERY), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SIGN_COLOR)


## The forest background (see FOREST_LAYERS): the trees, the floor's earth
## and grass, the wooden ceiling.
func _draw_forest(bottom: float) -> void:
	var gy := Rules.GROUND_Y
	var cy := Rules.CEILING_Y
	var vl := _view_left
	var x0 := vl - Rules.TILE
	var wide := _view_size.x + 2.0 * Rules.TILE
	# The trees: each layer looping sideways, the nearer ones moving more.
	var sc := (gy - cy) / (FOREST_FLOOR_ROW - FOREST_TOP_ROW)
	for i in FOREST_LAYERS.size():
		var tex: Texture2D = FOREST_LAYERS[i]
		var p := lerpf(FOREST_PARALLAX.x, FOREST_PARALLAX.y, float(i) / (FOREST_LAYERS.size() - 1))
		var w := tex.get_width() * sc
		var x := vl - fposmod(vl * p, w)
		for j in int(ceil((_view_size.x + w) / w)) + 1:
			draw_texture_rect(tex, Rect2(x + j * w, gy - FOREST_FLOOR_ROW * sc, w, tex.get_height() * sc), false)
	# The floor: earth down to just above the screen's bottom edge, then its
	# fade into the dark (FADE_STEPS bands) along the very bottom; turf along
	# its top.
	var view_bottom := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect().size).y   # (the screen's bottom edge, in the world)
	# (Little ground showing, a phone's: the steps shrink so it still all fits.)
	var step := minf(FADE_STEP_H, maxf(view_bottom - gy - EARTH_DEPTH, 8.0) / FADE_STEPS)
	var fade_from := view_bottom - FADE_STEPS * step
	draw_rect(Rect2(x0, gy, wide, fade_from - gy), EARTH)
	for k in FADE_STEPS:
		draw_rect(Rect2(x0, fade_from + k * step, wide, step), EARTH.darkened(0.12 * (k + 1)))
	var dark_from := fade_from + FADE_STEPS * step
	draw_rect(Rect2(x0, dark_from, wide, maxf(bottom - dark_from, 0.0)), EARTH_DARK)
	draw_rect(Rect2(x0, gy, wide, TURF_H), TURF)
	# Stones and roots in it, fixed to the world (they scroll with it).
	var first_cell := int(floor(vl / 32.0)) - 1
	for i in range(first_cell, first_cell + int(_view_size.x / 32.0) + 3):
		var h := absi((i * 73856093) ^ 19349663) % 1000
		if h % 3 == 0:   # (a few stones near the top, then more scattered all the way down)
			for k in STONE_LAYERS:
				var hk := absi((i * 73856093) ^ (k * 83492791) ^ 19349663) % 1000
				if k > 0 and hk % 2 == 1:
					continue
				var sy := gy + 12.0 + k * STONE_LAYER_H + float((hk / 20) % int(STONE_LAYER_H - 8.0))
				draw_rect(Rect2(i * 32.0 + float(hk % 20), sy, 8.0 + float(hk % 3) * 4.0, 4.0), EARTH.lightened(0.12))
		if h % 5 == 1:
			draw_rect(Rect2(i * 32.0 + 6.0, gy + 6.0, 4.0, 8.0 + float(h % 4) * 4.0), EARTH.darkened(0.25))
	# Grass along the floor (drawn at twice its size, as the characters are).
	var gw := FOREST_GRASS.get_width() * 2.0
	var gx := vl - fposmod(vl, gw)
	for j in int(_view_size.x / gw) + 3:
		draw_texture_rect(FOREST_GRASS, Rect2(gx + j * gw, gy - 36.0, gw, FOREST_GRASS.get_height() * 2.0), false, GRASS_TINT)
	draw_rect(Rect2(x0, gy, wide, bottom - gy), FLOOR_VEIL)
	# The ceiling: plain wood from the ceiling up behind the top bar, with
	# faint short fibres scattered in it (fixed to the world).
	var roof := cy - _view_size.y - 64.0
	draw_rect(Rect2(x0, roof, wide, cy - roof), WOOD)
	var fc := 22.0
	var f0 := floorf(x0 / fc) * fc - fc
	var n := 0
	while f0 + n * fc < x0 + wide + fc:
		var fx := f0 + n * fc
		var col := int(fx / fc)
		for row in 19:
			var h := absi((col * 73856093) ^ (row * 19349663)) % 1000
			if h % 3 != 0:
				continue
			var tone := WOOD.lightened(0.07) if h % 2 == 0 else WOOD.darkened(0.12)
			draw_rect(Rect2(fx + float(h % 13), cy - 8.0 - row * 10.0 - float((h / 13) % 6), 6.0 + float(h % 4) * 4.0, 2.0), tone)
		n += 1


## Adds an enemy during play (the Shadow's remnants), in the same group of
## enemies as `with` (so it goes when that group's rebuilt or pruned).
func add_enemy(e: Enemy, with: Enemy) -> void:
	enemy_parent.add_child(e)
	enemies.append(e)
	for section in sections:
		if section["enemies"].has(with):
			section["enemies"].append(e)
			section["ids"].append(e.get_instance_id())
			return
