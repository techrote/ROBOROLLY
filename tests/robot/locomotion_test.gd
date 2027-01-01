extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n: await physics_frame
func floor_segment(room:Node3D,a:Vector3,b:Vector3,width:float)->StaticBody3D:
	var along:Vector3=(b-a).normalized()
	var cross:Vector3=Vector3.UP.cross(along).normalized()
	var normal:Vector3=along.cross(cross).normalized()
	var body:=StaticBody3D.new()
	room.add_child(body)
	body.transform=Transform3D(Basis(cross,normal,along),(a+b)*.5-normal*.2)
	body.collision_layer=1
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(width,.4,a.distance_to(b)+.04)
	col.shape=box
	body.add_child(col)
	return body
func make_rolly(room:Node3D,pose:Vector3)->Node3D:
	var r=Rolly.instantiate()
	r.position=pose
	room.add_child(r)
	return r
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned native backend")
	var room:=Node3D.new()
	root.add_child(room)
	floor_segment(room,Vector3(0,0,18),Vector3(0,0,-25),35)
	var r=make_rolly(room,Vector3(0,.66,8))
	await ticks(120)
	check(is_instance_valid(r.chassis) and is_instance_valid(r.wheel) and is_instance_valid(r.axle) and r.grounded,"actual native wheel/chassis hinge and contact")
	var initial:Vector3=r.chassis.global_position
	r.set_intent(1,0,false,false)
	var contact:=0
	var peak:=0.0
	var min_up:=1.0
	for i in 150:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		contact+=int(s.grounded);peak=maxf(peak,s.speed);min_up=minf(min_up,s.upright)
	var straight:Vector3=r.chassis.global_position-initial
	check(straight.z<-3 and peak>3 and contact>130 and min_up>.70,"brisk native flat rolling with support")
	var arc_start:Vector3=r.chassis.global_position
	r.set_intent(.75,.65,false,false)
	var curve_up:=1.0
	for i in 65:
		await physics_frame
		curve_up=minf(curve_up,r.motion_snapshot().upright)
	var arc:Vector3=r.chassis.global_position-arc_start
	check(arc.x>.5 and arc.length()>1 and curve_up>.65,"actual curved rolling, no snap")
	var moving:float=r.motion_snapshot().speed
	r.set_intent(0,0,false,true)
	await ticks(100)
	var stopped:float=r.motion_snapshot().speed
	check(stopped<moving*.35 and stopped<.75,"native brake reduces momentum")
	r.set_intent(.35,0,true,false)
	await ticks(35)
	var charge:float=r.charge
	var hop_start:float=r.chassis.global_position.y
	var hop_at:Vector3=r.chassis.global_position
	r.set_intent(.35,0,false,false)
	var air:=0
	var apex:=hop_start
	var landing:=false
	var forward:Vector3=r.heading
	for i in 105:
		await physics_frame
		air+=int(not r.grounded);apex=maxf(apex,r.chassis.global_position.y)
		landing=landing or r.landed
	var hop_progress:float=(r.chassis.global_position-hop_at).dot(forward)
	check(charge>.65 and r.hop_count==1 and apex-hop_start>.30 and air>5 and landing and hop_progress>.6,"charge release gives actual forward arc and landing")
	# An invalid intent is safely neutral; no force injection at interface.
	r.set_intent(NAN,INF,false,false)
	check(r.drive_intent==0 and r.steer_intent==0,"nonfinite input neutral")
	r.set_intent(0,0,true,true)
	await ticks(30)
	r.set_intent(0,0,false,true)
	await ticks(2)
	check(r.hop_count==1 and r.charge==0,"braked hop refused")
	print("FLAT ",JSON.stringify({"distance":str(straight),"peak":peak,"contact_ticks":contact,"upright":min_up,"arc":str(arc),"curve_upright":curve_up,"brake_before":moving,"brake_after":stopped,"charge":charge,"height":apex-hop_start,"air_ticks":air,"forward":hop_progress}))
	room.queue_free();await ticks(3)
	room=Node3D.new();root.add_child(room)
	floor_segment(room,Vector3(0,0,7),Vector3(0,0,0),8)
	floor_segment(room,Vector3(0,0,0),Vector3(0,1.4,-7),8)
	floor_segment(room,Vector3(0,1.4,-7),Vector3(0,1.4,-15),8)
	r=make_rolly(room,Vector3(0,.66,3))
	await ticks(90)
	r.set_intent(.7,0,false,false)
	var grade_contacts:=0
	var max_y:=0.0
	for i in 300:
		await physics_frame
		max_y=maxf(max_y,r.chassis.global_position.y)
		if r.grounded and r.support_normal.y<.995:grade_contacts+=1
		if r.chassis.global_position.z<-8:break
	check(r.chassis.global_position.z<-7 and max_y>1.7 and grade_contacts>10 and r.motion_snapshot().upright>.60,"real grade and crest, no programmed path")
	print("GRADE ",JSON.stringify({"position":str(r.chassis.global_position),"max_y":max_y,"grade_contacts":grade_contacts,"upright":r.motion_snapshot().upright}))
	print("RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
