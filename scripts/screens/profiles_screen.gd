extends Control

const UI = preload("res://scripts/ui.gd")

var main = null
var list_box: VBoxContainer
var name_edit: LineEdit
var msg: Label


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(UI.background())
    var mc := MarginContainer.new()
    add_child(mc)
    mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        mc.add_theme_constant_override("margin_" + side, 36)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 14)
    mc.add_child(vb)
    vb.add_child(UI.label("PLAYER PROFILES", 60, UI.GOLD))

    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 14)
    name_edit = UI.line_edit("New player name")
    name_edit.text_submitted.connect(func(_t): _add())
    row.add_child(name_edit)
    var add := UI.button("ADD PLAYER", UI.GREEN, 32, Vector2(280, 84))
    add.pressed.connect(_add)
    row.add_child(add)
    vb.add_child(row)

    msg = UI.label("", 26, Color("#ffab91"))
    vb.add_child(msg)

    var sc := ScrollContainer.new()
    sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vb.add_child(sc)
    list_box = VBoxContainer.new()
    list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_box.add_theme_constant_override("separation", 10)
    sc.add_child(list_box)

    var back := UI.button("BACK", UI.BLUE, 36, Vector2(260, 80))
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.pressed.connect(on_back)
    vb.add_child(back)
    _refresh()


func _add() -> void:
    var err: String = Game.new_profile(name_edit.text)
    msg.text = err
    if err == "":
        name_edit.text = ""
        name_edit.release_focus()
    _refresh()


func _refresh() -> void:
    for c in list_box.get_children():
        c.queue_free()
    var names: Array = Game.profile_names()
    if names.is_empty():
        list_box.add_child(UI.label("No players yet - add your name above!", 34))
        return
    for n in names:
        var p: Dictionary = Game.profiles[n]
        var pn := UI.panel(Color(0, 0, 0, 0.35), 14)
        pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var hb := HBoxContainer.new()
        hb.add_theme_constant_override("separation", 16)
        pn.add_child(hb)
        var dot := ColorRect.new()
        dot.color = Game.BALL_COLORS[Game.get_color(n)]
        dot.custom_minimum_size = Vector2(44, 44)
        hb.add_child(dot)
        var nl := UI.label(n, 38, Color.WHITE)
        nl.custom_minimum_size = Vector2(260, 0)
        nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        hb.add_child(nl)
        var best_txt := "-"
        if int(p.get("best", 999)) < 999:
            best_txt = "%+d" % int(p["best"])
        var st := UI.label("W %d   L %d   D %d    Games %d    Best vs par %s    Aces %d" % [
            int(p.get("wins", 0)), int(p.get("losses", 0)), int(p.get("draws", 0)),
            int(p.get("games", 0)), best_txt, int(p.get("aces", 0))], 26, Color(0.85, 1, 0.9))
        st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        st.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        hb.add_child(st)
        var del := UI.button("DELETE", UI.RED, 26, Vector2(150, 64))
        del.pressed.connect(_delete.bind(n, del))
        hb.add_child(del)
        list_box.add_child(pn)


func _delete(n: String, btn: Button) -> void:
    if btn.text == "DELETE":
        btn.text = "SURE?"
        return
    Game.delete_profile(n)
    _refresh()


func on_back() -> void:
    main.go("menu")
