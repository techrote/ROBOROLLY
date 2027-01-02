extends RefCounted
## Runtime policy: configuration alone never admits playable physics.
const PINNED_ENGINE_HASH := "6b1d9928d"
const SERVER_CLASS := "RapierPhysicsServer3D"

static func inspect() -> Dictionary:
	var v := Engine.get_version_info()
	var server := str(PhysicsServer3D.get_class())
	var registered := ClassDB.class_exists(SERVER_CLASS)
	var configured := str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))
	var tick_rate := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	var engine_hash := str(v.get("hash", ""))
	var engine_ok := int(v.get("major", 0)) == 4 and int(v.get("minor", 0)) == 8 and str(v.get("status", "")) == "stable" and engine_hash.begins_with(PINNED_ENGINE_HASH)
	var headless := DisplayServer.get_name().to_lower() == "headless"
	var method := str(RenderingServer.get_current_rendering_method())
	var driver := str(RenderingServer.get_current_rendering_driver_name())
	var graphical_vulkan := not headless and method == "forward_plus" and driver.to_lower() == "vulkan"
	var render_config := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	var backend_ok := server == SERVER_CLASS and registered and configured == "Rapier3D"
	var permitted := engine_ok and backend_ok and tick_rate == 60 and render_config == "forward_plus" and (headless or graphical_vulkan)
	return {
		"contract_version": 1, "engine": str(v.get("string", "")), "engine_hash": engine_hash,
		"engine_ok": engine_ok, "configured_backend": configured, "active_server_class": server,
		"extension_class_registered": registered, "verified_rapier": backend_ok,
		"ticks_per_second": tick_rate, "configured_renderer": render_config, "actual_method": method,
		"actual_driver": driver, "headless": headless, "graphical_vulkan": graphical_vulkan,
		"admitted": permitted
	}
