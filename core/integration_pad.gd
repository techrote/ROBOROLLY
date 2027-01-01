extends Node3D
## Temporary physics integration pad — not a production robot controller or level.
## Stable child names and one versioned contract allow future lanes to replace this pad.
const CONTRACT_VERSION := 1
const FORWARD := &"rr_probe_forward"
const BACK := &"rr_probe_back"
const LEFT := &"rr_probe_left"
const RIGHT := &"rr_probe_right"
const BRAKE := &"rr_probe_brake"
var probe: RigidBody3D
var world_root: Node3D

func _bind_if_missing(action: StringName, code: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _block(label: String, pos: Vector3, size: Vector3, pitch: float, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.rotation.x = pitch
	world_root.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	var visible := MeshInstance3D.new()
	visible.mesh = mesh
	visible.material_override = _material(color, 0.72)
	body.add_child(visible)
	return body

func _ready() -> void:
	_bind_if_missing(FORWARD, KEY_W)
	_bind_if_missing(BACK, KEY_S)
	_bind_if_missing(LEFT, KEY_A)
	_bind_if_missing(RIGHT, KEY_D)
	_bind_if_missing(BRAKE, KEY_SPACE)
	world_root = Node3D.new()
	world_root.name = "WorldSeam"
	add_child(world_root)
	# Floor surface y=0, upward ramp touches it at z=-3; landing at z=-7.
	_block("Flat", Vector3(0, -0.15, 1), Vector3(8, 0.3, 8), 0, Color("#354c5c"))
	_block("Ramp", Vector3(0, 0.33, -5), Vector3(4.4, 0.24, 4.1), 0.22, Color("#417d83"))
	_block("Landing", Vector3(0, 0.64, -8.5), Vector3(5, 0.3, 3), 0, Color("#547c82"))
	_block("LeftRetainer", Vector3(-4.1, 0.15, 1), Vector3(0.20, 0.6, 8), 0, Color("#b78348"))
	_block("RightRetainer", Vector3(4.1, 0.15, 1), Vector3(0.20, 0.6, 8), 0, Color("#b78348"))
	probe = RigidBody3D.new()
	probe.name = "PhysicalProbe"
	probe.position = Vector3(0, 1.8, 2.5)
	probe.mass = 1.2
	probe.contact_monitor = true
	probe.max_contacts_reported = 8
	probe.linear_damp = 0.7
	probe.angular_damp = 0.6
	probe.can_sleep = false
	var friction := PhysicsMaterial.new()
	friction.friction = 0.85
	probe.physics_material_override = friction
	var shape := SphereShape3D.new()
	shape.radius = 0.45
	var collision := CollisionShape3D.new()
	collision.shape = shape
	probe.add_child(collision)
	var mesh := SphereMesh.new()
	mesh.radius = 0.45
	mesh.height = 0.9
	var visible := MeshInstance3D.new()
	visible.mesh = mesh
	visible.material_override = _material(Color("#e2a867"), 0.36, 0.18)
	probe.add_child(visible)
	add_child(probe)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#18242b")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#87aac0")
	env.environment.ambient_light_energy = 0.45
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_color = Color("#fff0d0")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(8, 8, 10)
	camera.look_at(Vector3(0, 0.3, -2.5))
	camera.current = true

func _physics_process(_dt: float) -> void:
	if not is_instance_valid(probe):
		return
	var intent := Input.get_vector(LEFT, RIGHT, FORWARD, BACK)
	var desired := Vector3(intent.x, 0, intent.y)
	if Input.is_action_pressed(BRAKE):
		var v := probe.linear_velocity
		var planar := Vector3(v.x, 0, v.z)
		probe.apply_central_force((-planar * 9.0).limit_length(18.0))
	elif desired.length_squared() > 0.0:
		probe.apply_central_force(desired * 8.5)

func probe_state() -> Dictionary:
	return {"contract_version": CONTRACT_VERSION, "position": probe.global_position,
		"linear_velocity": probe.linear_velocity, "contacts": probe.get_contact_count(),
		"probe_only": true}
