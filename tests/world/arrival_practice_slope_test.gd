extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func traverse()->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.position=Vector3(0,.66,6);room.add_child(r);room.bind_actor(r.chassis)
	var crosses:Array[String]=[];room.marker_crossed.connect(func(id:String,_pos:Vector3):crosses.append(id))
	await ticks(90)
	r.set_intent(-.85,0,false,false)
	var climb_ticks:=0;var peak:=0.0;var count:=0;var min_up:=1.0;var turned:=false
	var return_ticks:=0;var contacts:=0;var arrival:=0;var fell:=false;var stages:Dictionary={}
	for i in 850:
		await physics_frame
		var s:Dictionary=r.motion_snapshot();var pos:Vector3=s.position;peak=maxf(peak,pos.y);min_up=minf(min_up,s.upright)
		if pos.y<-5:fell=true;break
		var actual:=false
		for body in r.wheel.get_colliding_bodies():
			if not is_instance_valid(body) or not s.grounded:continue
			var id:=str(body.name)
			if id.begins_with("ArrivalPractice"):actual=true;stages[id]=int(stages.get(id,0))+1
		if actual:
			if turned:return_ticks+=1
			else:climb_ticks+=1
		if not turned and pos.z>22 and s.grounded:
			turned=true;r.set_intent(.65,0,false,false)
		if turned and "arrival" in crosses and pos.z<2.9 and s.grounded:
			arrival+=1;break
		count=i
	var result={"climb_ticks":climb_ticks,"return_ticks":return_ticks,"peak_y":peak,"up":min_up,"turned":turned,"arrival":arrival,"markers":crosses,"fell":fell,"ticks":count,"end":str(r.chassis.global_position),"stages":stages,"hop":r.hop_count}
	room.queue_free();await ticks(4);return result
func ordinary()->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.position=Vector3(0,.66,6);room.add_child(r);room.bind_actor(r.chassis)
	var crosses:Array[String]=[];room.marker_crossed.connect(func(id:String,_pos:Vector3):crosses.append(id))
	await ticks(90);r.set_intent(.65,0,false,false)
	var count:=0;var contact:=0
	for i in 180:
		await physics_frame
		count=i;contact+=int(r.grounded)
		if "arrival" in crosses and r.chassis.global_position.z<2.9:break
	var result={"markers":crosses,"ticks":count,"contact":contact,"end":str(r.chassis.global_position),"speed":r.motion_snapshot().speed}
	room.queue_free();await ticks(4);return result
func geometry()->Dictionary:
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var old:Array=[];var marks:Array=[];var added:Array=[]
	for key in room.surfaces:
		var body:StaticBody3D=room.surfaces[key];var cols:Array=[]
		for child in body.get_children():
			if child is CollisionShape3D:
				var shape:Shape3D=child.shape
				cols.append([str(child.transform),str(shape.size) if shape is BoxShape3D else str(shape.points)])
		if str(key).begins_with("ArrivalPractice"):added.append([str(key),str(body.transform),cols])
		else:old.append([str(key),str(body.transform),cols])
	for key in room.marker_positions():marks.append([str(key),str(room.marker_positions()[key])])
	var result={"old_hash":JSON.stringify([old,marks]).sha256_text(),"old_surfaces":old.size(),"old_markers":marks.size(),"added":added}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var geo:=await geometry();var a:=await traverse();var b:=await ordinary()
	print("PRACTICE_SLOPE ",JSON.stringify({"geometry":geo,"run":a,"ordinary":b}))
	if "--stock" in OS.get_cmdline_user_args():
		check(a.fell and not a.turned and a.climb_ticks==0 and geo.added.is_empty(),"stock rear of arrival has no practice slope")
	else:
		check(geo.added.size()==4 and a.climb_ticks>40 and a.return_ticks>40 and a.turned and a.arrival==1 and not a.fell and a.peak_y>2.1 and a.stages.size()==4 and a.hop==0 and a.up>.75,"actual rear practice ascent and forward return to original arrival marker")
	check(b.markers==["arrival"] and b.contact>20,"ordinary forward arrival remains physically supported")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
