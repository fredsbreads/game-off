class_name DailyBoard
extends Node
## The daily run's leaderboard, on Talo (trytalo.com): one board (BOARD),
## each entry tagged with its day. A name is a player: Talo's identity for it
## is the name itself under that day's service ("daily-2026-11-28"), so each
## name has one entry a day (its best). Lower times rank higher.
##
## The access key isn't in the repository: tools/export_web.sh puts it in the
## web page (window.redFlashTalo) from secrets/talo_key.txt; desktop test runs
## read that file directly.

const API := "https://api.trytalo.com/v1"
const BOARD := "Daily%20Speedrun"   # (its internal name on Talo, "Daily Speedrun", in a web address)
const TOP := 10
const MAX_PAGES := 10   # (looking further down for her own place)

var _http: HTTPRequest
var _busy := false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	if not OS.has_feature("web"):
		_use_system_proxy()


## (Desktop runs) a proxy in HTTPS_PROXY, and the certificates in
## SSL_CERT_FILE if it re-signs the traffic (a test machine's): the web build
## needs neither (the browser does it).
func _use_system_proxy() -> void:
	var proxy := OS.get_environment("HTTPS_PROXY")
	if proxy == "":
		proxy = OS.get_environment("https_proxy")
	if proxy == "":
		return
	var hostport := proxy.trim_prefix("http://").trim_prefix("https://").trim_suffix("/")
	if "@" in hostport:
		hostport = hostport.get_slice("@", 1)
	var host := hostport.get_slice(":", 0)
	var port := int(hostport.get_slice(":", 1)) if ":" in hostport else 80
	_http.set_https_proxy(host, port)
	var ca_path := OS.get_environment("SSL_CERT_FILE")
	if ca_path != "" and FileAccess.file_exists(ca_path):
		var ca := X509Certificate.new()
		if ca.load(ca_path) == OK:
			_http.set_tls_options(TLSOptions.client(ca))


## A time as the daily shows it: in seconds, 36.50 s (72.43 s past a minute).
static func time_text(t: float) -> String:
	var cs := int(round(t * 100.0))
	return "%d.%02d s" % [cs / 100, cs % 100]   # 36.50 s (past a minute too: 72.43 s)


## A time on the leaderboard (as everywhere: time_text).
static func board_time_text(t: float) -> String:
	return time_text(t)


static func access_key() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.redFlashTalo || ''", true))
	var f := FileAccess.open(ProjectSettings.globalize_path("res://secrets/talo_key.txt"), FileAccess.READ)
	return f.get_as_text().strip_edges() if f else ""


static func available() -> bool:
	return access_key() != ""


## Posts her time for today under `name`, with her peak flawless streak (the
## tie-break). Returns "" on success, else what went wrong.
func post(day: String, name: String, seconds: float, flawless: int) -> String:
	var who := await _call(HTTPClient.METHOD_POST, "/players/identify", {"service": "daily-" + day, "identifier": name})
	if who.is_empty() or not who.has("alias"):
		return "Couldn't Reach The Leaderboard"
	var alias: Dictionary = who["alias"]
	var headers := ["X-Talo-Alias: %d" % int(alias["id"]), "X-Talo-Player: %s" % str(alias["player"]["id"])]
	var res := await _call(HTTPClient.METHOD_POST, "/leaderboards/%s/entries" % BOARD,
			{"score": snappedf(seconds, 0.01), "props": [{"key": "day", "value": day}, {"key": "flawless", "value": str(flawless)}]}, headers)
	if res.is_empty() or not res.has("entry"):
		return "Couldn't Post Your Time"
	return ""


## Today's board: {"top": [[rank, name, seconds, flawless], ...] (up to TOP),
## "me": her row or [] (`name`'s place, if found), "error": ""}. Faster
## first; on the same time, the higher peak flawless streak.
func fetch(day: String, name: String) -> Dictionary:
	var best := {}   # name -> [name, seconds, flawless] (its best)
	for page in MAX_PAGES:
		# (withDeleted: the board is set to refresh daily on Talo, which
		# archives entries at its own reset time (midnight UTC); this still
		# lists them.)
		var res := await _call(HTTPClient.METHOD_GET, "/leaderboards/%s/entries?page=%d&withDeleted=1&propKey=day&propValue=%s" % [BOARD, page, day.uri_encode()])
		if res.is_empty() or not res.has("entries"):
			return {"top": [], "me": [], "error": "Couldn't Reach The Leaderboard"}
		for e in res["entries"]:
			var who: String = str(e["playerAlias"]["identifier"])
			var row := [who, float(e["score"]), _prop_int(e, "flawless")]
			if not best.has(who) or _before(row, best[who]):
				best[who] = row
		if bool(res.get("isLastPage", true)):
			break
	var rows: Array = best.values()
	rows.sort_custom(_before)
	var top: Array = []
	var me: Array = []
	for i in rows.size():
		var r: Array = [i + 1] + rows[i]
		if i < TOP:
			top.append(r)
		if r[1] == name:
			me = r
	return {"top": top, "me": me, "error": ""}


## a ranks above b: faster, or as fast with the higher flawless streak.
static func _before(a: Array, b: Array) -> bool:
	if not is_equal_approx(a[1], b[1]):
		return a[1] < b[1]
	return a[2] > b[2]


static func _prop_int(entry: Dictionary, key: String) -> int:
	for p in entry.get("props", []):
		if str(p.get("key", "")) == key:
			return int(str(p.get("value", "0")))
	return 0


## A crash report (tools/crashlog.js: the crashed session's log) to Talo's
## feedback ("Crash"), in parts of up to REPORT_PART characters (its limit is
## 5000). Returns "" once it's all sent, else what went wrong.
const REPORT_CATEGORY := "Crash"
const REPORT_PART := 4800

func send_report(text: String, who: String) -> String:
	var res := await _call(HTTPClient.METHOD_POST, "/players/identify", {"service": "crash-report", "identifier": who})
	if res.is_empty() or not res.has("alias"):
		return "Couldn't Send"
	var alias: Dictionary = res["alias"]
	var headers := ["X-Talo-Alias: %d" % int(alias["id"]), "X-Talo-Player: %s" % str(alias["player"]["id"])]
	var parts := ceili(float(text.length()) / REPORT_PART)
	for i in parts:
		var head := "[%d/%d] " % [i + 1, parts] if parts > 1 else ""
		var sent := await _call(HTTPClient.METHOD_POST, "/game-feedback/categories/" + REPORT_CATEGORY,
				{"comment": head + text.substr(i * REPORT_PART, REPORT_PART)}, headers)
		if sent.is_empty():
			return "Couldn't Send"
	return ""


## Play stats (main.gd: a session's runs so far), as a Talo event under this
## device's own anonymous ID ("stats" service; the ID's kept in the save).
## Seen in Talo's dashboard (Events). Returns true if it went.
const STATS_SERVICE := "stats"
static var _stats_headers: Array = []   # (this session's identity, once made)
static var _stats_identifying := false

func send_event(device_id: String, event_name: String, props: Dictionary) -> bool:
	if not await _stats_identify(device_id):
		return false
	var sent := await _call(HTTPClient.METHOD_POST, "/events",
			{"events": [{"name": event_name, "props": _prop_list(props), "timestamp": int(Time.get_unix_time_from_system() * 1000.0)}]}, _stats_headers)
	return not sent.is_empty()


## The same stats as this device's row on the "Session" board (one row per
## device, kept to its latest session: the board keeps a player's best
## score, so `score` must grow with every post: main.gd sends the time, as
## main.pacific_stamp, which also puts the newest rows first).
## One table to read them all in (Talo's Leaderboards), and readable here.
const SESSION_BOARD := "Session"

func post_session_row(device_id: String, score: int, props: Dictionary) -> bool:
	if not await _stats_identify(device_id):
		return false
	var res := await _call(HTTPClient.METHOD_POST, "/leaderboards/%s/entries" % SESSION_BOARD,
			{"score": score, "props": _prop_list(props)}, _stats_headers)
	return not res.is_empty()


## This device's stats identity, made once a session.
func _stats_identify(device_id: String) -> bool:
	while _stats_identifying:
		await get_tree().process_frame   # (another send is making it)
	if not _stats_headers.is_empty():
		return true
	_stats_identifying = true
	var res := await _call(HTTPClient.METHOD_POST, "/players/identify", {"service": STATS_SERVICE, "identifier": device_id})
	_stats_identifying = false
	if res.is_empty() or not res.has("alias"):
		return false
	var alias: Dictionary = res["alias"]
	_stats_headers = ["X-Talo-Alias: %d" % int(alias["id"]), "X-Talo-Player: %s" % str(alias["player"]["id"])]
	return true


static func _prop_list(props: Dictionary) -> Array:
	var list: Array = []
	for k in props:
		list.append({"key": str(k), "value": str(props[k])})
	return list


## One request; the reply's JSON (a Dictionary), or {} if it failed.
func _call(method: int, path: String, body = null, extra: Array = []) -> Dictionary:
	var key := access_key()
	if key == "":
		return {}
	var dev := "1" if OS.is_debug_build() else "0"   # (test runs' entries are Talo "dev" data, kept apart)
	var headers := PackedStringArray(["Authorization: Bearer " + key, "Content-Type: application/json",
			"Accept: application/json", "X-Talo-Dev-Build: " + dev, "X-Talo-Include-Dev-Data: " + dev])
	headers.append_array(extra)
	while _busy:
		await get_tree().process_frame   # (one request at a time)
	_busy = true
	var err := _http.request(API + path, headers, method, JSON.stringify(body) if body != null else "")
	if err != OK:
		_busy = false
		return {}
	var r: Array = await _http.request_completed
	_busy = false
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS or int(r[1]) < 200 or int(r[1]) >= 300:
		push_warning("leaderboard: %s -> %d %d %s" % [path, int(r[0]), int(r[1]), (r[3] as PackedByteArray).get_string_from_utf8().left(200)])
		return {}
	var parsed = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}
