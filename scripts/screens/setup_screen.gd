extends Control

const UI = preload("res://scripts/ui.gd")

var main = null
var names: Array = []
var idx: Array = [-1, -1]
var holes := 6
var root: Control = null
var name_edit: LineEdit
var msg_text := ""


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(UI.background())
    holes = int(Game.settings.get("holes", 6))
    if holes != 3 and holes != 6:
        holes = 6
    names = Game.profile_names()
    var n1 := str(Game.settings.get("p1", ""))
    var n2 := str(Game.settings.get("p2", ""))
    if names.has(n1):
        idx[0] = names.find(n1)
    if names.has(n2):
        idx[1] = names.find(n2)
    _fix_idx()
    _build()


func _fix_idx() -> void:
    var cnt := names.size()
    if cnt == 0:
        idx = [-1, -1]
        return
    if idx[0] < 0 or idx[0] >= cnt:
        idx[0] = 0
    if cnt == 1:
        idx[1] = -1
        return
    if idx[1] < 0 or idx[1] >= cnt or idx[1] == idx[0]:
        idx[1] = (idx[0] + 1) % cnt


func _build() -> void:
    if root != null:
        remove_child(root)
        root.queue_free()
    var mc := MarginContainer.new()
    root = mc
    add_child(mc)
    mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        mc.add_theme_constant_override("margin_" + side, 30)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 12)
    mc.add_child(vb)
    vb.add_child(UI.label("NEW MATCH", 56, UI.GOLD))

    var cards := HBoxContainer.new()
    cards.add_theme_constant_override("separation", 20)
    cards.add_child(_player_card(0))
    cards.add_child(_player_card(1))
    vb.add_child(cards)

    var add_row := HBoxContainer.new()
    add_row.alignment = BoxContainer.ALIGNMENT_CENTER
    add_row.add_theme_constant_override("separation", 14)
    name_edit = UI.line_edit("Add a new player")
    name_edit.text_submitted.connect(func(_t): _add())
    add_row.add_child(name_edit)
    var add := UI.button("ADD", UI.BLUE, 32, Vector2(180, 80))
    add.pressed.connect(_add)
    add_row.add_child(add)
    var hb := UI.button("HOLES: %d" % holes, Color("#8e6bd8"), 32, Vector2(260, 80))
    hb.pressed.connect(_toggle_holes)
    add_row.add_child(hb)
    vb.add_child(add_row)

    var info := UI.label(msg_text, 26, Color("#ffab91"))
    info.custom_minimum_size = Vector2(0, 34)
    vb.add_child(info)

    var bottom := HBoxContainer.new()
    bottom.alignment = BoxContainer.ALIGNMENT_CENTER
    bottom.add_theme_constant_override("separation", 20)
    var back := UI.button("BACK", UI.RED, 34, Vector2(240, 88))
    back.pressed.connect(on_back)
    bottom.add_child(back)
    var start := UI.button("START MATCH", UI.GREEN, 42, Vector2(480, 96))
    start.disabled = names.size() < 2
    start.pressed.connect(_start)
    bottom.add_child(start)
    vb.add_child(bottom)
    if names.size() < 2:
        info.text = "Add at least two players to start"


func _player_card(p: int) -> Control:
    var pn := UI.panel(UI.PANEL, 16)
    pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 8)
    pn.add_child(vb)
    vb.add_child(UI.label("PLAYER %d" % (p + 1), 28, UI.GOLD))
    var nm := "-"
    var col := Color.WHITE
    if idx[p] >= 0:
        nm = names[idx[p]]
        col = Game.BALL_COLORS[Game.get_color(nm)]
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 10)
    var left := UI.button("<", UI.BLUE, 44, Vector2(84, 84))
    left.pressed.connect(_step.bind(p, -1))
    row.add_child(left)
    var lbl := UI.label(nm, 42, col)
    lbl.custom_minimum_size = Vector2(300, 0)
    row.add_child(lbl)
    var right := UI.button(">", UI.BLUE, 44, Vector2(84, 84))
    right.pressed.connect(_step.bind(p, 1))
    row.add_child(right)
    vb.add_child(row)
    if idx[p] >= 0:
        var ci := Game.get_color(nm)
        var cb := UI.button("Ball colour: %s" % Game.COLOR_NAMES[ci], Game.BALL_COLORS[ci].darkened(0.3), 28, Vector2(0, 64))
        cb.pressed.connect(_cycle.bind(nm))
        vb.add_child(cb)
    return pn


func _step(p: int, dir: int) -> void:
    if names.size() < 2:
        return
    var o := 1 - p
    var i: int = idx[p]
    for k in names.size():
        i = posmod(i + dir, names.size())
        if i != idx[o]:
            break
    idx[p] = i
    _build()


func _cycle(n: String) -> void:
    Game.cycle_color(n)
    _build()


func _toggle_holes() -> void:
    holes = 3 if holes == 6 else 6
    _build()


func _add() -> void:
    var err: String = Game.new_profile(name_edit.text)
    msg_text = err
    if err == "":
        var new_name := name_edit.text.strip_edges()
        names = Game.profile_names()
        var at := names.find(new_name)
        if idx[0] < 0:
            idx[0] = at
        elif idx[1] < 0 or names.size() == 2:
            idx[1] = at
        else:
            idx[1] = at
        _fix_idx()
    _build()


func _start() -> void:
    if names.size() < 2 or idx[0] == idx[1]:
        return
    var n0: String = names[idx[0]]
    var n1: String = names[idx[1]]
    var c0 := Game.get_color(n0)
    var c1 := Game.get_color(n1)
    if c0 == c1:
        c1 = (c1 + 1) % Game.BALL_COLORS.size()
    Game.match_names = [n0, n1]
    Game.match_colors = [c0, c1]
    Game.match_holes = holes
    Game.settings["p1"] = n0
    Game.settings["p2"] = n1
    Game.settings["holes"] = holes
    Game.save_data()
    main.go("game")


func on_back() -> void:
    main.go("menu")
