extends RefCounted
## Shared UI helpers: big, rounded, touch-friendly widgets built from code.

const GREEN := Color("#2e9e4f")
const BLUE := Color("#2f7fd8")
const RED := Color("#d9534f")
const GOLD := Color("#ffe57f")
const PANEL := Color(0.04, 0.16, 0.12, 0.94)


static func sbox(bg: Color, radius: int = 22) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.set_corner_radius_all(radius)
    s.content_margin_left = 26.0
    s.content_margin_right = 26.0
    s.content_margin_top = 10.0
    s.content_margin_bottom = 10.0
    return s


static func button(text: String, color: Color = GREEN, fs: int = 34, min_size: Vector2 = Vector2(300, 84)) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", fs)
    for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        b.add_theme_color_override(k, Color.WHITE)
    b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
    var normal := sbox(color)
    normal.shadow_color = Color(0, 0, 0, 0.35)
    normal.shadow_size = 6
    normal.shadow_offset = Vector2(0, 4)
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", sbox(color.lightened(0.1)))
    b.add_theme_stylebox_override("pressed", sbox(color.darkened(0.2)))
    b.add_theme_stylebox_override("disabled", sbox(color.darkened(0.55)))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    return b


static func label(text: String, fs: int = 32, color: Color = Color.WHITE) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
    l.add_theme_constant_override("outline_size", maxi(2, fs / 10))
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return l


static func panel(bg: Color = PANEL, pad: int = 28) -> PanelContainer:
    var p := PanelContainer.new()
    var s := sbox(bg, 28)
    s.content_margin_left = float(pad)
    s.content_margin_right = float(pad)
    s.content_margin_top = float(pad) * 0.7
    s.content_margin_bottom = float(pad) * 0.7
    p.add_theme_stylebox_override("panel", s)
    return p


static func line_edit(placeholder: String) -> LineEdit:
    var e := LineEdit.new()
    e.placeholder_text = placeholder
    e.max_length = 12
    e.custom_minimum_size = Vector2(420, 84)
    e.add_theme_font_size_override("font_size", 34)
    e.add_theme_color_override("font_color", Color("#102a1e"))
    e.add_theme_color_override("font_placeholder_color", Color(0.1, 0.2, 0.15, 0.5))
    e.add_theme_color_override("caret_color", Color("#102a1e"))
    e.add_theme_stylebox_override("normal", sbox(Color(1, 1, 1, 0.95)))
    e.add_theme_stylebox_override("focus", sbox(Color(1, 1, 0.9, 1.0)))
    return e


static func background() -> Control:
    var g := Gradient.new()
    g.colors = PackedColorArray([Color("#1fa06a"), Color("#0b3d2e")])
    g.offsets = PackedFloat32Array([0.0, 1.0])
    var gt := GradientTexture2D.new()
    gt.gradient = g
    gt.fill_from = Vector2(0.5, 0.0)
    gt.fill_to = Vector2(0.5, 1.0)
    gt.width = 8
    gt.height = 256
    var tr := TextureRect.new()
    tr.texture = gt
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    return tr


## Full-screen dimmed layer that swallows touches.
static func overlay(dim: Color = Color(0.02, 0.08, 0.06, 0.9)) -> Control:
    var c := Control.new()
    c.mouse_filter = Control.MOUSE_FILTER_STOP
    c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var r := ColorRect.new()
    r.color = dim
    r.mouse_filter = Control.MOUSE_FILTER_STOP
    r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    c.add_child(r)
    return c


## Anchor a control to a screen point (ax, ay in 0, 0.5, 1) with a margin; it grows from there.
static func place(c: Control, ax: float, ay: float, mx: float = 0.0, my: float = 0.0) -> void:
    c.anchor_left = ax
    c.anchor_right = ax
    c.anchor_top = ay
    c.anchor_bottom = ay
    var sx := 0.0
    if ax < 0.5:
        sx = 1.0
    elif ax > 0.5:
        sx = -1.0
    var sy := 0.0
    if ay < 0.5:
        sy = 1.0
    elif ay > 0.5:
        sy = -1.0
    c.offset_left = mx * sx
    c.offset_right = mx * sx
    c.offset_top = my * sy
    c.offset_bottom = my * sy
    if ax < 0.5:
        c.grow_horizontal = Control.GROW_DIRECTION_END
    elif ax > 0.5:
        c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    else:
        c.grow_horizontal = Control.GROW_DIRECTION_BOTH
    if ay < 0.5:
        c.grow_vertical = Control.GROW_DIRECTION_END
    elif ay > 0.5:
        c.grow_vertical = Control.GROW_DIRECTION_BEGIN
    else:
        c.grow_vertical = Control.GROW_DIRECTION_BOTH


static func toast(parent: Control, text: String, color: Color = Color.WHITE, ay: float = 0.24) -> void:
    var p := panel(Color(0, 0, 0, 0.72), 18)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(label(text, 44, color))
    parent.add_child(p)
    place(p, 0.5, ay)
    p.modulate.a = 0.0
    var tw := p.create_tween()
    tw.tween_property(p, "modulate:a", 1.0, 0.15)
    tw.tween_interval(1.6)
    tw.tween_property(p, "modulate:a", 0.0, 0.4)
    tw.tween_callback(p.queue_free)


## Simple "title + text + OK" popup.
static func message(parent: Control, title: String, body: String) -> void:
    var ov := overlay()
    parent.add_child(ov)
    var cc := CenterContainer.new()
    ov.add_child(cc)
    cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var pn := panel()
    cc.add_child(pn)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 18)
    pn.add_child(vb)
    vb.add_child(label(title, 54, GOLD))
    var b := label(body, 30)
    b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    b.custom_minimum_size = Vector2(900, 0)
    vb.add_child(b)
    var ok := button("GOT IT", GREEN)
    ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    ok.pressed.connect(ov.queue_free)
    vb.add_child(ok)
