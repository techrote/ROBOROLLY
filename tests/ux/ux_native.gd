extends SceneTree
const Camera=preload("res://camera/rolly_camera.gd")
const Controls=preload("res://input/rolly_input.gd")
const Hud=preload("res://ui/room_hud.gd")
const Robot=preload("res://robot/rolly.tscn")
const Room=preload("res://world/greenhouse_room.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
var passed:=0
var failed:=0
func check(value:bool,label:String)->void:
	print("UX ", "PASS" if value else "FAIL", " ", label)
	if value:passed+=1
	else:failed+=1
func ticks(n:int)->void:
	for i in n:await physics_frame
func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code;e.pressed=pressed
	Input.parse_input_event(e)
func _initialize()->void:call_deferred("run")
func run()->void:
	var world=Room.instantiate()
	root.add_child(world)
	var robot=Robot.instantiate()
	robot.transform=world.spawn_transform();root.add_child(robot)
	var challenge=Challenge.new();root.add_child(challenge);challenge.bind(world,robot)
	var camera=Camera.new();root.add_child(camera);camera.bind(robot)
	var ctl=Controls.new();root.add_child(ctl);ctl.bind(robot,camera,challenge)
	var hud=Hud.new();root.add_child(hud);hud.bind(robot,challenge)
	await ticks(30)
	var initial:Vector3=robot.chassis.global_position
	key(KEY_W,true)
	await ticks(110)
	key(KEY_W,false)
	await ticks(5)
	var displacement:Vector3=robot.chassis.global_position-initial
	check(displacement.z<-.8 and robot.drive_intent==0.0,"actual W travel/released: "+str(displacement))
	check(absf(camera.global_basis.x.dot(Vector3.UP))<.001 and camera.global_transform.is_finite(),"upright finite chase")
	check(challenge.status_snapshot().phase=="RUNNING" and hud.display_snapshot().headline.begins_with("RUNNING"),"ordinary actual arrival updates HUD")
	var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_RIGHT;mouse.pressed=true
	Input.parse_input_event(mouse)
	var motion:=InputEventMouseMotion.new();motion.relative=Vector2(200,0)
	Input.parse_input_event(motion)
	await ticks(2)
	var yaw:float=camera.yaw
	check(absf(yaw)>1.0 and camera.global_transform.is_finite(),"RMB orbit")
	key(KEY_W,true)
	await ticks(2)
	check(absf(robot.steer_intent)>.8 and absf(robot.drive_intent)<.8,"camera relative demand bends toward orbit")
	key(KEY_W,false)
	key(KEY_SPACE,true)
	await ticks(30)
	var charge:float=robot.charge
	var hops:int=robot.hop_count
	ctl.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await ticks(5)
	check(charge>.02 and robot.charge==0 and robot.hop_count==hops and not robot.jump_intent,"focus loss cancels held hop")
	var pad:=InputEventJoypadButton.new();pad.device=0;pad.button_index=JOY_BUTTON_B;pad.pressed=true
	Input.parse_input_event(pad)
	await ticks(2)
	check(robot.brake_intent,"pad brake held")
	pad=InputEventJoypadButton.new();pad.device=0;pad.button_index=JOY_BUTTON_B;pad.pressed=false
	Input.parse_input_event(pad)
	await ticks(2)
	check(not robot.brake_intent,"pad brake released")
	key(KEY_F,true);await ticks(2);key(KEY_F,false)
	check(camera.forward_flat().dot(robot.heading)>.998,"F recenters")
	key(KEY_R,true);await ticks(3);key(KEY_R,false)
	check(challenge.status_snapshot().phase=="RESTART_PENDING" and not robot.jump_intent and robot.drive_intent==0.0,"R requests genuine retry, clears controls")
	print("UX RESULT ",passed,"/",passed+failed)
	quit(1 if failed else 0)

