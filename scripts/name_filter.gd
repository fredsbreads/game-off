class_name NameFilter
extends RefCounted
## Names for the daily leaderboard: 3-12 letters, numbers and spaces, and
## nothing rude. Rude words are looked for with the usual disguises undone
## (0 for o, 1 for i, 3 for e, 4 for a, 5 for s, 7 for t, @ for a, $ for s,
## repeated letters, spaces or dots in between).

const MIN_LEN := 3
const MAX_LEN := 12

## Looked for anywhere in a name.
const BANNED_ANYWHERE := [
	"fuck", "fuk", "fck", "shit", "cunt", "bitch", "biatch", "whore", "slut", "nigg", "niga", "nigr",
	"fagg", "faggot", "retard", "rapist", "penis", "vagina", "pussy", "twat", "wank", "jizz", "porn",
	"butthole", "dildo", "nazi", "hitler", "kike", "chink", "wetback", "tranny", "molest", "incest",
	"asshole", "bollock", "killyourself", "beaner", "raghead", "horny", "milf", "hentai", "semen",
	"orgasm", "scrotum", "testicle", "boobs", "dickhead", "cocksuck", "motherf",
]
## Only as a whole word: they hide inside harmless words too (class, grape,
## peacock, torpedo, cucumber, raccoon, Essex...).
const BANNED_WORDS := [
	"ass", "fag", "hoe", "tit", "tits", "nig", "kkk", "isis", "cum", "anal", "anus", "arse", "spic",
	"coon", "cock", "sex", "nude", "prick", "pedo", "rape", "dick", "clit", "boob", "kys", "nonce",
	"dyke", "gook", "bastard", "sexy",
]

const LEET := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "9": "g", "@": "a", "$": "s", "!": "i", "|": "l"}


## The name tidied (spaces trimmed and single), or "" if it can't be used;
## `why` gets the reason.
static func check(raw: String, why: Array) -> String:
	var name := " ".join(raw.strip_edges().split(" ", false))
	if name.length() < MIN_LEN or name.length() > MAX_LEN:
		why.append("Names Are %d To %d Letters" % [MIN_LEN, MAX_LEN])
		return ""
	for c in name:
		var ok := (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == " "
		if not ok:
			why.append("Letters, Numbers And Spaces Only")
			return ""
	if is_rude(name):
		why.append("Please Pick Another Name")
		return ""
	return name


static func is_rude(name: String) -> bool:
	# Words split at spaces and where a capital follows a small letter
	# ("BigWord" is two words).
	var spaced := ""
	for i in name.length():
		var c := name[i]
		if i > 0 and c >= "A" and c <= "Z" and name[i - 1] >= "a" and name[i - 1] <= "z":
			spaced += " "
		spaced += c
	var plain := ""
	for c in spaced.to_lower():
		plain += LEET.get(c, c)
	# Whole words.
	for w in plain.split(" ", false):
		if _squash(w) in BANNED_WORDS or w in BANNED_WORDS:
			return true
	# Anywhere, with the spaces and doubled letters gone.
	var joined := plain.replace(" ", "")
	var squashed := _squash(joined)
	for b in BANNED_ANYWHERE:
		if joined.contains(b) or squashed.contains(_squash(b)):
			return true
	return false


## Runs of the same letter cut to one ("fuuuck" -> "fuck").
static func _squash(s: String) -> String:
	var out := ""
	for c in s:
		if out.is_empty() or out[out.length() - 1] != c:
			out += c
	return out
