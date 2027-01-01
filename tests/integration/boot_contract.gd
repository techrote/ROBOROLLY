extends SceneTree
## Actual headless main-scene entry. Ordinary action input only; no body teleport.
func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	printerr("ROBOROLLY_INTEGRATION_FAIL ", message)
	quit(2)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
	await process_frame

func run() -> void:
	if DisplayServer.get_name().to_lower() != "headless":
		fail("headless only")
		return
	var expected_refusal := "--expect-refusal" in OS.get_cmdline_user_args()
	var scene := load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	var boot: Node3D = scene.instantiate()
	root.add_child(boot)
	current_scene = boot
	await process_frame
	if expected_refusal:
		if boot.admitted or is_instance_valid(boot.entry) or boot.get_node_or_null("IntegrationPad") != null:
			fail("unverified runtime admitted")
			return
		print("ROBOROLLY_REFUSAL_PASS ", JSON.stringify(boot.receipt))
		boot.queue_free()
		await process_frame
		quit(0)
		return
	if not boot.admitted or not is_instance_valid(boot.entry) or not boot.receipt.verified_rapier or boot.receipt.graphical_vulkan:
		fail("headless native entry not admitted exactly")
		return
	var entry: Node3D = boot.entry
	var initial: Vector3 = entry.probe.global_position
	await ticks(96)
	var rest: Dictionary = entry.probe_state()
	if rest.position.y > 0.62 or rest.position.y < 0.32 or rest.contacts < 1 or initial.y-rest.position.y < 0.9:
		fail("actual gravity/contact "+str(rest))
		return
	Input.action_press("rr_probe_forward")
	var max_y: float = rest.position.y
	var min_z: float = rest.position.z
	var ramp_contact := false
	for i in range(145):
		await physics_frame
		var s: Dictionary = entry.probe_state()
		max_y = maxf(max_y,s.position.y)
		min_z = minf(min_z,s.position.z)
		if s.position.z < -3.5 and s.contacts > 0 and s.position.y > 0.55:
			ramp_contact = true
		if ramp_contact and s.position.z < -4.2:
			break
	Input.action_release("rr_probe_forward")
	var before_brake: Dictionary = entry.probe_state()
	Input.action_press("rr_probe_brake")
	await ticks(26)
	Input.action_release("rr_probe_brake")
	var after_brake: Dictionary = entry.probe_state()
	if min_z > -4.0 or max_y < 0.59 or not ramp_contact:
		fail("no native slope climb "+str([min_z,max_y,ramp_contact]))
		return
	if after_brake.linear_velocity.length() >= before_brake.linear_velocity.length() or after_brake.position.y < 0.3:
		fail("brake did not reduce speed "+str([before_brake,after_brake]))
		return
	print("ROBOROLLY_INTEGRATION_PASS ",JSON.stringify({
		"backend":boot.receipt,"initial_y":initial.y,"settled_y":rest.position.y,"settled_contacts":rest.contacts,
		"min_z":min_z,"max_y":max_y,"slope_contact":ramp_contact,
		"before_brake_speed":before_brake.linear_velocity.length(),"after_brake_speed":after_brake.linear_velocity.length(),
		"probe_only":true,"teleport":false,"normal_gameplay_claim":false}))
	boot.queue_free()
	await process_frame
	quit(0)
