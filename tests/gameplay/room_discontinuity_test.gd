extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Rolly=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
func _initialize()->void: run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func run()->void:
	if not PhysicsServer3D.get_class().to_lower().contains("rapier"):quit(2);return
	var room=Room.instantiate();root.add_child(room)
	var robot=Rolly.instantiate();robot.transform=room.spawn_transform();room.add_child(robot)
	var challenge=Challenge.new();root.add_child(challenge);challenge.bind(room,robot)
	await ticks(100)
	robot.set_intent(.6,0,false,false)
	for i in 300:
		await physics_frame
		if challenge.status_snapshot().phase=="RUNNING":break
	var started:Dictionary=challenge.status_snapshot()
	# Explicit test-only invalid discontinuity. This is not a legitimate
	# finish, and no game code contains or calls this pose override.
	robot.clear_intent()
	var shift:=Vector3(0,0,-44)
	robot.chassis.global_position+=shift
	robot.wheel.global_position+=shift
	await ticks(4)
	var invalid:Dictionary=challenge.status_snapshot()
	var ok:bool=started.phase=="RUNNING" and invalid.phase=="INVALID" and invalid.result.is_empty() and invalid.best_ticks.is_empty()
	print("DISCONTINUITY ",JSON.stringify({"started":started,"invalid":invalid,"pass":ok}))
	quit(0 if ok else 1)
