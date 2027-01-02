extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned Rapier")
	var room=Room.instantiate();root.add_child(room)
	var robot=Robot.instantiate();robot.transform=room.spawn_transform();room.add_child(robot)
	var challenge=Challenge.new();root.add_child(challenge);challenge.bind(room,robot)
	await ticks(100)
	var escape_turn:=false
	var original:Dictionary={}
	var max_step:=0.0
	var previous:Vector3=robot.chassis.global_position
	for i in 3600:
		var p:Vector3=robot.chassis.global_position
		var status:Dictionary=challenge.status_snapshot()
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var desired:=0.0
		var power:=.30
		var braking:=false
		if status.phase!="FINISHED":
			var target_x:=3.2 if p.z<-3 else 0.0
			var in_catch:bool=p.y<.45 and p.z<-22
			if in_catch or p.z<-28:target_x=8.8
			if p.z<-41.15:escape_turn=true
			desired=atan2(target_x-p.x,6.5)
			if in_catch and p.x<7.7:desired=PI*.5
			if escape_turn:desired=-PI*.5
			if in_catch or p.z<-28:power=.48 if absf(wrapf(desired-yaw,-PI,PI))<.55 else 0.0
			if escape_turn:power=.45 if absf(wrapf(desired-yaw,-PI,PI))<.45 else 0.0
			braking=escape_turn and power==0.0
		else:
			if original.is_empty():original=status.result.duplicate(true)
			desired=atan2(5.5-p.x,6.0)
			power=.39 if absf(wrapf(desired-yaw,-PI,PI))<.7 else 0.0
			braking=power==0.0
			robot.set_slide_intent(p.z<-55 and p.z>-78)
		robot.set_intent(power,clampf(wrapf(desired-yaw,-PI,PI)*1.45,-.8,.8),false,braking)
		await physics_frame
		max_step=maxf(max_step,previous.distance_to(robot.chassis.global_position));previous=robot.chassis.global_position
		status=challenge.status_snapshot()
		if i%240==0:print("TRACE TRAY ",i," ",previous," ",status.hint)
		if status.spillway.phase in ["FINISHED","INVALID"] or status.phase=="INVALID" or previous.y<-10 or absf(previous.x)>17:break
	robot.set_intent(0,0,false,true)
	var result:Dictionary=challenge.status_snapshot()
	print("TRAY ",JSON.stringify({"status":result,"original":original,"max_step":max_step,"hops":robot.hop_count}))
	check(result.phase=="FINISHED" and result.result.get("route")=="CATCH_RECOVERY" and result.result==original,"original missed-jump recovery still independently earned")
	check(result.spillway.phase=="FINISHED" and result.spillway.result.get("route")=="LOWER_TRAY","optional lower tray distinctly earned")
	check(max_step<.5 and result.spillway.result.get("contact_ticks",{}).get("tray",0)>8 and result.spillway.result.get("contact_ticks",{}).get("rail_grind",-1)==0 and robot.hop_count==0,"actual tray support, no invented rail/hop or relocation")
	print("TRAY_RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
