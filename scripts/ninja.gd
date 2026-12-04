class_name Ninja
extends Knight
## The second teleporter (debuts in level 10, Patterns.NINJA_DEBUT_LEVEL): a
## ninja, a man. Everything the knight does, he does too: several hits, a blink
## to one of the player's landing spots after each, and he strikes if the
## player runs on past him across the rows or lets a freeze run out there.
##
## And he also watches straight ahead (forward_aggro): the instant she could
## teleport to him (in his row, under her forward marker) he drops into his
## stance (hand on his sword) with an alert, and holds it. The instant he's
## straight in front of her but too close to reach (she ran on past her
## chance, or a teleport put her there, even in a freeze), he teleports to her
## and cuts her down; also if a freeze runs out with him under her marker, or
## once he's alerted, she comes back under it. main.gd runs it; ChunkSolver
## mirrors it.
## Art: "Martial Hero 2" (CC0), assets/sprites/ninja.

const N_IDLE := preload("res://assets/sprites/ninja/idle.png")
const N_STANCE := preload("res://assets/sprites/ninja/stance.png")     # his stance: the last frame of "Run" (both feet down, hand on his sword), lowered onto the ground
const N_ATTACK := preload("res://assets/sprites/ninja/attack.png")     # "Attack1": his clash swings
const N_ATTACK2 := preload("res://assets/sprites/ninja/attack2.png")   # "Attack2": the killing blow
const N_TAKE_HIT := preload("res://assets/sprites/ninja/take_hit.png")
const N_DEATH := preload("res://assets/sprites/ninja/death.png")

const NINJA_ART := {
	"frame": Vector2i(200, 200), "feet": Vector2(100, 128), "scale": 2.1,
	"anims": [["idle", N_IDLE, 5.0, true], ["death", N_DEATH, 12.0, false],
		["attack", N_ATTACK, 14.0, false], ["kill", N_ATTACK2, 14.0, false],
		["hit", N_TAKE_HIT, 12.0, false, 1],   # only the recoil (frames 1-2 are him standing again), held while struck
		["stance", N_STANCE, 1.0, false, 1]],
	"hit_flash": true, "kill_frame": 2, "kill_body_from": {},
	"swings": [
		{"sheet": N_ATTACK, "frames": [1, 2, 3], "hold": 2, "body_from": {}},
		{"sheet": N_ATTACK2, "frames": [1, 2, 3], "hold": 2, "body_from": {}},
	],
	"by_pose": [   # (a tile further back than the knight-like 1.9 / 2.9)
		{"swing": 0, "gap": 2.9},
		{"swing": 1, "gap": 3.9},
		{"swing": 0, "gap": 2.9},
	],
	"windup_anim": "stance", "windup_frame": 0,
	"engaged_anim": "stance", "engaged_frame": 0,   # after a clash: his stance too
	"attack_start": 1,
	"lightning": "cyan", "outline": Color(0.35, 0.9, 1.0, 1.0),
}


func _init() -> void:
	art = NINJA_ART
	forward_aggro = true
