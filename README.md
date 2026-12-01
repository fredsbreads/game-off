# Red Flash (working title)

An entry for [GitHub Game Off 2026](https://itch.io/jam/game-off-2026), theme **SHIFT**.

You're always running right. Throw your sword ahead and instantly teleport to it,
**shifting** between a short and a long distance. Land on enemies to slash them and
chain kills; long-jump over spikes.

> Status: grey-box prototype. Everything is drawn with placeholder shapes.

## Controls

You run along a floor and an upside-down ceiling, teleporting between them.
The original single-row short/long version is kept on the `short-long-version` branch.


| Action | Keyboard | Touch |
| --- | --- | --- |
| Forward teleport (6 tiles, same row) | `→` / `K` / `D` / `Right Shift` | tap the right half |
| Vertical teleport (straight across to the other row) | `←` / `↑` / `J` / `A` / `W` / `Left Shift` | tap the left half |
| Diagonal teleport (forward 6 + other row) | both at once | tap both halves at once |

The game opens on the title screen (`scripts/main_menu.gd`), on its own dark
background with the music playing: "RED FLASH" across the top (the
Russo One font, `title_font`), her large on the left, running (her run
animation, katana out behind her) with red lightning crackling
over her and her katana and a big strike onto her now and then, and the
buttons on the right. **Play**, the level
chooser (below), **Options** (`O`); `↑` / `↓` pick a button (it starts on Play), `←` / `→` (or Enter /
Space / any teleport key) press it. After a death,
any press retries straight into a new run; **Main menu** (`M`) goes back to
the title screen.

Pause with `P` / `Esc` or the button in the top-right corner. The pause
screen is a column of **Resume**, **Options**, (**Flip Screen** on upright
phones,) **Main Menu** (back to the title screen). Keys: `↑` / `↓` pick (it
opens on Resume), `←` / `→` (or Enter / Space) press, so pausing then `←`
or `→` plays on at once; `P` / `Esc` resume. A tap presses the button under
it; a tap anywhere else resumes.
The game also pauses itself when the window or app loses focus.

Options: the **Options** button on the title screen and the pause screen
(or `O`): her flawless colour (or the default), music and sound-effect
volume, screen shake, soft screen flashes, and reset to defaults. Over the
title screen it's solid; from the pause screen it's see-through, so a colour
shows on the game as it's picked. Tap a
value's left part to step back, anywhere else on the row to step on; keys:
Up/Down pick, Left/Right change, Esc goes back. Saved at once
(`user://save.cfg`; in a browser that's the browser's storage for the site,
so it lasts until the player clears it). See `scripts/settings.gd` and
`scripts/options_menu.gd`.

Everything uses one font, Russo One (`main.gd GAME_FONT`, and the project's
theme font). Instructions match the device: "Tap" on phones and tablets, keys
on a computer (`Hud.is_touch()`); short labels are in Title Case. The run
starts with a breather: the first enemy is off screen until about 2 seconds in
(`RUNWAY_TILES` in `scripts/level.gd`).

While the power-up's auto-chain plays itself, the screen's edges crackle
with lightning in her colour and lightning crackles over the katana;
pressing anything then flares it. Pausing freezes all of it, the finale's
triple slash included
(`scripts/auto_overlay.gd`).

Her second colour is the Flawless Color picked in Options: the katana's
grip, her own katana's hilt (in every sprite, through the accent shader),
the PERFECT text, the gold of PERFECT and of a level-up on the
katana, the bolt while golden and the streak at its reward all use it
(`Palette.secondary()`). If she dies with her reward colour, it fades back
to red through the death.

The three katana markers show exactly where each teleport lands. On the ceiling you
run upside down.

## Rules

- Running into an enemy in your row kills you.
- Teleporting passes through everything; only the landing spot matters.
- Landing on an enemy kills it and puts you 0.7 tiles short of it, facing it
  (`STRIKE_OFFSET`; chains still line up: the next enemy is then just ahead
  of a marker's middle). Exception: an across teleport onto an enemy behind you only pulls you
  back onto it if you can chain on from there; otherwise you stay put. It counts if
  any part of the enemy touches the landing zone (the line under the marker).
- Every landing zone reaches 0.8 tiles behind the landing spot and 1.25
  ahead (`KILL_BEHIND` / `KILL_AHEAD` in `scripts/rules.gd`), so pressing a
  little early still hits.
- You die when your body touches an enemy (`HIT_RADIUS`, 0.95 tiles between
  centres).
- A single press waits up to 4 frames in case the other button follows (a
  diagonal). While it waits you're committed: running into an enemy doesn't
  count. It hits if it would have hit from anywhere between where you pressed
  and where you are when it fires.
- A short cooldown of 0.2 s (12 frames) between teleports, shared by all of them; a kill resets it. A press of the other button during the cooldown fires as soon as it ends; pressing the same button again is ignored (`COOLDOWN_SECONDS` in `scripts/rules.gd`).
- Every kill gets a short hit freeze. If another enemy is under one of your
  markers, it becomes a 0.7 s "your move" pause (tap to skip), 0.01 s
  shorter for each kill in the chain so far, down to 0.5 s
  (`KILL_PAUSE_FLOOR`); after a clash it's 1.5x that, plus 0.12 s.
- Each teleport has a marker: a small katana floating over its landing spot
  (the line on the floor/ceiling under it is the landing zone). When an enemy
  is in that teleport's range (touching the line), the katana turns red and
  hovers over his head, following him; it snaps back when he's out of range.
  In the "your move" pause the red drains toward the tip as the time to act
  runs out.
- Run speed is a constant 6 tiles/s.
- **The knight** (from level 5, `scripts/knight.gd`), a woman, takes 3-4
  hits. Each hit (swords clash) she blinks, with green lightning, to one of
  your three landing spots, picked when her chain was generated, so it's
  always catchable, and you chase her down. Each hit counts double on the
  bar, and the freeze after a clash is 1.5x as long, plus a short beat. On
  the clash frame she's already standing at her next spot (with the player's
  teleport strike in green from where she was), while the clash plays out
  where she was: both mid-swing, her swing left as a fading afterimage, a
  zoom, a flash and a shake. You can go again as soon as you could after any
  kill. She never blinks onto another enemy's spot, or back onto one she's
  been on.
  You can teleport past her, but not run past her across the rows: while
  you're straight across from her (your across teleport would hit her) she
  raises her sword and a swish starts; run on out of reach, or let a freeze
  run out (TOO SLOW) while across from her, and she teleports to you and cuts
  you down. A teleport that drops a chain (MISSED) and lands you across from
  her gets the same warning and grace as running there. Same if a freeze
  ends with her hit but not finished and within a teleport (6 tiles) of you.
  Two teleporters side by side in a chain usually (80%) interleave their duels
  (`PAIR_CHANCE` in `scripts/patterns.gd`): her spots and his alternate, so
  while one blinks away the other's standing there to hit. Each one's every
  blink is still one move from where you hit her, so you never need one to
  reach the other's next spot.
  A teleporter that strikes alone comes from in front, unless she's behind
  the player in the player's own row (then from behind); one in the other
  row always comes from in front, even once the player's run past her. If two
  would strike at once (a freeze running out, running on or past, or running
  into one), both do, each from her own side; both on one side: the one in
  the player's row keeps it and the other comes round to the other side (more
  than two: the two nearest). A plain enemy that cuts her down stands back at
  the edge of his swing (`GRUNT_KILL_DISTANCE` in `scripts/enemy.gd`).
  Level 5 opens with a knight alone (`KNIGHT_DEBUT_LEVEL`): her debut, always
  met by hand. While the power-up is charged or playing it waits (knight-free
  chains come instead, even past level 5) and comes once it's spent; the
  auto-chain never plays through her. From then on any
  enemy in a generated chain is a teleporter (a knight, or from level 10 a
  ninja) with a 5% chance at level 5, +2% per level, never more than 30%
  (`KNIGHT_CHANCE`, `KNIGHT_CHANCE_STEP`, `TELEPORTER_CHANCE_MAX` in
  `scripts/patterns.gd`). A chain's
  length counts every hit (a knight's 3-4 hits use up 3-4 of it), so knights
  don't make chains longer.
  In the freeze after a clash (not in the power-up's auto-chain), a crackling
  bolt of lightning in her colour (forks and sparks, re-struck every few
  frames) runs from her to where she'll blink next, and a dimmer wavering line lingers along the jump she just
  made, until the player teleports anywhere else (`THREAD_TRAIL_ALPHA`) (`THREAD_*` in
  `scripts/knight.gd`; a silhouette there instead, `SHOW_NEXT`, is off: it
  read as a target). Her swings' arcs stay white with a 2-pixel outline in her colour
  (`SLASH_OUTLINE_PX`, `SLASH_ARC_TINT`).
  You may leave a duel early (chain onto another enemy instead of her), so a
  chain never ends within reach of a knight unless it ends on her: after each
  knight, it goes on more than a forward teleport past her furthest spot
  (`_strands_by_knight` in `scripts/patterns.gd`). Finishing a chain always
  leaves you clear of her.
- **The ninja** (from level 10, `scripts/ninja.gd`), a man: everything the
  knight does, he does too (the same blinks and duel rules, his own art, but
  4-5 hits to her 3-4: `NINJA_HITS_MIN/MAX` in `scripts/rules.gd`;
  drawn a little bigger, with cyan lightning where hers is green). If two
  teleporters would strike at once, a ninja can be either of them.
  He also watches straight ahead: the instant she could teleport to him (in
  his row, under her forward marker) he drops into his stance (hand on his
  sword) with an alert (the knight's swish, higher: `NINJA_ALERT_PITCH`), and
  holds it. The instant he's straight in front of her but too close to reach
  (she ran on past her chance, or a teleport landed her there, even in a
  freeze), he teleports to her and cuts her down (`Rules.ninja_ahead`,
  `ninja_too_close`). Same if a freeze runs out with him under her marker,
  or, once he's alerted, she comes back under it. Level 10
  opens with a ninja alone, like the knight's debut at 5 (it waits for the
  power-up the same way). After that a teleporter is a ninja 25% of the time
  at level 10, +5% a level, up to 50% (`NINJA_SHARE*`): he takes knights'
  places, so teleporters don't get more common.
- **The master** (from level 15, `scripts/master.gd`), a man: everything the
  ninja does, he does too (5-6 hits: `MASTER_HITS_MIN/MAX`; purple lightning,
  his scarf purple), and he also watches diagonally: the instant she could
  teleport to him diagonally (other row, under her diagonal marker) he drops
  into his stance (run frame 5) with an alert (lower: `alert_pitch`), and
  holds it; the instant he's in the other row in front of her, nearer than
  that but not yet straight across, he strikes (`Rules.master_diag_ahead`,
  `master_diag_too_close`). Straight across, the knight's rule holds. After a
  clash he waits in his stance; his clash swings are spaced per pairing with her strike pose (`pose_swings`: either attack against her first two poses, only Attack2 against her third), and his killing blow is Attack1 (frame 4). Level 15 opens with a master alone
  (the same as the other debuts). From level 15 a teleporter is a master 20%
  of the time, rising to a third by level 20 (`MASTER_SHARE`,
  `MASTER_FULL_LEVEL`); the rest are knights and ninjas, half and half. So from
  level 20 the three are equally common (the 30% cap still holds).
- **The top bar** (`scripts/top_bar.gd`), centred above the ceiling: the
  power-up meter as a lightning bolt that fills from the bottom and crackles
  once it's full, stays full while the power-up plays, and empties with a
  white flash at its finale's strike (while she's golden, PERFECT chains charge double: the bolt
  glows gold with a gold rim, gold sparks rise off it, and each gain pops
  bigger with a gold ring); the level; the level bar as a katana (a straight, level grip: yellow
  wrap over black, black diamonds between; a black guard edge-on; the blade straight for its first 20%, then curving up toward
  the tip, a temper line along it; the whole katana pulses with each kill) whose blade fills from the guard
  to the tip (grey: this chain's kills so far; gold: PERFECT's bonus growing
  in, sparks off its edge; grey pieces breaking off: a dropped chain's lost
  half; a shine sweeps it as a chain is added; a glint runs along it once
  80% full; once this chain's kills would fill it, they glow pulsing gold
  and lightning crackles along the blade (finishing the chain levels up);
  a level-up plays the moment the chain counts (0.6 s): the whole katana
  flashes white, swells, is wrapped in lightning, bursts sparks and pops
  the level in gold before the blade drains to the new level). The bolt sits out toward the left edge and the streak toward
  the right, the level and katana centred between them. A streak finisher's
  or the power-up finale's kill counts on the streak once that's over;
  and the Flawless Streak, which pops with every kill (bigger, with a ring, at
  10, 25, 50 and every 25 after), turns gold at 50 and shatters in red when
  it breaks.
- **The streak reward**: the Flawless Streak (shown right of the level bar)
  counts kills in a row, knight hits included, without letting an enemy get
  away or dropping a chain (TOO SLOW / MISSED); either one resets it. At 50
  (`STREAK_REWARD` in `scripts/main.gd`), the next chain that ends on a kill
  plays the finisher on that enemy: she blinks to the enemy's other side and back in
  each of her three strike poses (slowed, the world grey, a bolt onto each
  spot), the last held as a freeze frame while a wave sweeps across the
  screen turning her colour from red to her reward colour: hair, lightning,
  slashes, afterimages, markers, the target glint, and blood
  (`BLOOD_FOLLOWS_COLOUR`). She keeps it until the streak breaks, then snaps
  back to red with a crack (`streak_break.ogg`). Only the first finisher in
  a run plays in full; every later one is the quick one, the same slashes and
  colour change at about the power-up finish's pace (`FINISHER_QUICK_*`). `FINISHER_*` in
  `scripts/main.gd`; colours in `scripts/palette.gd` and
  `shaders/accent.gdshaderinc`.
- **The auto-chain power-up**: a thin meter under the level bar fills as
  chains end (CLEAN +1, PERFECT +2, a PERFECT while golden +4:
  `CHARGE_GOLDEN_PERFECT`; full at 10; dropped and one-kill chains
  add nothing, and nothing drains it). Full = she's charged: her lightning
  ring loops around her (the "your move" freeze shows sparkles on her
  instead), the meter flashes. The meter is her red (her colour once she has
  it). Her next kill that has a chain
  after it sets it off: the rest of that chain plays itself, perfectly and
  fast (`AUTO_STEP` between hops; after the first clash with a teleporter it
  lingers longer, `AUTO_DUEL_STEP`, and a bit less after her later ones and her
  last hit, `AUTO_DUEL_STEP_AGAIN`; the nearest enemy each time, one straight
  across first, and a plain enemy before a knight level with him so her hits
  come one after another); its last kill gets the streak
  finisher's three slashes at full speed (`AUTO_SLASH_HOP`, `AUTO_SLASH_TO_BANG`),
  zoomed in
  (`AUTO_FINALE_FREEZE`, `AUTO_FINALE_ZOOM`, `AUTO_FINALE_CRACKLE`; the music
  drops away through it, `AUTO_FINALE_DUCK_DB`), then the bang on a short
  frozen white frame (`AUTO_FINALE_IMPACT`), its thunder the loudest sound
  in the game (`AUTO_FINALE_DB`, a deep heavy hit under it; a limiter on the
  master bus keeps it clean): a big lightning strike, a
  full-screen flash and thunder (the hold is grey and crackling, like a
  freeze frame). No new chain is laid while it plays, so nothing pops in or
  out, and anyone already on screen ahead when it began stays; the next one comes in past the screen's edge (`AUTO_GAP_TILES`). The meter starts again from empty (the auto-chain
  adds nothing to it). Its kills count for the bar and the streak, but
  the streak finisher only plays at the end of a chain she played herself.
  `CHARGE_*`, `_auto_*` in `scripts/main.gd`.
- **Her reward colour** is one setting: `COLOUR` at the top of
  `scripts/palette.gd` (default `"yellow"`; every name is in `COLOURS`
  there; the last, "red", is "Red (No Shift)": her red kept as it is, and
  the streak finisher is always the quick one, as there's no colour change
  to show).
  The player can pick another on the Options screen (saved);
  on a keyboard, **C** does too and shows the name (off with `CYCLE_KEY`).
- **Screen shake** is scaled down globally by `SHAKE_SCALE` (0.5) in
  `scripts/camera_rig.gd` (1 = every shake as tuned).
- Score, distance and the kill counter are tracked but **not shown** for now
  (kills, level reached and the best Flawless Streak (No Survivors) are on
  the game-over screen).
  Toggle with `SHOW_KILLS_UI` / `SHOW_SCORE_UI` / `SHOW_DISTANCE_UI` at the top of `scripts/hud.gd`.

## Progression

A bar above the ceiling row fills as you chain kills; filling it levels you up.

- Each kill in a chain adds 1 to a grey, temporary part of the bar. When the
  chain ends it's added for real, multiplied by how the chain ended:
  - **PERFECT** x1.5: ended on a kill, nothing left to chain, and the chain
    killed the whole spawned chain from its first enemy to its last
  - **CLEAN** x1: ended on a kill, but some of the spawned chain wasn't part
    of it (you joined late or skipped one)
  - **dropped** x0.5: the "your move" pause ran out (shows **TOO SLOW**), or
    you teleported into empty space while an enemy was under a marker
    (shows **MISSED**)
  - a one-kill chain counts x1 but never levels you up
- When a chain ends, the bar acts it out before counting it: PERFECT turns solid
  while an extra half grows in gold, CLEAN turns solid, a dropped chain keeps half
  while the other half crumbles off. (Colours: `PROGRESS_*` at the top of `scripts/hud.gd`.)
- No overflow. You level up only when a PERFECT or CLEAN chain ends with the
  bar full.
- Bar size = 2 x the average chain length at that level (so two clean
  chains fill it; one perfect fills three quarters). See `scripts/progression.gd`.
- Levels 1-3 use the hand-made patterns; each level adds new ones, which show
  up twice as often as the previous level's (older ones drop out). From level
  4, chains are generated: x-2 to x+2 enemies long at level x (at least 3),
  each step F, V or D with equal odds. In level 4 (so level 5 opens with
  the knight alone), once the chains already laid could (at best) fill the
  bar, no more are laid until it's decided, so the chain that levels you up
  is the last one at the old level; level 5's first chain starts just off
  screen. If those chains are dropped instead, laying resumes just off screen
  too. Every other level flows straight into the next.

## Art and sound

- Background music: "Suspense Tension Building" by Monume (Pixabay), in `assets/music/background.ogg`: the quiet intro plays once, then the body loops (seven 16 s phrases, a 1 s crossfade baked into the end of the file); the quiet fade-out is cut (`MUSIC_*` in `scripts/main.gd`).
- Enemy: "Martial Hero 3" asset pack (CC0, see `assets/sprites/martial_hero/License.txt`).
- Knight: "Hero Knight" asset pack (CC0, see `assets/sprites/hero_knight/License.txt`), the red on her chest recoloured a muted green; her lightning is the Frostwindz pack recoloured green.
- Knight wind-up sound: "Sword blade swish" from Mixkit (same licence), in `assets/sounds/knight_warn.ogg`.
- Ninja: "Martial Hero 2" asset pack (CC0, see `assets/sprites/ninja/License.txt`), his red mask recoloured cyan (his lightning's colour) and his blue clothes a muted slate; his lightning is the Frostwindz pack recoloured cyan.
- Master: "Martial Hero" asset pack (CC0, see `assets/sprites/master/License.txt`), his red scarf recoloured purple; his lightning is the Frostwindz pack recoloured purple.
- Knight kill sound: "Samurai sword impact" from Mixkit (same licence), the impact only (the build-up cut off), in `assets/sounds/knight_kill.ogg`.
- Clash sound: "Heavy sword smashes metal" from Mixkit (same licence as the other Mixkit sounds), the crash only, in `assets/sounds/clash.ogg`.
- Title font: "Russo One" by Jovanny Lemonad (SIL Open Font License, see `assets/fonts/RussoOne-OFL.txt`).
- Lightning effects: "Pixel Art Skill Animations - Lightning" by Frostwindz (https://frostwindz.itch.io/), recoloured red, in `assets/vfx`.
- Kill sound: "Quick saber cut" from Mixkit (Mixkit free sound effects licence), trimmed to `assets/sounds/saber_cut.ogg`.
- Death sound: "Sword slash swoosh" from Mixkit (same licence), slowed down with echoes and a reverb tail, with the hit of "Big cinematic impact" under it, in `assets/sounds/death_slash.ogg`.
- TOO SLOW sound: the rumble after the hit of "Big cinematic impact" from Mixkit (same licence), in `assets/sounds/too_slow.ogg`.
- PERFECT chain sound: the kill sound with a higher layer, echoes and reverb added (`assets/sounds/perfect.ogg`).
- Teleport sounds: lightning strikes 16 (a move that hits nothing) and 13 (its first crack, quieter, under a kill) from the "Strike Solo" set (HoveAud, Lightning Magic), trimmed, in `assets/sounds/strike_*.ogg`.
- Level-up sound: the PERFECT sound with the hit of "Big cinematic impact" (filtered) under it (`assets/sounds/level_up.ogg`).
- `art/`: layered Piskel sources for the Red Flash sprites (the game uses the flattened PNGs in `assets/sprites`).
  After editing `art/red_flash_attack_frames.piskel`, regenerate the strike poses and slash arcs (needs Pillow):
  `python3 tools/build_attack_arcs.py art/red_flash_attack_frames.piskel assets/sprites/attack`.
  The arcs sweep along the swing in the game (`shaders/swing_arc.gdshader`, `ARC_*` in `scripts/player.gd`).

## License

All rights reserved: see `LICENSE`. The source is public to read, but the
game, its code and its own art may not be copied, redistributed or sold
without permission. Third-party assets keep their own licences (credited
above).

## Running it

Open the folder in **Godot 4.3** (GL Compatibility renderer) and press Play.
It targets a web export so it can be played in desktop and mobile browsers.

## Project layout

```
scenes/main.tscn        the only scene: Level, Player, FX, Camera, HUD
scripts/
  rules.gd              every gameplay number (distances, cooldown, speeds, scoring)
  patterns.gd           enemy patterns in step notation, generated chains, what spawns per level
  progression.gd        the progression bar and level
  chunk_solver.gd       brute-force "can this be played?" search (validator + bot)
  main.gd               game flow, input, per-frame rules, chains and grades
  level.gd              endless level built from the level's patterns, grey-box drawing
  player.gd             player + landing markers (drawing only; main.gd moves it)
  enemy.gd              enemy sprite (idle, death animation)
  knight.gd             the knight: several hits, blinks between landing spots
  ninja.gd              the ninja: the knight, plus he watches straight ahead
  master.gd             the master: the ninja, plus he watches diagonally
  palette.gd            her colour: red, her reward colour with a flawless streak
  camera_rig.gd         follow with fast catch-up after teleports, screen shake
  fx.gd                 trails, rings, slashes, particles, floating text
  hud.gd                messages, buttons, rotate-device overlay, flash
  top_bar.gd            the level katana, the power-up bolt, the flawless streak
  settings.gd           the player's options, saved; the Music / SFX audio buses
  options_menu.gd       the Options screen
  main_menu.gd          the title screen
  debug_tools.gd        bot / soak test / screenshots (only with command-line args)
tools/validate_patterns.gd
```

## Level design: patterns

The endless level is built from enemy **patterns** in `scripts/patterns.gd`,
written in step notation. The first enemy is the entry; each step places the
next enemy relative to the previous one:

| Step | Next enemy | You do |
| --- | --- | --- |
| `F` | same row, 6 ahead | forward right away |
| `V` | other row, straight across | vertical right away |
| `D` | other row, 6 ahead | diagonal right away |
| `F+` `V+` `D+` | same, 3 tiles further | run a beat, then that move (not spawned for now: `MAYBE_BEATS`) |
| `\|` | same row, 10 ahead | chain ends on purpose |

Example: `F V D F`. Each hand-made pattern has the level it's introduced at
(1-3); later levels are generated (see Progression).

After editing patterns, run the validator. It **proves every enemy in each
pattern can be chained**, flags duplicate layouts (mirrors included), checks
sample generated chains for levels 4-10, and prints the bar size per level:

```bash
godot --headless --path . -s tools/validate_patterns.gd
```

## Testing with the bot

A bot that plays using the same solver can soak-test the whole generator:

```bash
godot --headless --fixed-fps 60 --path . -- --bot --soak=4000 --seed=1
```

It prints `SOAK OK` if it reaches the distance, or `SOAK FAIL` with the chunk it
died in. Other options are listed at the top of `scripts/debug_tools.gd`
(`--autostart`, `--shots=DIR` for screenshots, `--level=N` to start at a level).

The title screen has a **Start at level 1 / 5 / 10 / 15** button (tap it, or
press L, 1, 5 or 0): 5 goes straight to the knight's debut, 10 to the ninja's,
15 (tap or L only) to the master's. It's
switched on and off with `LEVEL_CHOICE` at the top of `scripts/main.gd` (off:
no button, every run starts at level 1, e.g. for playtesters). Her reward
colour is on the Options screen. Both choices are saved between visits
(`user://save.cfg`).
