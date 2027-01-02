extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func trial(initial:float,after:float,braking:bool,degree:float,slide:=false)->Dictionary:
	var room:=Node3D.new();root.add_child(room)
	var floor:=StaticBody3D.new();room.add_child(floor);floor.rotation.x=-deg_to_rad(degree)
	var box:=BoxShape3D.new();box.size=Vector3(60,.6,150)
	var col:=CollisionShape3D.new();col.shape=box;floor.add_child(col)
	var r=Robot.instantiate();r.position=floor.to_global(Vector3(0,.98,20 if initial>0 else -20));room.add_child(r)
	await ticks(90);r.set_intent(initial,0,false,false);await ticks(260)
	var before:Dictionary=r.motion_snapshot();r.set_intent(after,0,false,braking);r.set_slide_intent(slide)
	var ground:=0;var min_up:=1.0;var first_reverse:=-1;var reversed_ticks:=0;var furthest:=0.0
	for i in 180:
		await physics_frame
		var s:Dictionary=r.motion_snapshot();ground+=int(s.grounded);min_up=minf(min_up,s.upright)
		var along:float=s.velocity.dot(s.heading)*signf(initial)
		var distance:float=(s.position-before.position).dot(s.heading)*signf(initial)
		furthest=maxf(furthest,distance)
		if along<-.25:
			reversed_ticks+=1
			if first_reverse<0:first_reverse=i
	var end:Dictionary=r.motion_snapshot()
	var row={"before":before.speed,"before_along":before.velocity.dot(before.heading)*signf(initial),"after":end.speed,"after_along":end.velocity.dot(end.heading)*signf(initial),"ground":ground,"upright":min_up,"first_reverse":first_reverse,"reverse_ticks":reversed_ticks,"furthest":furthest,"hop":r.hop_count}
	room.queue_free();await ticks(4);return row
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned backend")
	var f:=await trial(1,-1,false,0);var r:=await trial(-1,1,false,0);var b:=await trial(1,0,true,0);var same:=await trial(1,1,false,0);var down:=await trial(1,-1,false,18);var db:=await trial(1,0,true,18);var partial:=await trial(1,-.5,false,0);var slide:=await trial(1,-1,false,0,true)
	print("REVERSE ",JSON.stringify({"flat_forward_reverse":f,"flat_reverse_forward":r,"flat_brake":b,"flat_forward":same,"down_forward_reverse":down,"down_brake":db,"partial":partial,"held_slide":slide}))
	check(f.before>8 and r.before>4 and down.before>11 and f.ground==180 and r.ground==180 and down.ground==180,"actual moving native ordinary support in all deliberate opposition samples")
	if "--stock" in OS.get_cmdline_user_args():
		check(f.first_reverse>140 and f.furthest>9 and r.first_reverse>90 and down.after_along>6 and down.furthest>25,"stock deliberate opposite input takes long or continues downhill")
	else:
		check(f.first_reverse<115 and f.furthest<6 and r.first_reverse<85 and r.furthest<3 and f.upright>.8 and r.upright>.9,"actual flat reversal both directions improves with stable native support")
		check(down.after_along<2 and down.furthest<16 and down.upright>.8 and down.first_reverse==-1,"actual steep downhill opposing input slows substantially, not claimed to reverse uphill")
	check(b.after<.3 and db.after<.3 and same.after>8,"ordinary dedicated brake and forward speed retained")
	check(partial.ground==180 and slide.ground==180 and partial.hop==0 and slide.hop==0,"partial reversal and held slide remain actual supported controls")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
