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
	var release_face:=facing(r);var release_head:Vector3=r.heading;var release_pos:Vector3=r.chassis.global_position
	r.set_intent(0 if brake else drive,0,false,brake);r.set_slide_intent(false)
	var recovery_min_up:=1.0;var recovery_support:=0;var release_max:=0.0
	for i in 100:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		recovery_min_up=minf(recovery_min_up,s.upright);recovery_support+=int(s.grounded)
		release_max=maxf(release_max,absf(release_face.signed_angle_to(facing(r),Vector3.UP)))
		if i%20==0:print("RELEASE ",i," speed ",s.speed," drift ",rad_to_deg(release_face.signed_angle_to(facing(r),Vector3.UP))," upright ",s.upright)
	var s:Dictionary=r.motion_snapshot()
	var row={"start_speed":init.speed,"slide_ticks":slide_ticks,"max_motor":max_motor,"turn_deg":rad_to_deg(initial_face.signed_angle_to(release_face,Vector3.UP)),"max_lag_deg":rad_to_deg(max_lag),"release_lead":rad_to_deg(release_face.signed_angle_to(release_head,Vector3.UP)),"release_drift":rad_to_deg(release_max),"turn_support":support,"release_support":recovery_support,"turn_min_up":min_up,"post_min_up":recovery_min_up,"end_speed":s.speed,"travel":str(s.position-release_pos),"same_actor":rid==r.chassis.get_rid()}
	room.queue_free();await ticks(5);return row
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned Rapier")
	var a:=await trial(1.0,1.0,false)
	var b:=await trial(1.0,1.0,true)
	var left:=await trial(1.0,-1.0,false)
	var low:=await trial(.28,.65,false)
	var slide:=await trial(1.0,1.0,false,true)
	print("STEER_LEAD ",JSON.stringify({"release":a,"brake":b,"left":left,"slow":low,"slide":slide}))
	for row in [a,b,left]:
		check(row.same_actor and row.start_speed>7 and row.turn_support==75 and row.release_support==100 and row.max_motor<=42.00001,"same native high-speed supported ordinary actor/motor")
	check(low.start_speed<4 and low.turn_support==75 and absf(low.turn_deg)>40 and low.turn_min_up>.8,"low-speed ordinary turn remains responsive")
	check(slide.slide_ticks>60 and slide.same_actor and slide.turn_support==75 and absf(slide.turn_deg)>40,"opt-in native slide remains distinct and steering responsive")
	if "--stock" in OS.get_cmdline_user_args():
		check(a.turn_min_up<.7 and a.post_min_up<.5 and b.post_min_up<.5 and b.release_drift>25,"stock fast turn and neutral/brake release near side collapse")
	else:
		check(a.turn_min_up>.9 and a.post_min_up>.85 and a.release_drift<15 and a.end_speed>7.5 and absf(a.turn_deg)>25,"full normal-roll arc stable and substantial momentum after release")
		check(b.turn_min_up>.9 and b.post_min_up>.78 and b.release_drift<10 and b.end_speed<1.0,"same arc stable under ordinary brake release, native momentum decays")
		check(left.turn_deg>25 and left.turn_min_up>.85 and left.post_min_up>.8 and left.release_drift<16 and left.end_speed>7.5,"mirrored ordinary fast arc stable")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)

