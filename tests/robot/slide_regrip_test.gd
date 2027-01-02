extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func flat()->Node3D:
	var room:=Node3D.new();root.add_child(room)
	var body:=StaticBody3D.new();room.add_child(body);body.position=Vector3(0,-.25,0)
	var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(150,.5,150);col.shape=box;body.add_child(col)
	return room
func facing(r:Node3D)->Vector3:
	var f:Vector3=-r.chassis.global_basis.z;f.y=0
	return f.normalized()
func trial(drive:float,steer:float,brake:bool,slide:=false)->Dictionary:
	var room:=flat();var r=Rolly.instantiate();r.position=Vector3(0,.66,15);room.add_child(r)
	await ticks(90);r.set_intent(drive,0,false,false);await ticks(225)
	var init:Dictionary=r.motion_snapshot();var initial_face:=facing(r);var rid:RID=r.chassis.get_rid()
	r.set_intent(drive,steer,false,false);r.set_slide_intent(slide)
	var max_lag:=0.0;var min_up:=1.0;var support:=0;var slide_ticks:=0;var max_motor:=0.0
	for i in 75:
		await physics_frame
		var s:Dictionary=r.motion_snapshot();var face:=facing(r)
		max_lag=maxf(max_lag,absf(face.signed_angle_to(r.heading,Vector3.UP)))
		min_up=minf(min_up,s.upright);support+=int(s.grounded);slide_ticks+=int(s.slide);max_motor=maxf(max_motor,absf(s.motor))
		if i%15==0:print("TURN ",i," speed ",s.speed," lag ",rad_to_deg(face.signed_angle_to(r.heading,Vector3.UP))," upright ",s.upright)
	var release_face:=facing(r);var side:float=absf(r.chassis.linear_velocity.dot(r.chassis.global_basis.x));var release_speed:float=r.motion_snapshot().speed;var release_head:Vector3=r.heading;var release_pos:Vector3=r.chassis.global_position
	r.set_intent(0 if brake else drive,0,false,brake);r.set_slide_intent(false)
	var first_grip:=0.0;var grip3:=0.0;var grip20:=0.0;var grip60:=0.0;var grip180:=0.0;var recovery_min_up:=1.0;var recovery_support:=0;var release_max:=0.0
	for i in 200:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		if i==0:first_grip=s.tyre_friction
		if i==2:grip3=s.tyre_friction
		if i==19:grip20=s.tyre_friction
		if i==59:grip60=s.tyre_friction
		if i==179:grip180=s.tyre_friction
		recovery_min_up=minf(recovery_min_up,s.upright);recovery_support+=int(s.grounded)
		release_max=maxf(release_max,absf(release_face.signed_angle_to(facing(r),Vector3.UP)))
		if i%20==0:print("RELEASE ",i," speed ",s.speed," drift ",rad_to_deg(release_face.signed_angle_to(facing(r),Vector3.UP))," upright ",s.upright)
	var s:Dictionary=r.motion_snapshot()
	var row={"start_speed":init.speed,"release_speed":release_speed,"side":side,"first_grip":first_grip,"grip3":grip3,"grip20":grip20,"grip60":grip60,"grip180":grip180,"slide_ticks":slide_ticks,"max_motor":max_motor,"turn_deg":rad_to_deg(initial_face.signed_angle_to(release_face,Vector3.UP)),"max_lag_deg":rad_to_deg(max_lag),"release_lead":rad_to_deg(release_face.signed_angle_to(release_head,Vector3.UP)),"release_drift":rad_to_deg(release_max),"turn_support":support,"release_support":recovery_support,"turn_min_up":min_up,"post_min_up":recovery_min_up,"end_speed":s.speed,"travel":str(s.position-release_pos),"same_actor":rid==r.chassis.get_rid()}
	room.queue_free();await ticks(5);return row
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned Rapier")
	var a:=await trial(1.0,1.0,false,true)
	var b:=await trial(1.0,1.0,true,true)
	var left:=await trial(1.0,-1.0,false,true)
	var straight:=await trial(1.0,0.0,false,true)
	var low:=await trial(.28,.65,false,true)
	var ordinary:=await trial(1.0,1.0,false,false)
	print("REGRIP ",JSON.stringify({"neutral":a,"brake":b,"left":left,"straight":straight,"slow":low,"ordinary":ordinary}))
	for row in [a,b,left]:
		check(row.same_actor and row.release_speed>5 and row.slide_ticks==75 and row.turn_support==75 and row.release_support==200 and absf(row.turn_deg)>40,"real fast supported curved slide remains intact")
	check(straight.turn_support==75 and straight.release_support==200 and straight.slide_ticks==75 and straight.post_min_up>.9,"straight slide release remains upright")
	check(low.start_speed<4 and low.turn_support==75 and low.release_support==200 and low.post_min_up>.75,"low speed supported release remains upright")
	check(ordinary.post_min_up>.85 and ordinary.slide_ticks==0 and ordinary.end_speed>7.5,"ordinary sprint remains stable")
	if "--stock" in OS.get_cmdline_user_args():
		check(a.post_min_up<.5,"stock neutral hard regrip near collapse")
	else:
		check(a.post_min_up>.75 and left.post_min_up>.75 and a.end_speed>5 and left.end_speed>5,"both fast curved releases remain upright and moving")
		check(b.post_min_up>.75 and b.end_speed<1.5,"braking remains authoritative and controlled through regrip")
		check(a.grip180>.91 and b.grip180>.91 and left.grip180>.91 and straight.grip3>.91 and low.grip3>.91,"full rolling grip returns, uncomplicated release immediate")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
