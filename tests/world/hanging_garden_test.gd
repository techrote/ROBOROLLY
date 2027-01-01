extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Canopy=preload("res://world/hanging_garden.gd")
var pass_count:=0
var fail_count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print("GARDEN ","PASS " if ok else "FAIL ",label);pass_count+=int(ok);fail_count+=int(not ok)
func ticks(n:int)->void:
	for i in n:await physics_frame
func traverse(route:String)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var robot=Robot.instantiate();robot.transform=Transform3D(Basis.IDENTITY,Canopy.ENTRY);room.add_child(robot)
	room.bind_actor(robot.chassis)
	var markers:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_p:Vector3):markers.append(id))
	await ticks(90)
	var launch:=false;var jumped:=false;var air_trim_ticks:=0;var hop_trim_ticks:=0;var first_landing:=false;var bank_ticks:=0;var receive_ticks:=0;var catch_ticks:=0;var end_ticks:=0
	var prior:Vector3=robot.chassis.global_position
	var max_step:=0.0;var minimum:=100.0;var peak:=0.0;var landing_x:=0.0;var was_air:=false;var ends:=0
	var release_position:=Vector3.ZERO;var release_speed:=0.0
	for i in 1400:
		var s:Dictionary=robot.motion_snapshot();var p:Vector3=s.position
		var target:=3.4
		if route=="bank":target=-3.6 if p.z>-94 else (-5.2 if p.z>-110 else -3.5)
		elif route=="hop":
			if p.z<-100:target=4.35
		elif route=="miss" and p.z<-99.4:
			target=8.8 if p.z>-116 else 6.0
		# Native actor starts once at physical approach and never gets a warp.
		var desired:=atan2(target-p.x,5.8)
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var steer:=clampf(wrapf(desired-yaw,-PI,PI)*1.5,-.7,.7)
		var drive:=.63 if route=="hop" else .43
		var charge:=route=="hop" and p.z<-94.0 and not launch
		if charge and p.z<-98.3:
			launch=true;charge=false;release_position=p;release_speed=s.speed
		if route=="hop" and launch and robot.hop_count>0 and not s.grounded and s.position.z>-102.6:
			steer=clampf((4.4-p.x)*1.4,-.8,.8)
		robot.set_intent(drive,steer,charge,false)
		await physics_frame
		s=robot.motion_snapshot()
		jumped=jumped or robot.hop_count>0
		air_trim_ticks+=int(s.air_trim.length()>.01)
		if jumped and not first_landing and not s.grounded and s.air_trim.length()>.01:hop_trim_ticks+=1
		if jumped and not first_landing and was_air and s.grounded:
			landing_x=s.position.x;first_landing=true
		was_air=not s.grounded
		max_step=maxf(max_step,prior.distance_to(s.position));prior=s.position
		minimum=minf(minimum,s.position.y);peak=maxf(peak,s.speed)
		for body in robot.wheel.get_colliding_bodies():
			if str(body.name).begins_with("CanopyBank"):bank_ticks+=1
			if str(body.name) in ["CanopyReceiver","CanopyReceiverRunout"]:receive_ticks+=1
			if str(body.name)=="CanopyCatch":catch_ticks+=1
			if str(body.name)=="CanopyEnd":end_ticks+=1
		ends=i
		if i%120==0:print("TRACE ",route," ",i," ",s.position," ",s.speed," ",s.charge," ",robot.hop_count)
		if "canopy_exit" in markers or s.position.y<-13 or absf(s.position.x)>15:break
	var out={"route":route,"markers":markers.duplicate(),"hop":robot.hop_count,"bank":bank_ticks,"receiver":receive_ticks,"catch":catch_ticks,"end_support":end_ticks,"trim_ticks":air_trim_ticks,"hop_trim_ticks":hop_trim_ticks,"max_step":max_step,"min_y":minimum,"peak":peak,"landing_x":landing_x,"release":str(release_position),"release_speed":release_speed,"end":str(prior),"ticks":ends}
	room.queue_free();await ticks(5);return out
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","native backend")
	var bank:=await traverse("bank");var hop:=await traverse("hop");var miss:=await traverse("miss")
	print("GARDEN RECEIPT ",JSON.stringify([bank,hop,miss]))
	check("canopy_entry" in bank.markers and "canopy_bank" in bank.markers and "canopy_exit" in bank.markers and bank.bank>40 and bank.hop==0 and bank.end_support>20,"continuous broad bank bypass")
	check("canopy_takeoff" in hop.markers and "canopy_receiver" in hop.markers and "canopy_exit" in hop.markers and hop.hop==1 and hop.hop_trim_ticks>5 and hop.receiver>30 and hop.catch==0,"real gap hop with air trim and offset receiver support")
	check("canopy_catch" in miss.markers and "canopy_exit" in miss.markers and miss.hop==0 and miss.catch>30 and miss.receiver==0 and not "canopy_receiver" in miss.markers,"unlaunched fall recovered on physical lower terrace")
	for r in [bank,hop,miss]:check(r.max_step<.5 and r.min_y>-10 and r.end_support>20 and "canopy_rejoin" in r.markers and r.markers.find("canopy_rejoin")<r.markers.find("canopy_exit"),"continuous physical exit "+r.route)
	print("GARDEN RESULT ",pass_count,"/",pass_count+fail_count);quit(1 if fail_count else 0)

