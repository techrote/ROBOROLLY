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
func traverse(side:bool)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.position=Vector3(-6.1 if side else 1.5,-6.65,-125.7);room.add_child(r);room.bind_actor(r.chassis)
	await ticks(60)
	var targets:Array=[Vector2(-6.1,-129.5),Vector2(-6.1,-132.5),Vector2(-6.1,-135.7),Vector2(-5.6,-136.9),Vector2(-4.1,-138.2),Vector2(-2.5,-139.3)] if side else [Vector2(1.5,-132),Vector2(1.5,-137.5)]
	var cursor:=0;var roller:=0;var main:=0;var after:=0;var ground:=0;var count:=0;var minimum:float=r.chassis.global_position.y;var max_step:=0.0;var prior:Vector3=r.chassis.global_position;var up:=1.0;var worst:=Vector3.ZERO;var completed:=false;var segments:Dictionary={};var height:Dictionary={}
	for i in 650:
		var s:Dictionary=r.motion_snapshot();var pos:Vector3=s.position;var xy:=Vector2(pos.x,pos.z)
		while cursor<targets.size()-1 and xy.distance_to(targets[cursor])<.75:cursor+=1
		var to:Vector2=targets[cursor]-xy
		var wanted:=Vector3(to.x,0,to.y).normalized()
		var yaw:float=r.heading.signed_angle_to(wanted,Vector3.UP)
		r.set_intent((.64 if cursor<3 else .40) if side else .5,clampf(-yaw*2.8,-1.,1.),false,false)
		await physics_frame
		s=r.motion_snapshot();pos=s.position;max_step=maxf(max_step,pos.distance_to(prior));prior=pos;minimum=minf(minimum,pos.y);if s.upright<up:up=s.upright;worst=pos
		var on_roll:=false;var on_main:=false
		for body in r.wheel.get_colliding_bodies():
			if not is_instance_valid(body):continue
			var id:=str(body.name)
			if id.begins_with("TurnbackEntryRoller") and s.grounded:
				on_roll=true;segments[id]=int(segments.get(id,0))+1
				var row:Array=height.get(id,[pos.y,pos.y]);row[0]=minf(row[0],pos.y);row[1]=maxf(row[1],pos.y);height[id]=row
			on_main=on_main or id=="TurnbackEntry"
		if s.grounded:
			ground+=1;roller+=int(on_roll);main+=int(on_main);after+=int(roller>0 and on_main and not on_roll)
		count=i
		if i%60==0:print("TRACE ",side," ",i," ",cursor," ",pos," speed ",s.speed)
		# Stop at a genuine forward supported merge onto the existing entry.
		# Do not turn back toward a target after physically leaving the new strip.
		if side and after>=8 and on_main and not on_roll and s.grounded and pos.x>-4.5 and pos.z<-136.7 and pos.z>-140.1 and s.velocity.z<-.15:completed=true;break
		if not side and cursor==targets.size()-1 and xy.distance_to(targets[cursor])<.8 and main>5:completed=true;break
		if pos.y<-12.7:break
	var result={"side":side,"roller":roller,"main":main,"after":after,"ground":ground,"minimum":minimum,"max_step":max_step,"upright":up,"worst":str(worst),"cursor":cursor,"targets":targets.size(),"ticks":count,"end":str(prior),"hop":r.hop_count,"completed":completed,"segments":segments,"height":height}
	room.queue_free();await ticks(4);return result
func geometry()->Dictionary:
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var previous:Array=[];var markers:Array=[];var strips:Array=[];var valid:=0
	for key in room.surfaces:
		var body:StaticBody3D=room.surfaces[key];var cols:Array=[]
		if str(key).begins_with("TurnbackEntryRoller"):
			var points:Array[Vector3]=[];var col_count:=0;var mesh_count:=0
			for child in body.get_children():
				if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
					col_count+=1
					for v in child.shape.points:
						if not v in points:points.append(v)
				if child is MeshInstance3D and child.mesh!=null:mesh_count+=1
			strips.append(points)
			if col_count==2 and mesh_count>=1:valid+=1
			continue
		for child in body.get_children():
			if child is CollisionShape3D:
				var shape:Shape3D=child.shape
				cols.append([str(child.transform),str(shape.size) if shape is BoxShape3D else str(shape.points)])
		previous.append([str(key),str(body.transform),cols])
	for key in room.marker_positions():markers.append([str(key),str(room.marker_positions()[key])])
	var shared:=0
	for i in range(1,strips.size()):
		var count:=0
		for v in strips[i-1]:
			if v in strips[i]:count+=1
		if count==4:shared+=1
	var result={"old_hash":JSON.stringify([previous,markers]).sha256_text(),"old_surfaces":previous.size(),"old_markers":markers.size(),"strips":valid,"shared_seams":shared}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned native backend")
	var geo:=await geometry();print("ROLLER_STRUCTURE ",JSON.stringify(geo))
	var a:=await traverse(true);var b:=await traverse(false)
	print("ROLLERS ",JSON.stringify({"side":a,"main":b}))
	if "--stock" in OS.get_cmdline_user_args():check(a.roller==0 and not a.completed and a.minimum<-12.7 and geo.strips==0,"stock outside entry falls without support")
	else:
		check(geo.strips==10 and geo.shared_seams==9,"actual ten mesh/collider strips and exact nine four-vertex internal seams")
		check(a.roller>50 and a.after>=8 and a.completed and a.segments.size()==10 and a.minimum>-10.0 and a.max_step<.25 and a.hop==0 and a.upright>.75,"actual roller terrain ridden with ordinary drive and rejoin")
	check(b.main>20 and b.roller==0 and b.completed,"ordinary straight entry unchanged")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
