extends Node3D
## Admission stays fail-closed; ordinary startup now composes the actual room.
const Contract=preload("res://core/backend_contract.gd")
const Entry=preload("res://core/play_room.gd")
var receipt:Dictionary={}
var admitted:=false
var entry:Node3D
func _ready()->void:
	receipt=Contract.inspect()
	admitted=bool(receipt.admitted)
	if admitted:
		entry=Entry.new()
		entry.name="PlayableRoom"
		add_child(entry)
		if not entry.ready_ok:
			remove_child(entry);entry.queue_free();entry=null
			admitted=false
	if not admitted:
		var overlay:=CanvasLayer.new();add_child(overlay)
		var status:=Label.new();status.position=Vector2(24,20)
		status.add_theme_font_size_override("font_size",20)
		overlay.add_child(status)
		status.text="ROBOROLLY - native entry refused\nExpected pinned Godot 4.8, Rapier3D, 60 Hz and Forward+ Vulkan.\nActive: %s | %s | %s" % [receipt.active_server_class,receipt.actual_method,receipt.actual_driver]
		push_warning("ROBOROLLY: entry not admitted; no playable physics scene")
	receipt["entry_spawned"]=is_instance_valid(entry)
	receipt["qualification"]="refused" if not admitted else ("headless_cpu_only" if receipt.headless else "vulkan_detected_no_frame_qualified")
	print("ROBOROLLY_BOOT ",JSON.stringify(receipt))

