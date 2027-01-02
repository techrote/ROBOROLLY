extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func trial(degrees:float,brake:bool)->Dictionary:
	var room:=Node3D.new();root.add_child(room)
	var grade:=StaticBody3D.new();room.add_child(grade)
	grade.rotation.x=-deg_to_rad(degrees)
	var shape:=BoxShape3D.new();shape.size=Vector3(25,.6,110)
	var col:=CollisionShape3D.new();col.shape=shape;grade.add_child(col)
	var r=Robot.instantiate();r.position=grade.to_global(Vector3(0,.98,18));room.add_child(r)
	await ticks(60)
	r.set_intent(1,0,false,false);await ticks(120)
	var before:Dictionary=r.motion_snapshot()
	r.set_intent(0,0,false,brake)
	await ticks(120)
	var held_start:Vector3=r.chassis.global_position;var max_speed:=0.0;var ground:=0;var up:=1.0
	for i in 180:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		max_speed=maxf(max_speed,s.speed);ground+=int(s.grounded);up=minf(up,s.upright)
	var after:Dictionary=r.motion_snapshot()
	var drift:Vector3=after.position-held_start
	var result={"grade":degrees,"brake":brake,"before":before.speed,"after":after.speed,"hold_drift":drift.length(),"hold_z":drift.z,"hold_max":max_speed,"ground":ground,"up":up,"end":str(after.position)}
	if brake:
		r.set_intent(1,0,false,false);await ticks(2)
		var released:Dictionary=r.motion_snapshot()
		result["released_motor"]=released.motor
		result["released_brake"]=released.brake
		var start:Vector3=released.position
		await ticks(90)
		result["released_progress"]=start.z-r.chassis.global_position.z
		result["released_hops"]=r.hop_count
	room.queue_free();await ticks(3);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var down:=await trial(18,true);var up:=await trial(-18,true);var flat:=await trial(0,true);var unbraked:=await trial(18,false)
	print("GRADE_BRAKE ",JSON.stringify({"down":down,"up":up,"flat":flat,"unbraked":unbraked}))
	if "--stock" in OS.get_cmdline_user_args():
		check(down.hold_drift>5 and up.hold_drift>5 and down.after>1.5 and up.after>1.5,"stock long held brake continues rolling on actual support")
	else:
		check(down.hold_drift<.5 and up.hold_drift<.5 and down.after<.4 and up.after<.4 and down.ground==180 and up.ground==180 and down.up>.85 and up.up>.85,"actual supported slopes held nearly stationary, upright")
		check(down.released_progress>.5 and up.released_progress>.3 and not down.released_brake and not up.released_brake and down.released_motor<0 and up.released_motor<0 and down.released_hops==0 and up.released_hops==0,"actual released brake restores drive immediately")
	check(flat.hold_drift<.4 and flat.after<.1 and flat.ground==180,"ordinary flat brake unchanged")
	check(unbraked.hold_drift>35 and unbraked.after>10,"unbraked slope remains freely rolling")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
