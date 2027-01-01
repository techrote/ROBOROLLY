extends Node3D
## Boot owns admission only. Production Robot/World/UX will replace the integration pad
## at the lane seam, not copy its temporary probe controller.
const Contract = preload("res://core/backend_contract.gd")
const Entry = preload("res://core/integration_pad.gd")
var receipt: Dictionary = {}
var admitted := false
var entry: Node3D

func _ready() -> void:
	receipt = Contract.inspect()
	admitted = bool(receipt.admitted)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var status := Label.new()
	status.position = Vector2(24, 20)
	status.add_theme_font_size_override("font_size", 20)
	overlay.add_child(status)
	if not admitted:
		status.text = "ROBOROLLY — native entry refused\nExpected pinned Godot 4.8, Rapier3D, 60 Hz and Forward+ Vulkan.\nActive: %s | %s | %s" % [receipt.active_server_class, receipt.actual_method, receipt.actual_driver]
		push_warning("ROBOROLLY: backend or renderer not admitted; no physics scene spawned")
	else:
		entry = Entry.new()
		entry.name = "IntegrationPad"
		add_child(entry)
		status.text = "ROBOROLLY · Integration pad (temporary test proxy)\nWASD move the physical ball · Space brake\n%s" % ("Headless: GPU not qualified" if receipt.headless else "Vulkan Forward+ active")
	receipt["entry_spawned"] = is_instance_valid(entry)
	receipt["qualification"] = "refused" if not admitted else ("headless_cpu_only" if receipt.headless else "vulkan_detected_no_frame_qualified")
	print("ROBOROLLY_BOOT ", JSON.stringify(receipt))

