extends Node
## Autoload "Game": saved player profiles, settings and the current match setup.

const SAVE_PATH := "user://profiles.json"
const BALL_COLORS: Array = [
    Color("#ff5252"), Color("#448aff"), Color("#ffd740"),
    Color("#69f0ae"), Color("#e040fb"), Color("#ff9100"),
]
const COLOR_NAMES: Array = ["Red", "Blue", "Yellow", "Green", "Purple", "Orange"]
const MAX_NAME_LEN := 12

var profiles: Dictionary = {}
var settings: Dictionary = {"p1": "", "p2": "", "holes": 6}

# Current match (filled in by the setup screen)
var match_names: Array = ["Player 1", "Player 2"]
var match_colors: Array = [0, 1]
var match_holes: int = 6


func _ready() -> void:
    load_data()


func load_data() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return
    var data = JSON.parse_string(f.get_as_text())
    if typeof(data) != TYPE_DICTIONARY:
        return
    var p = data.get("profiles", {})
    if typeof(p) == TYPE_DICTIONARY:
        profiles = p
    var s = data.get("settings", {})
    if typeof(s) == TYPE_DICTIONARY:
        for k in s.keys():
            settings[k] = s[k]


func save_data() -> void:
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f == null:
        return
    f.store_string(JSON.stringify({"profiles": profiles, "settings": settings}))


func profile_names() -> Array:
    var ks: Array = profiles.keys()
    ks.sort_custom(func(a, b): return str(a).to_lower() < str(b).to_lower())
    return ks


## Returns "" on success, otherwise a human readable error.
func new_profile(raw_name: String) -> String:
    var n := raw_name.strip_edges()
    if n.length() == 0:
        return "Type a name first"
    if n.length() > MAX_NAME_LEN:
        return "Name is too long (max %d)" % MAX_NAME_LEN
    for existing in profiles.keys():
        if str(existing).to_lower() == n.to_lower():
            return "That name already exists"
    profiles[n] = {
        "color": profiles.size() % BALL_COLORS.size(),
        "games": 0, "wins": 0, "losses": 0, "draws": 0,
        "total_strokes": 0, "aces": 0, "best": 999,
    }
    save_data()
    return ""


func delete_profile(n: String) -> void:
    profiles.erase(n)
    save_data()


func get_color(n: String) -> int:
    if not profiles.has(n):
        return 0
    return int(profiles[n].get("color", 0)) % BALL_COLORS.size()


func cycle_color(n: String) -> void:
    if not profiles.has(n):
        return
    profiles[n]["color"] = (get_color(n) + 1) % BALL_COLORS.size()
    save_data()


## totals: strokes per player, par_total: sum of pars, aces: holes-in-one per player
func record_match(names: Array, totals: Array, par_total: int, aces: Array) -> void:
    for i in 2:
        var n: String = names[i]
        if not profiles.has(n):
            continue
        var p: Dictionary = profiles[n]
        var mine: int = totals[i]
        var theirs: int = totals[1 - i]
        p["games"] = int(p.get("games", 0)) + 1
        if mine < theirs:
            p["wins"] = int(p.get("wins", 0)) + 1
        elif mine > theirs:
            p["losses"] = int(p.get("losses", 0)) + 1
        else:
            p["draws"] = int(p.get("draws", 0)) + 1
        p["total_strokes"] = int(p.get("total_strokes", 0)) + mine
        p["aces"] = int(p.get("aces", 0)) + int(aces[i])
        var rel: int = mine - par_total
        if rel < int(p.get("best", 999)):
            p["best"] = rel
    save_data()
