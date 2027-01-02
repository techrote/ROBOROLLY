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
func traverse(overshoot:bool)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.position=Vector3(10,-8.5,-150.1);room.add_child(r);room.bind_actor(r.chassis)
	await ticks(70)
	var targets:Array=[Vector2(10,-154.25),Vector2(12,-154.25),Vector2(14.1,-152.9),Vector2(15.1,-150.2),Vector2(16.8,-148.4)] if overshoot else [Vector2(11.9,-150.0),Vector2(14.0,-149.5),Vector2(15.1,-148.4)]
	var cursor:=0;var runoff:=0;var rim:=0;var after_rim:=0;var support:=0;var minimum:float=r.chassis.global_position.y;var max_step:=0.0;var prior:Vector3=r.chassis.global_position;var up:=1.0;var count:=0;var completed:=false
	for i in 800:
		var s:Dictionary=r.motion_snapshot();var pos:Vector3=s.position;var xy:=Vector2(pos.x,pos.z)
		while cursor<targets.size()-1 and xy.distance_to(targets[cursor])<.95:cursor+=1
		var to:Vector2=targets[cursor]-xy
		var wanted:=Vector3(to.x,0,to.y).normalized()
		var yaw:float=r.heading.signed_angle_to(wanted,Vector3.UP)
		r.set_intent(.55 if overshoot and cursor==0 else .47,clampf(-yaw*2.8,-1.,1.),false,false)
		await physics_frame
		s=r.motion_snapshot();pos=s.position;max_step=maxf(max_step,pos.distance_to(prior));prior=pos;minimum=minf(minimum,pos.y);up=minf(up,s.upright)
		var on_runoff:=false;var on_rim:=false
		for body in r.wheel.get_colliding_bodies():
			if not is_instance_valid(body):continue
			var id:=str(body.name)
			on_runoff=on_runoff or id.begins_with("TurnbackRimRunoff")
			on_rim=on_rim or (id.begins_with("TurnbackRim") and not id.begins_with("TurnbackRimRunoff"))
		if s.grounded:
			support+=1;runoff+=int(on_runoff);rim+=int(on_rim);after_rim+=int(runoff>0 and on_rim and not on_runoff)
		count=i
		if i%60==0:print("TRACE ",overshoot," ",i," ",cursor," ",pos," speed ",s.speed," up ",s.upright)
		if cursor==targets.size()-1 and xy.distance_to(targets[cursor])<1.0 and (after_rim>5 if overshoot else rim>5):completed=true;break
		if pos.y<-12.7:break
	var result={"overshoot":overshoot,"completed":completed,"runoff":runoff,"rim":rim,"after_rim":after_rim,"ground":support,"minimum":minimum,"max_step":max_step,"upright":up,"cursor":cursor,"targets":targets.size(),"ticks":count,"end":str(prior),"hop":r.hop_count}
	room.queue_free();await ticks(4);return result
func geometry()->Dictionary:
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var previous:Array=[];var markers:Array=[]
	for key in room.surfaces:
		if str(key).begins_with("TurnbackRimRunoff"):continue
		var body:StaticBody3D=room.surfaces[key];var cols:Array=[]
		for child in body.get_children():
			if child is CollisionShape3D:
				var shape:Shape3D=child.shape
				cols.append([str(child.transform),str(shape.size) if shape is BoxShape3D else str(shape.points)])
		previous.append([str(key),str(body.transform),cols])
	for key in room.marker_positions():markers.append([str(key),str(room.marker_positions()[key])])
	var strips:=0;var seams:=0
	for i in 12:
		var ps:Array=[]
		for prefix in ["TurnbackRim","TurnbackRimRunoff"]:
			var id:String=prefix+"%02d"%i
			if not room.surfaces.has(id):continue
			var body:StaticBody3D=room.surfaces[id];var pts:Array[Vector3]=[];var col_count:=0;var mesh_count:=0
			for child in body.get_children():
				if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
					col_count+=1
					for v in child.shape.points:
						if not v in pts:pts.append(v)
				if child is MeshInstance3D and child.mesh!=null:mesh_count+=1
			if prefix=="TurnbackRimRunoff" and col_count==2 and mesh_count>0:strips+=1
			ps.append(pts)
		if ps.size()==2:
			var shared:=0
			for v in ps[0]:
				if v in ps[1]:shared+=1
			if shared==4:seams+=1
	var result={"old_hash":JSON.stringify([previous,markers]).sha256_text(),"old_surfaces":previous.size(),"old_markers":markers.size(),"new_strips":strips,"shared_seams":seams}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned native Rapier")
	var geo:=await geometry();print("RUNOFF_STRUCTURE ",JSON.stringify(geo))
	var a:=await traverse(true);var b:=await traverse(false)
	print("RUNOFF ",JSON.stringify({"overshoot":a,"ordinary":b}))
	if "--stock" in OS.get_cmdline_user_args():check(a.runoff==0 and not a.completed and a.minimum<-12.7 and geo.new_strips==0,"stock outward overshoot falls")
	else:
		check(geo.new_strips==12 and geo.shared_seams==12,"12 actual mesh/collider shoulders with exact four shared rim seam vertices each")
		check(a.runoff>8 and a.after_rim>5 and a.completed and a.minimum>-11.5 and a.max_step<.25 and a.hop==0,"real outward overshoot caught and rejoined rim by ordinary drive")
	check(b.rim>5 and b.runoff==0 and b.minimum>-11.5 and b.completed,"ordinary inner chosen rim line does not enter runoff")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
