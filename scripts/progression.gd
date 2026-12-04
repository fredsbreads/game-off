class_name Progression
extends RefCounted
## The progression bar and level.
##
## Each kill in a chain adds 1 to a temporary portion. When the chain ends,
## that portion is added to the bar, multiplied by how the chain ended:
##   PERFECT  ended on a kill, nothing more to chain, and this chain
##            killed the whole spawned chain, first enemy to last       x1.5
##   CLEAN    ended on a kill, nothing more to chain, but some of the
##            spawned chain wasn't part of it (skipped or joined late)  x1
##   DROPPED  the "your move" freeze ran out, or you teleported into empty
##            space while an enemy was under a marker                   x0.5
##   SINGLE   a one-kill chain                                           x1
## "Skipped" = an enemy that was under one of your markers during the chain
## and is still alive when it ends.
##
## Levelling up only happens when a PERFECT or CLEAN chain ends with the bar
## full; whatever that chain added past full carries into the next level's
## bar (up to a whole bar), so a big chain (the Red Flash) is never wasted on
## a nearly full one. A DROPPED or SINGLE chain can fill the bar but not past
## it, and the level-up then waits for the next good ending.
##
## Bar size at level x = CHAINS_PER_LEVEL x the average chain length at that
## level, so two clean chains fill it, or a perfect plus a bit more (one
## perfect is three quarters of it; two overfill it).

const CHAINS_PER_LEVEL := 2.0
const MULTIPLIER := {"PERFECT": 1.5, "CLEAN": 1.0, "DROPPED": 0.5, "SINGLE": 1.0}

var level := 1
var bar := 0.0


func bar_size() -> float:
	if level <= 0:
		return TUTORIAL_BAR   # (the tutorial: its last chain, the save, fills it)
	return CHAINS_PER_LEVEL * Patterns.average_chain_length(level)

const TUTORIAL_BAR := 19.0   # (its single kill, D F D chain and perfect combo don't fill it; its last chain, the save, does)


## Adds a finished chain to the bar. Returns true if it levelled up.
func add_chain(kills: int, grade: String) -> bool:
	var filled := bar + kills * float(MULTIPLIER[grade])
	var can_level := grade == "PERFECT" or grade == "CLEAN"
	if can_level and filled >= bar_size() - 0.001:
		var over := maxf(filled - bar_size(), 0.0)
		var was := level
		level += 1
		# The overflow carries on (not out of the tutorial: level 1 starts empty).
		bar = minf(over, bar_size()) if was >= 1 else 0.0
		return true
	bar = minf(filled, bar_size())
	return false
