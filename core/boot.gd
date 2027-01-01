extends Control
## Initial source seed; production playable mode is owned by Integration.
func _ready() -> void:
	var active := PhysicsServer3D.get_class()
	var verified := active.to_lower().contains("rapier")
	$Center/Status.text = "ROBOROLLY\n" + ("Rapier3D backend active" if verified else "Rapier3D not verified: install the pinned compatible extension") + "\n" + "Backend: " + active + "\n" + "Vulkan Forward+ intended; actual renderer qualification is pending.\nInitial development seed."
	print("ROBOROLLY_BOOT ", JSON.stringify({"physics_backend": active, "rapier_detected": verified, "configured_renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method"), "playable": false}))
