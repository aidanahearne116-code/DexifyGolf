extends Node3D
## Builds one mini-golf hole entirely from code (floors, walls, ramps, water, bumpers, movers).
## All holes run towards -Z. `tee` and `hole` are floor-level positions.

const COUNT := 6
const TITLES: Array = ["First Tee", "Dogleg Right", "Water Bridge", "Hill Climb", "Windmill", "The Gauntlet"]
const PARS: Array = [2, 3, 3, 3, 3, 4]

const THICK := 0.4
const WALL_H := 0.8
const C_GRASS := Color("#3fae55")
const C_STRIPE := Color("#4bc063")
const C_WALL := Color("#8d5a34")
const C_WOOD := Color("#b98a52")
const C_BUMP := Color("#ff5d8f")
const C_MOVER := Color("#ffb300")

var tee := Vector3(0, 0, -2)
var hole := Vector3.ZERO
var par := 3
var title := ""

var floor_mat: PhysicsMaterial
var wall_mat: PhysicsMaterial
var bump_mat: PhysicsMaterial

var t := 0.0
var movers: Array = []    # {node, base, axis, amp, speed, phase}
var spinners: Array = []  # {node, speed}


func _init() -> void:
    floor_mat = PhysicsMaterial.new()
    floor_mat.friction = 0.6
    floor_mat.bounce = 0.0
    wall_mat = PhysicsMaterial.new()
    wall_mat.friction = 0.2
    wall_mat.bounce = 0.4
    bump_mat = PhysicsMaterial.new()
    bump_mat.friction = 0.1
    bump_mat.bounce = 0.75


func build(i: int) -> void:
    title = TITLES[i]
    par = PARS[i]
    match i:
        0: _hole0()
        1: _hole1()
        2: _hole2()
        3: _hole3()
        4: _hole4()
        5: _hole5()
    _finish()


func _physics_process(delta: float) -> void:
    t += delta
    for m in movers:
        var n: Node3D = m["node"]
        n.position = m["base"] + m["axis"] * (sin(t * m["speed"] + m["phase"]) * m["amp"])
    for s in spinners:
        var n2: Node3D = s["node"]
        n2.rotation.y += s["speed"] * delta


# ---------------------------------------------------------------- holes

func _hole0() -> void:
    _floor_rect(-2.5, -20.0, 2.5, 0.0)
    _poly([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(2.5, -20), Vector2(-2.5, -20)], true)
    tee = Vector3(0, 0, -2)
    hole = Vector3(0, 0, -17.5)
    _bumper(Vector3(-1.0, 0, -9.0), 0.45)
    _bumper(Vector3(1.2, 0, -12.5), 0.45)
    _scenery(-2.5, 2.5, 0.0, -20.0)


func _hole1() -> void:
    _floor_rect(-2.5, -14.0, 2.5, 0.0)
    _floor_rect(2.5, -14.0, 14.0, -9.0)
    _poly([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(2.5, -9), Vector2(14, -9),
        Vector2(14, -14), Vector2(-2.5, -14)], true)
    tee = Vector3(0, 0, -2)
    hole = Vector3(12.0, 0, -11.5)
    _bumper(Vector3(0.0, 0, -11.5), 0.5)
    _slider(Vector3(7.5, 0.4, -11.5), Vector3(0.5, 0.8, 2.2), Vector3(0, 0, 1), 1.1, 1.6, 0.0)
    _scenery(-2.5, 14.0, 0.0, -14.0)


func _hole2() -> void:
    _floor_rect(-3.0, -7.0, 3.0, 0.0)
    _floor_rect(-0.9, -17.0, 0.9, -7.0, 0.0, C_WOOD, false)
    _floor_rect(-3.0, -24.0, 3.0, -17.0)
    _poly([Vector2(-3, -7), Vector2(-3, 0), Vector2(3, 0), Vector2(3, -7)], false)
    _wall_seg(Vector2(-3, -7), Vector2(-1.4, -7))
    _wall_seg(Vector2(3, -7), Vector2(1.4, -7))
    _poly([Vector2(-1.4, -17), Vector2(-3, -17), Vector2(-3, -24), Vector2(3, -24), Vector2(3, -17), Vector2(1.4, -17)], false)
    _water(-8.0, -17.0, 8.0, -7.0)
    tee = Vector3(0, 0, -2)
    hole = Vector3(0, 0, -21.5)
    _bumper(Vector3(-1.9, 0, -20.0), 0.45)
    _bumper(Vector3(1.9, 0, -20.0), 0.45)
    _scenery(-3.0, 3.0, 0.0, -24.0)


func _hole3() -> void:
    _floor_rect(-2.5, -8.0, 2.5, 0.0)
    _wall_seg(Vector2(-2.5, 0), Vector2(2.5, 0))
    _wall_seg(Vector2(-2.5, 0), Vector2(-2.5, -8))
    _wall_seg(Vector2(2.5, 0), Vector2(2.5, -8))
    _ramp(-2.5, 2.5, -8.0, -15.0, 0.0, 1.6)
    var py := 1.6
    _floor_rect(-2.5, -23.0, 2.5, -15.0, py)
    _wall_seg(Vector2(-2.5, -15), Vector2(-2.5, -23), py)
    _wall_seg(Vector2(2.5, -15), Vector2(2.5, -23), py)
    _wall_seg(Vector2(-2.5, -23), Vector2(2.5, -23), py)
    _boost(Vector3(0, 0, -5.5), Vector2(2.2, 2.0), Vector3(0, 0, -1))
    tee = Vector3(0, 0, -2)
    hole = Vector3(0, py, -20.5)
    _slider(Vector3(0, py + 0.4, -17.0), Vector3(2.0, 0.8, 0.5), Vector3(1, 0, 0), 1.2, 1.7, 0.0)
    _scenery(-2.5, 2.5, 0.0, -23.0)


func _hole4() -> void:
    _floor_rect(-3.0, -24.0, 3.0, 0.0)
    _poly([Vector2(-3, 0), Vector2(3, 0), Vector2(3, -24), Vector2(-3, -24)], true)
    tee = Vector3(0, 0, -2)
    hole = Vector3(0, 0, -21.5)
    _bumper(Vector3(-1.9, 0, -5.0), 0.45)
    _bumper(Vector3(1.9, 0, -5.0), 0.45)
    _spinner(Vector3(0, 0.4, -12.0), 4.4, 1.5)
    _bumper(Vector3(0.0, 0, -18.0), 0.4)
    _scenery(-3.0, 3.0, 0.0, -24.0)


func _hole5() -> void:
    _floor_rect(-3.0, -22.0, 3.0, 0.0)
    _floor_rect(-0.8, -24.0, 0.8, -22.0, 0.0, C_WOOD, false)
    _floor_rect(-3.0, -30.0, 3.0, -24.0)
    _poly([Vector2(-3, 0), Vector2(3, 0), Vector2(3, -30), Vector2(-3, -30)], true)
    _water(-3.0, -24.0, 3.0, -22.0)
    tee = Vector3(0, 0, -2)
    hole = Vector3(0, 0, -28.0)
    _slider(Vector3(0, 0.4, -7.0), Vector3(3.0, 0.8, 0.5), Vector3(1, 0, 0), 1.5, 1.8, 0.0)
    _slider(Vector3(0, 0.4, -12.0), Vector3(3.0, 0.8, 0.5), Vector3(1, 0, 0), 1.5, 1.8, PI)
    _bumper(Vector3(-1.6, 0, -17.0), 0.45)
    _bumper(Vector3(1.6, 0, -17.0), 0.45)
    _bumper(Vector3(0.0, 0, -19.5), 0.45)
    _scenery(-3.0, 3.0, 0.0, -30.0)


# ---------------------------------------------------------------- building blocks

func _mat(c: Color, emissive: bool = false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.9
    if emissive:
        m.emission_enabled = true
        m.emission = c
        m.emission_energy_multiplier = 0.6
    return m


func _visual_box(pos: Vector3, size: Vector3, col: Color, parent: Node = null) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = _mat(col)
    mi.position = pos
    if parent == null:
        add_child(mi)
    else:
        parent.add_child(mi)
    return mi


func _box(pos: Vector3, size: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, pm: PhysicsMaterial = null) -> StaticBody3D:
    var b := StaticBody3D.new()
    b.position = pos
    b.rotation = rot
    b.physics_material_override = pm if pm != null else floor_mat
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    b.add_child(cs)
    _visual_box(Vector3.ZERO, size, col, b)
    add_child(b)
    return b


func _floor_rect(x0: float, z0: float, x1: float, z1: float, y: float = 0.0, col: Color = C_GRASS, stripes: bool = true) -> void:
    var w := absf(x1 - x0)
    var l := absf(z1 - z0)
    var cx := (x0 + x1) * 0.5
    var cz := (z0 + z1) * 0.5
    _box(Vector3(cx, y - 0.25, cz), Vector3(w, 0.5, l), col)
    if stripes:
        var zmin := minf(z0, z1)
        var n := int(l / 2.0)
        for k in n:
            if k % 2 == 0:
                _visual_box(Vector3(cx, y + 0.006, zmin + k * 2.0 + 1.0), Vector3(w, 0.012, 2.0), C_STRIPE)


func _wall_seg(a: Vector2, b: Vector2, y: float = 0.0, col: Color = C_WALL) -> void:
    var d := b - a
    var mid := (a + b) * 0.5
    var wl := d.length() + THICK
    _box(Vector3(mid.x, y + 0.2, mid.y), Vector3(wl, WALL_H + 0.4, THICK), col,
        Vector3(0, atan2(-d.y, d.x), 0), wall_mat)


func _poly(points: Array, closed: bool, y: float = 0.0) -> void:
    for i in points.size() - 1:
        _wall_seg(points[i], points[i + 1], y)
    if closed:
        _wall_seg(points[points.size() - 1], points[0], y)


## Ramp rising towards -Z from (z_a, y_a) to (z_b, y_b) with side walls.
func _ramp(x0: float, x1: float, z_a: float, z_b: float, y_a: float, y_b: float) -> void:
    var dz := z_a - z_b
    var dy := y_b - y_a
    var rl := sqrt(dz * dz + dy * dy)
    var ang := atan2(dy, dz)
    var mid := Vector3((x0 + x1) * 0.5, (y_a + y_b) * 0.5, (z_a + z_b) * 0.5)
    var n := Vector3(0, cos(ang), sin(ang))
    _box(mid - n * 0.25, Vector3(absf(x1 - x0), 0.5, rl + 0.2), Color("#5fc16f"), Vector3(ang, 0, 0))
    for x in [x0, x1]:
        _box(mid + n * 0.4 + Vector3(x, 0, 0) - Vector3(mid.x, 0, 0), Vector3(THICK, WALL_H, rl + 0.2), C_WALL, Vector3(ang, 0, 0), wall_mat)


func _bumper(floor_pos: Vector3, r: float = 0.45) -> void:
    var b := StaticBody3D.new()
    b.position = floor_pos + Vector3(0, 0.4, 0)
    b.physics_material_override = bump_mat
    var cs := CollisionShape3D.new()
    var sh := CylinderShape3D.new()
    sh.radius = r
    sh.height = 0.8
    cs.shape = sh
    b.add_child(cs)
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = r
    cm.bottom_radius = r
    cm.height = 0.8
    mi.mesh = cm
    mi.material_override = _mat(C_BUMP, true)
    b.add_child(mi)
    var cap := MeshInstance3D.new()
    var cap_m := CylinderMesh.new()
    cap_m.top_radius = r * 0.7
    cap_m.bottom_radius = r * 0.7
    cap_m.height = 0.06
    cap.mesh = cap_m
    cap.material_override = _mat(Color.WHITE)
    cap.position = Vector3(0, 0.41, 0)
    b.add_child(cap)
    add_child(b)


func _anim_body(pos: Vector3) -> AnimatableBody3D:
    var a := AnimatableBody3D.new()
    a.sync_to_physics = true
    a.position = pos
    a.physics_material_override = wall_mat
    add_child(a)
    return a


func _add_box_shape(body: Node3D, size: Vector3, col: Color, offset: Vector3 = Vector3.ZERO) -> void:
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    cs.position = offset
    body.add_child(cs)
    _visual_box(offset, size, col, body)


func _slider(pos: Vector3, size: Vector3, axis: Vector3, amp: float, speed: float, phase: float) -> void:
    var a := _anim_body(pos)
    _add_box_shape(a, size, C_MOVER)
    movers.append({"node": a, "base": pos, "axis": axis, "amp": amp, "speed": speed, "phase": phase})


func _spinner(pos: Vector3, length: float, speed: float) -> void:
    var a := _anim_body(pos)
    _add_box_shape(a, Vector3(length, 0.7, 0.3), C_MOVER)
    _add_box_shape(a, Vector3(0.3, 0.7, length), Color("#ff7043"))
    var hub := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.35
    cm.bottom_radius = 0.35
    cm.height = 0.9
    hub.mesh = cm
    hub.material_override = _mat(Color.WHITE)
    a.add_child(hub)
    spinners.append({"node": a, "speed": speed})


func _water(x0: float, z0: float, x1: float, z1: float, y: float = -0.35) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(absf(x1 - x0), 0.05, absf(z1 - z0))
    mi.mesh = bm
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.15, 0.55, 1.0, 0.8)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.roughness = 0.1
    mi.material_override = m
    mi.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
    add_child(mi)


func _boost(floor_pos: Vector3, size: Vector2, dir: Vector3) -> void:
    var a := Area3D.new()
    a.position = floor_pos + Vector3(0, 0.3, 0)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(size.x, 0.6, size.y)
    cs.shape = bs
    a.add_child(cs)
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(size.x, 0.02, size.y)
    mi.mesh = bm
    mi.material_override = _mat(Color("#ffee58"), true)
    mi.position = Vector3(0, -0.29, 0)
    a.add_child(mi)
    add_child(a)
    a.body_entered.connect(_on_boost.bind(dir.normalized()))


func _on_boost(body: Node3D, dir: Vector3) -> void:
    if body is RigidBody3D:
        body.linear_velocity += dir * 6.0


func _scenery(xl: float, xr: float, z_from: float, z_to: float) -> void:
    var z := z_from - 2.0
    var k := 0
    while z > z_to:
        _tree(Vector3(xl - 2.5 - float(k % 3) * 0.8, 0, z))
        _tree(Vector3(xr + 2.5 + float((k + 1) % 3) * 0.8, 0, z - 2.0))
        z -= 6.0
        k += 1


func _tree(p: Vector3) -> void:
    _visual_box(p + Vector3(0, 0.5, 0), Vector3(0.35, 1.0, 0.35), Color("#6d4c2f"))
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.0
    cm.bottom_radius = 1.1
    cm.height = 2.6
    mi.mesh = cm
    mi.material_override = _mat(Color("#2e8b4a"))
    mi.position = p + Vector3(0, 2.2, 0)
    add_child(mi)


func _finish() -> void:
    # cup, rim, flag and tee marker (visual only)
    var rim := MeshInstance3D.new()
    var rm := CylinderMesh.new()
    rm.top_radius = 0.42
    rm.bottom_radius = 0.42
    rm.height = 0.01
    rim.mesh = rm
    rim.material_override = _mat(Color("#e8e8e8"))
    rim.position = hole + Vector3(0, 0.012, 0)
    add_child(rim)
    var cup := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.34
    cm.bottom_radius = 0.34
    cm.height = 0.01
    cup.mesh = cm
    cup.material_override = _mat(Color("#101010"))
    cup.position = hole + Vector3(0, 0.02, 0)
    add_child(cup)
    _visual_box(hole + Vector3(0, 0.95, 0), Vector3(0.05, 1.9, 0.05), Color.WHITE)
    _visual_box(hole + Vector3(0.3, 1.65, 0), Vector3(0.6, 0.4, 0.03), Color("#ff3b30"))
    var tm := MeshInstance3D.new()
    var tc := CylinderMesh.new()
    tc.top_radius = 0.45
    tc.bottom_radius = 0.45
    tc.height = 0.01
    tm.mesh = tc
    tm.material_override = _mat(Color("#ffffff"))
    tm.position = tee + Vector3(0, 0.014, 0)
    add_child(tm)
