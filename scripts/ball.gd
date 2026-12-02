extends RigidBody3D
## The golf ball: a bouncy, slightly damped rigid sphere.

const RADIUS := 0.22

var mesh: MeshInstance3D
var mat: StandardMaterial3D


func _init() -> void:
    mass = 0.5
    continuous_cd = true
    can_sleep = false
    linear_damp = 0.45
    angular_damp = 1.2
    var pm := PhysicsMaterial.new()
    pm.friction = 0.6
    pm.bounce = 0.1
    physics_material_override = pm

    var cs := CollisionShape3D.new()
    var sh := SphereShape3D.new()
    sh.radius = RADIUS
    cs.shape = sh
    add_child(cs)

    mesh = MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = RADIUS
    sm.height = RADIUS * 2.0
    mesh.mesh = sm
    mat = StandardMaterial3D.new()
    mat.roughness = 0.25
    mesh.material_override = mat
    add_child(mesh)

    # little white dots so you can see the ball spin
    var dot_mat := StandardMaterial3D.new()
    dot_mat.albedo_color = Color.WHITE
    for off in [Vector3(RADIUS, 0, 0), Vector3(-RADIUS, 0, 0), Vector3(0, 0, RADIUS), Vector3(0, 0, -RADIUS), Vector3(0, RADIUS, 0)]:
        var d := MeshInstance3D.new()
        var dm := SphereMesh.new()
        dm.radius = 0.055
        dm.height = 0.11
        d.mesh = dm
        d.material_override = dot_mat
        d.position = off
        mesh.add_child(d)

    freeze = true
    freeze_mode = RigidBody3D.FREEZE_MODE_STATIC


func set_color(c: Color) -> void:
    mat.albedo_color = c
