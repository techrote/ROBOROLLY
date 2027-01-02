extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Rolly=preload("res://robot/rolly.tscn")
var checks:=0
var fails:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func play(right:bool,hop:bool)->Dictionary:
	var room=Room.instantiate()
	root.add_child(room)
	var robot=Rolly.instantiate()
	robot.transform=room.spawn_transform()
	room.add_child(robot)
	room.bind_actor(robot.chassis)
	var markers:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_p:Vector3):markers.append(id))
	await ticks(100)
	var peak:=0.0
	var lowest:=100.0
	var max_y:=0.0
	var bank_contact:=0
	var receiver_contact:=0
	var catch_contact:=0
	var airborne:=0
	var charged:=false
	var released:=false
	var escape_turn:=false
	var longest:=0
	for i in 2200:
		var s:Dictionary=robot.motion_snapshot()
		var pos:Vector3=s.position
		var target_x:=0.0
		if pos.z<-3:
			target_x=3.2 if right else -3.2
			if not right and pos.z<-15 and pos.z>-30:target_x=-3.8
		var in_catch:bool=right and not hop and pos.y<.45 and pos.z<-22
		if in_catch or (right and not hop and pos.z<-28):target_x=8.8
		if right and not hop and pos.z<-41.15:escape_turn=true
		var desired:=atan2(target_x-pos.x,6.5)
		if in_catch and pos.x<7.7:desired=PI*.5
		if escape_turn:desired=-PI*.5
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var steering:=clampf(wrapf(desired-yaw,-PI,PI)*1.45,-.8,.8)
		var drive:=.6 if not right else (.75 if hop else .30)
		if in_catch or (right and not hop and pos.z<-28):
			drive=.48 if absf(wrapf(desired-yaw,-PI,PI))<.55 else 0.0
		if escape_turn:drive=.45 if absf(wrapf(desired-yaw,-PI,PI))<.45 else 0.0
		var jump:=false
		if right and hop and pos.z<-17.0 and pos.z>-21.55 and not released:
			jump=true;charged=true
		elif charged and not released:
			released=true
		robot.set_intent(drive,steering,jump,escape_turn and drive==0.0)
		await physics_frame
		s=robot.motion_snapshot()
		peak=maxf(peak,s.speed);lowest=minf(lowest,s.position.y);max_y=maxf(max_y,s.position.y)
		airborne+=int(not s.grounded)
		for body in robot.wheel.get_colliding_bodies():
			if str(body.name).begins_with("Gutter"):bank_contact+=1
			if str(body.name).begins_with("Receiver"):receiver_contact+=1
			if str(body.name).begins_with("Catch"):catch_contact+=1
		if i%120==0:print("TRACE ",right," ",hop," ",i," ",s.position," speed ",s.speed," charge ",s.charge," hops ",s.hop_count)
		longest=i
		if "finish" in markers:break
		if s.position.y < -7 or absf(s.position.x)>20:break
	var result:Dictionary={"right":right,"hop":hop,"markers":markers.duplicate(),"hops":robot.hop_count,"peak":peak,"low":lowest,"max_y":max_y,"bank_contact":bank_contact,"receiver_contact":receiver_contact,"catch_contact":catch_contact,"air_ticks":airborne,"position":str(robot.chassis.global_position),"ticks":longest}
	robot.queue_free();room.queue_free();await ticks(3)
	return result
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual native Rapier")
	var left:=await play(false,false)
	var right:=await play(true,true)
	var missed:=await play(true,false)
	print("GREENHOUSE ",JSON.stringify([left,right,missed]))
	check("arrival" in left.markers and "crest" in left.markers and "gutter" in left.markers and "finish" in left.markers and left.bank_contact>40,"actual native continuous curved gutter to physical finish")
	check("arrival" in right.markers and "crest" in right.markers and "launch" in right.markers and "receive" in right.markers and "finish" in right.markers and right.hops==1 and right.receiver_contact>10,"actual charged hop over gap and receiving route to same finish")
	check(missed.hops==0 and missed.catch_contact>10 and "catch_escape" in missed.markers and "finish" in missed.markers,"missed launch physically recovers through lower catch and outboard ramp to same finish")
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
