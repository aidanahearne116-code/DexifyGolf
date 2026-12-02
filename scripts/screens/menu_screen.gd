extends Control

const UI = preload("res://scripts/ui.gd")

var main = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(UI.background())
    var cc := CenterContainer.new()
    add_child(cc)
    cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 16)
    cc.add_child(vb)
    vb.add_child(UI.label("DEXIFYGOLF", 96, UI.GOLD))
    vb.add_child(UI.label("2-player pass & play  -  one phone, two golfers", 32))
    var gap := Control.new()
    gap.custom_minimum_size = Vector2(0, 20)
    vb.add_child(gap)
    var play := UI.button("PLAY", UI.GREEN, 48, Vector2(520, 100))
    play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    play.pressed.connect(func(): main.go("setup"))
    vb.add_child(play)
    var prof := UI.button("PLAYER PROFILES", UI.BLUE, 38, Vector2(520, 88))
    prof.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    prof.pressed.connect(func(): main.go("profiles"))
    vb.add_child(prof)
    var how := UI.button("HOW TO PLAY", Color("#8e6bd8"), 38, Vector2(520, 88))
    how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    how.pressed.connect(_show_help)
    vb.add_child(how)
    var quit := UI.button("QUIT", UI.RED, 34, Vector2(520, 76))
    quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    quit.pressed.connect(func(): get_tree().quit())
    vb.add_child(quit)


func _show_help() -> void:
    UI.message(self, "HOW TO PLAY",
        "Put your finger anywhere and drag BACK like a slingshot - the further you pull, the harder the shot. " +
        "Release to hit. The arrow shows where the ball will go.\n\n" +
        "Use the < and > buttons to turn the camera, and VIEW for a bird's-eye look at the hole.\n\n" +
        "Players take turns (the golfer furthest from the cup plays). After each shot the phone is handed over. " +
        "Fewest total strokes wins. Water costs +1 stroke, and 8 strokes is the maximum per hole.")


func on_back() -> void:
    get_tree().quit()
