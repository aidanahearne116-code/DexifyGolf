extends Node3D
## The match: 3D course, drag-to-aim input, turn switching, handover / scoreboard / winner screens.

const UI = preload("res://scripts/ui.gd")
const CourseScript = preload("res://scripts/course.gd")
const BallScript = preload("res://scripts/ball.gd")

enum S { HANDOVER, AIMING, LAUNCH, ROLLING, SINKING, SUMMARY, DONE }

const MAX_SPEED := 15.0
const MAX_STROKES := 8

var main = null
var names: Array = []
var colors: Array = []
var total_holes := 6

var state: int = S.HANDOVER
var hole_idx := 0
var honour := 0
var cur := 0
var strokes: Array = [0, 0]
var finished: Array = [false, false]
var ball_pos: Array = [Vector3.ZERO, Vector3.ZERO]
var scores: Array = [[], []]
var pars: Array = []
var aces: Array = [0, 0]
var turns_played := 0

var course = null
var ball = null
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var arrow: MeshInstance3D
var arrow_mat: StandardMaterial3D
var cam: Camera3D

var cam_yaw := 0.0
var cam_focus := Vector3.ZERO
var cam_snap := true
var rot_dir := 0
var top_view := false

var touch_id := -1
var drag_start := Vector2.ZERO
var power := 0.0
var aim_dir := Vector3(0, 0, -1)

var shot_start := Vector3.ZERO
var shot_time := 0.0
var rest_time := 0.0

var hud: CanvasLayer
var hud_root: Control
var hole_lbl: Label
var turn_lbl: Label
var p_lbls: Array = []
var power_bar: ProgressBar
var power_fill: StyleBoxFlat
var hint_lbl: Label
var overlay: Control = null
var pause_open := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_PAUSABLE
    names = Game.match_names.duplicate()
    colors = []
    for c in Game.match_colors:
        colors.append(Game.BALL_COLORS[c])
    total_holes = Game.match_holes
    _build_world()
    _build_hud()
    start_hole(0)


# ------------------------------------------------------------------ setup

func _build_world() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#8fd3ff")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.85, 0.9, 1.0)
    env.ambient_light_energy = 0.75
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -35, 0)
    sun.light_energy = 1.1
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 45.0
    add_child(sun)

    cam = Camera3D.new()
    cam.fov = 62.0
    cam.far = 250.0
    add_child(cam)
    cam.current = true

    ball = BallScript.new()
    add_child(ball)

    ghost = MeshInstance3D.new()
    var gm := SphereMesh.new()
    gm.radius = 0.22
    gm.height = 0.44
    ghost.mesh = gm
    ghost_mat = StandardMaterial3D.new()
    ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ghost.material_override = ghost_mat
    ghost.visible = false
    add_child(ghost)

    arrow = MeshInstance3D.new()
    var am := BoxMesh.new()
    am.size = Vector3(0.14, 0.03, 1.0)
    arrow.mesh = am
    arrow_mat = StandardMaterial3D.new()
    arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    arrow.material_override = arrow_mat
    arrow.visible = false
    add_child(arrow)


func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(hud)
    hud_root = Control.new()
    hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(hud_root)
    hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    # top-left: hole + both players' strokes
    var tl := UI.panel(Color(0, 0, 0, 0.55), 14)
    var vb := VBoxContainer.new()
    tl.add_child(vb)
    hole_lbl = UI.label("", 28, UI.GOLD)
    hole_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    vb.add_child(hole_lbl)
    for p in 2:
        var l := UI.label("", 28, colors[p])
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        vb.add_child(l)
        p_lbls.append(l)
    hud_root.add_child(tl)
    UI.place(tl, 0.0, 0.0, 14.0, 14.0)

    # top-centre: whose turn
    var tc := UI.panel(Color(0, 0, 0, 0.55), 14)
    turn_lbl = UI.label("", 40)
    tc.add_child(turn_lbl)
    hud_root.add_child(tc)
    UI.place(tc, 0.5, 0.0, 0.0, 14.0)

    # top-right: view + menu
    var tr := HBoxContainer.new()
    tr.add_theme_constant_override("separation", 10)
    var vbtn := UI.button("VIEW", UI.BLUE, 28, Vector2(130, 70))
    vbtn.pressed.connect(func(): top_view = not top_view)
    tr.add_child(vbtn)
    var mbtn := UI.button("MENU", Color("#546e7a"), 28, Vector2(130, 70))
    mbtn.pressed.connect(_pause)
    tr.add_child(mbtn)
    hud_root.add_child(tr)
    UI.place(tr, 1.0, 0.0, 14.0, 14.0)

    # bottom: camera rotate buttons
    var lb := UI.button("<", Color(0, 0, 0, 0.5), 56, Vector2(120, 120))
    lb.button_down.connect(func(): rot_dir = 1)
    lb.button_up.connect(func(): rot_dir = 0)
    hud_root.add_child(lb)
    UI.place(lb, 0.0, 1.0, 20.0, 20.0)
    var rb := UI.button(">", Color(0, 0, 0, 0.5), 56, Vector2(120, 120))
    rb.button_down.connect(func(): rot_dir = -1)
    rb.button_up.connect(func(): rot_dir = 0)
    hud_root.add_child(rb)
    UI.place(rb, 1.0, 1.0, 20.0, 20.0)

    # bottom-centre: power bar + hint
    power_bar = ProgressBar.new()
    power_bar.custom_minimum_size = Vector2(560, 36)
    power_bar.show_percentage = false
    power_bar.max_value = 100.0
    power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    power_bar.add_theme_stylebox_override("background", UI.sbox(Color(0, 0, 0, 0.55), 14))
    power_fill = UI.sbox(Color("#69f0ae"), 14)
    power_bar.add_theme_stylebox_override("fill", power_fill)
    power_bar.visible = false
    hud_root.add_child(power_bar)
    UI.place(power_bar, 0.5, 1.0, 0.0, 26.0)

    hint_lbl = UI.label("Drag BACK like a slingshot, release to hit", 34)
    hint_lbl.visible = false
    hud_root.add_child(hint_lbl)
    UI.place(hint_lbl, 0.5, 1.0, 0.0, 90.0)


# ------------------------------------------------------------------ flow

func start_hole(i: int) -> void:
    hole_idx = i
    if course != null:
        course.queue_free()
    course = CourseScript.new()
    add_child(course)
    course.build(i)
    for p in 2:
        strokes[p] = 0
        finished[p] = false
        ball_pos[p] = course.tee + Vector3(0, 0.3, 0)
    begin_turn(honour, true)


func begin_turn(p: int, handover: bool) -> void:
    cur = p
    var o := 1 - p
    turns_played += 1
    ball.mesh.scale = Vector3.ONE
    ball.visible = true
    ball.freeze = true
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.global_position = ball_pos[p]
    ball.set_color(colors[p])
    ghost.visible = not finished[o]
    if ghost.visible:
        ghost.global_position = ball_pos[o]
        var gc: Color = colors[o]
        ghost_mat.albedo_color = Color(gc.r, gc.g, gc.b, 0.55)
    var d: Vector3 = course.hole - ball_pos[p]
    cam_yaw = atan2(-d.x, -d.z)
    aim_dir = Vector3(d.x, 0, d.z).normalized()
    cam_snap = true
    top_view = false
    touch_id = -1
    power = 0.0
    _refresh_arrow()
    update_hud()
    if handover:
        show_handover()
    else:
        state = S.AIMING
        UI.toast(hud_root, "%s - your turn again" % names[p], colors[p])
        _show_hint()


func update_hud() -> void:
    hole_lbl.text = "HOLE %d/%d  -  %s  (Par %d)" % [hole_idx + 1, total_holes, course.title, course.par]
    for p in 2:
        var mark := "> " if p == cur else "   "
        p_lbls[p].text = "%s%s: %d" % [mark, names[p], strokes[p]]
    turn_lbl.text = "%s's shot" % names[cur]
    turn_lbl.add_theme_color_override("font_color", colors[cur])


func show_handover() -> void:
    state = S.HANDOVER
    _close_overlay()
    var ov := UI.overlay()
    hud_root.add_child(ov)
    overlay = ov
    var cc := CenterContainer.new()
    ov.add_child(cc)
    cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var pn := UI.panel()
    cc.add_child(pn)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 14)
    pn.add_child(vb)
    vb.add_child(UI.label("PASS THE PHONE TO", 36))
    vb.add_child(UI.label(String(names[cur]).to_upper(), 96, colors[cur]))
    vb.add_child(UI.label("Hole %d of %d  -  %s  -  Par %d" % [hole_idx + 1, total_holes, course.title, course.par], 30, UI.GOLD))
    if strokes[cur] > 0:
        vb.add_child(UI.label("Strokes so far on this hole: %d" % strokes[cur], 28))
    var b := UI.button("I'M READY!", UI.GREEN, 46, Vector2(460, 100))
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.pressed.connect(func():
        _close_overlay()
        state = S.AIMING
        _show_hint())
    vb.add_child(b)


func _show_hint() -> void:
    if turns_played > 3:
        return
    hint_lbl.visible = true
    hint_lbl.modulate.a = 1.0
    var tw := create_tween()
    tw.tween_interval(4.0)
    tw.tween_property(hint_lbl, "modulate:a", 0.0, 0.6)
    tw.tween_callback(func(): hint_lbl.visible = false)


func _close_overlay() -> void:
    if overlay != null:
        overlay.queue_free()
        overlay = null


# ------------------------------------------------------------------ input / aiming

func _unhandled_input(e: InputEvent) -> void:
    if state != S.AIMING:
        return
    if e is InputEventScreenTouch:
        if e.pressed and touch_id == -1:
            touch_id = e.index
            drag_start = e.position
            power = 0.0
            hint_lbl.visible = false
        elif not e.pressed and e.index == touch_id:
            var fire := power > 0.07
            touch_id = -1
            if fire:
                _shoot()
            else:
                power = 0.0
                _refresh_arrow()
    elif e is InputEventScreenDrag:
        if e.index == touch_id:
            _update_aim(e.position)


func _update_aim(p: Vector2) -> void:
    var pull := p - drag_start
    var f := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
    var r := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
    var dir := f * pull.y - r * pull.x
    var full := get_viewport().get_visible_rect().size.y * 0.4
    var dl := dir.length()
    power = clampf(dl / full, 0.0, 1.0)
    if dl > 6.0:
        aim_dir = dir / dl
    _refresh_arrow()


func _refresh_arrow() -> void:
    var aiming := touch_id != -1 and state == S.AIMING
    power_bar.visible = aiming
    power_bar.value = power * 100.0
    var show_arrow := aiming and power > 0.07
    arrow.visible = show_arrow
    if not show_arrow:
        return
    var alen := 0.8 + power * 5.5
    var c := Color("#69f0ae").lerp(Color("#ff5252"), power)
    arrow_mat.albedo_color = c
    power_fill.bg_color = c
    arrow.scale = Vector3(1, 1, alen)
    arrow.rotation = Vector3(0, atan2(aim_dir.x, aim_dir.z), 0)
    arrow.position = ball.global_position + aim_dir * (alen * 0.5 + 0.3) + Vector3(0, 0.05, 0)


func _shoot() -> void:
    state = S.LAUNCH
    strokes[cur] += 1
    shot_start = ball.global_position
    arrow.visible = false
    power_bar.visible = false
    var v := aim_dir * (MAX_SPEED * pow(power, 1.4))
    power = 0.0
    update_hud()
    ball.freeze = false
    await get_tree().physics_frame
    ball.linear_velocity = v
    ball.angular_velocity = Vector3.ZERO
    shot_time = 0.0
    rest_time = 0.0
    state = S.ROLLING
    Input.vibrate_handheld(30)


# ------------------------------------------------------------------ per-frame

func _process(delta: float) -> void:
    if rot_dir != 0:
        cam_yaw += float(rot_dir) * 1.9 * delta
        if state == S.AIMING and touch_id == -1:
            aim_dir = aim_dir.rotated(Vector3.UP, float(rot_dir) * 1.9 * delta)
    var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
    var focus: Vector3 = ball.global_position
    var dist := 6.0
    var height := 3.4
    if top_view and course != null:
        var hp: Vector3 = course.hole
        var span := ball.global_position.distance_to(hp)
        focus = (ball.global_position + hp) * 0.5
        height = 9.0 + span * 0.9
        dist = 4.0 + span * 0.25
    var k := 1.0 - exp(-delta * 7.0)
    if cam_snap:
        k = 1.0
        cam_snap = false
    cam_focus = cam_focus.lerp(focus, k)
    var want := cam_focus - fwd * dist + Vector3(0, height, 0)
    cam.global_position = cam.global_position.lerp(want, k)
    cam.look_at(cam_focus + Vector3(0, 0.2, 0), Vector3.UP)


func _physics_process(delta: float) -> void:
    if state != S.ROLLING:
        return
    shot_time += delta
    var pos: Vector3 = ball.global_position
    var vel: Vector3 = ball.linear_velocity
    var spd := vel.length()
    var hp: Vector3 = course.hole
    var d := Vector2(pos.x - hp.x, pos.z - hp.z).length()
    var dy := absf(pos.y - hp.y)

    if d < 0.42 and dy < 0.7 and spd < 6.5:
        _sink()
        return
    if d < 1.0 and spd < 3.0 and dy < 0.6:
        var pull := Vector3(hp.x - pos.x, 0.0, hp.z - pos.z).normalized()
        ball.apply_central_force(pull * 3.0 * ball.mass)
    if spd < 1.4:
        ball.linear_velocity = vel * maxf(0.0, 1.0 - 2.2 * delta)
    if pos.y < -3.0:
        _water()
        return
    if spd < 0.2:
        rest_time += delta
    else:
        rest_time = 0.0
    if rest_time > 0.45 or shot_time > 40.0:
        _settle()


func _settle() -> void:
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.freeze = true
    ball_pos[cur] = ball.global_position
    _after_shot()


func _water() -> void:
    state = S.LAUNCH
    UI.toast(hud_root, "Splash!  +1 stroke", Color("#80d8ff"))
    strokes[cur] += 1
    ball.freeze = true
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.global_position = shot_start
    ball_pos[cur] = shot_start
    update_hud()
    _after_shot()


func _sink() -> void:
    state = S.SINKING
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.freeze = true
    finished[cur] = true
    var hp: Vector3 = course.hole
    var tw := create_tween()
    tw.tween_property(ball, "global_position", Vector3(hp.x, hp.y + 0.1, hp.z), 0.2)
    tw.tween_property(ball.mesh, "scale", Vector3.ONE * 0.01, 0.2)
    tw.tween_callback(_on_sunk)


func _on_sunk() -> void:
    ball.visible = false
    var st: int = strokes[cur]
    if st == 1:
        aces[cur] += 1
    UI.toast(hud_root, "%s  (%d)" % [score_name(st, course.par), st], UI.GOLD)
    Input.vibrate_handheld(90)
    update_hud()
    _after_shot()


func score_name(st: int, par: int) -> String:
    if st == 1:
        return "HOLE IN ONE!"
    var diff := st - par
    if diff <= -3:
        return "Albatross!"
    if diff == -2:
        return "Eagle!"
    if diff == -1:
        return "Birdie!"
    if diff == 0:
        return "Par"
    if diff == 1:
        return "Bogey"
    if diff == 2:
        return "Double bogey"
    return "+%d" % diff


func _after_shot() -> void:
    state = S.LAUNCH
    if strokes[cur] >= MAX_STROKES and not finished[cur]:
        finished[cur] = true
        ball.visible = false
        UI.toast(hud_root, "Max strokes - ball picked up", Color("#ffab91"))
    update_hud()
    await get_tree().create_timer(0.9, false).timeout
    if finished[0] and finished[1]:
        _end_hole()
        return
    var nxt := _choose_next()
    begin_turn(nxt, nxt != cur)


## Golf rule: the player furthest from the cup plays next.
func _choose_next() -> int:
    var o := 1 - cur
    if finished[cur]:
        return o
    if finished[o]:
        return cur
    var hp: Vector3 = course.hole
    var dc := Vector2(ball_pos[cur].x - hp.x, ball_pos[cur].z - hp.z).length()
    var do_ := Vector2(ball_pos[o].x - hp.x, ball_pos[o].z - hp.z).length()
    if dc > do_ + 0.05:
        return cur
    return o


# ------------------------------------------------------------------ summary / results

func _sum(a: Array) -> int:
    var t := 0
    for v in a:
        t += int(v)
    return t


func _end_hole() -> void:
    state = S.SUMMARY
    for p in 2:
        scores[p].append(strokes[p])
    pars.append(course.par)
    if strokes[0] < strokes[1]:
        honour = 0
    elif strokes[1] < strokes[0]:
        honour = 1
    else:
        honour = 1 - honour
    var last := hole_idx >= total_holes - 1
    var lines: Array = []
    for p in 2:
        lines.append(["%s:  %d  -  %s" % [names[p], strokes[p], score_name(strokes[p], course.par)], colors[p]])
    var btn_text := "FINAL RESULTS" if last else "NEXT HOLE"
    _show_card("HOLE %d COMPLETE" % (hole_idx + 1), lines, [[btn_text, UI.GREEN, _after_summary]])


func _after_summary() -> void:
    if hole_idx >= total_holes - 1:
        _show_winner()
    else:
        start_hole(hole_idx + 1)


func _show_winner() -> void:
    state = S.DONE
    var t0 := _sum(scores[0])
    var t1 := _sum(scores[1])
    Game.record_match(names, [t0, t1], _sum(pars), aces)
    var head := "IT'S A DRAW!"
    if t0 < t1:
        head = "%s WINS!" % String(names[0]).to_upper()
    elif t1 < t0:
        head = "%s WINS!" % String(names[1]).to_upper()
    var lines: Array = []
    for p in 2:
        var t: int = _sum(scores[p])
        var rel := t - _sum(pars)
        var rel_txt := "E" if rel == 0 else "%+d" % rel
        lines.append(["%s:  %d strokes  (%s)" % [names[p], t, rel_txt], colors[p]])
    _show_card(head, lines, [
        ["REMATCH", UI.GREEN, func(): main.go("game")],
        ["MAIN MENU", UI.BLUE, func(): main.go("menu")],
    ], true)


func _scorecard() -> Control:
    var n: int = scores[0].size()
    if n == 0:
        return UI.label("No holes finished yet", 28)
    var grid := GridContainer.new()
    grid.columns = n + 2
    grid.add_theme_constant_override("h_separation", 6)
    grid.add_theme_constant_override("v_separation", 4)
    var cw := 84.0
    _cell(grid, "Hole", UI.GOLD, 170.0)
    for i in n:
        _cell(grid, str(i + 1), UI.GOLD, cw)
    _cell(grid, "Tot", UI.GOLD, cw + 10.0)
    _cell(grid, "Par", Color(0.8, 0.95, 0.85), 170.0)
    for i in n:
        _cell(grid, str(pars[i]), Color(0.8, 0.95, 0.85), cw)
    _cell(grid, str(_sum(pars)), Color(0.8, 0.95, 0.85), cw + 10.0)
    for p in 2:
        _cell(grid, names[p], colors[p], 170.0)
        for i in n:
            var s: int = scores[p][i]
            var col := Color.WHITE
            if s < int(pars[i]):
                col = Color("#69f0ae")
            elif s > int(pars[i]):
                col = Color("#ff8a80")
            _cell(grid, str(s), col, cw)
        _cell(grid, str(_sum(scores[p])), colors[p], cw + 10.0)
    return grid


func _cell(grid: GridContainer, text: String, col: Color, w: float) -> void:
    var l := UI.label(text, 28, col)
    l.custom_minimum_size = Vector2(w, 40)
    l.clip_text = true
    grid.add_child(l)


## buttons: Array of [text, color, Callable]
func _show_card(title: String, lines: Array, buttons: Array, confetti: bool = false, with_card: bool = true) -> void:
    _close_overlay()
    var ov := UI.overlay()
    hud_root.add_child(ov)
    overlay = ov
    var cc := CenterContainer.new()
    ov.add_child(cc)
    cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var pn := UI.panel()
    cc.add_child(pn)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 12)
    pn.add_child(vb)
    vb.add_child(UI.label(title, 58, UI.GOLD))
    for ln in lines:
        vb.add_child(UI.label(ln[0], 36, ln[1]))
    if with_card:
        var sc := _scorecard()
        sc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        vb.add_child(sc)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 18)
    for b in buttons:
        var btn := UI.button(b[0], b[1], 38, Vector2(340, 90))
        var cb: Callable = b[2]
        btn.pressed.connect(func():
            _close_overlay()
            cb.call())
        row.add_child(btn)
    vb.add_child(row)
    if confetti:
        var cp := CPUParticles2D.new()
        cp.amount = 90
        cp.lifetime = 3.2
        cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
        cp.emission_rect_extents = Vector2(700, 10)
        cp.position = Vector2(640, -20)
        cp.direction = Vector2(0, 1)
        cp.spread = 25.0
        cp.gravity = Vector2(0, 220)
        cp.initial_velocity_min = 80.0
        cp.initial_velocity_max = 240.0
        cp.scale_amount_min = 5.0
        cp.scale_amount_max = 10.0
        cp.color = Color(1, 0.35, 0.35)
        cp.hue_variation_min = -1.0
        cp.hue_variation_max = 1.0
        ov.add_child(cp)
        cp.emitting = true


# ------------------------------------------------------------------ pause / back

func _pause() -> void:
    if overlay != null:
        return
    get_tree().paused = true
    pause_open = true
    _show_card("PAUSED", [], [
        ["RESUME", UI.GREEN, _resume],
        ["QUIT MATCH", UI.RED, func(): main.go("menu")],
    ])


func _resume() -> void:
    pause_open = false
    get_tree().paused = false


func on_back() -> void:
    if pause_open:
        _close_overlay()
        _resume()
    elif state == S.DONE:
        main.go("menu")
    else:
        _pause()
