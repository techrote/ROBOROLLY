extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print("BOWL ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func path(inner:bool,transfer:bool=false)->Array[Vector2]:
	var r:=5.5 if inner and not transfer else 10.0
	var out:Array[Vector2]=[Vector2(10.-r,-134),Vector2(10.-r,-140)]
	for i in range(1,13):
		var a:=PI*float(i)/12.
		var radius:=lerpf(10.,5.5,clampf((float(i)-2.)/4.,0.,1.)) if transfer else r
		out.append(Vector2(10.-radius*cos(a),-140.-radius*sin(a)))
	out.append(Vector2(18.5,-136.5))
	out.append(Vector2(20.,-133.))
	for i in range(1,7):
		var a:=PI*.5*float(i)/6.
		out.append(Vector2(13.5+6.5*cos(a),-133.+6.5*sin(a)))
	out.append(Vector2(10.,-126.5));out.append(Vector2(6.,-126.5));return out
func traverse(inner:bool,transfer:bool=false)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var robot=Robot.instantiate();robot.position=Vector3(4.5 if inner and not transfer else 0.,-6.74,-125.5);room.add_child(robot);room.bind_actor(robot.chassis)
	var markers:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_p:Vector3):markers.append(id))
	await ticks(55)
	var targets:=path(inner,transfer)
	var cursor:=0;var course_ticks:=0;var rim:=0;var apron:=0;var end:=0;var old:=0;var max_step:=0.0;var peak:=0.0;var low:=0.0;var support:=0
	var prior:Vector3=robot.chassis.global_position;var minimum:=prior.y;var step:=0
	for i in 1600:
		var s:Dictionary=robot.motion_snapshot();var pos:Vector3=s.position;var point:=Vector2(pos.x,pos.z)
		while cursor<targets.size()-1 and point.distance_to(targets[cursor])<1.4:cursor+=1
		var to:=targets[cursor]-point
		var want:=Vector3(to.x,0,to.y).normalized()
		var yaw:float=robot.heading.signed_angle_to(want,Vector3.UP)
		var steer:=clampf(-yaw*2.6,-1.,1.)
		var drive:=.37 if inner else .48
		# The lower recovery apron trades speed for an actual climb out.
		if inner and cursor>=8 and cursor<14:drive=.72
		if cursor>=14:drive=.37
		robot.set_intent(drive,steer,false,false)
		await physics_frame
		s=robot.motion_snapshot();pos=s.position
		max_step=maxf(max_step,pos.distance_to(prior));prior=pos;minimum=minf(minimum,pos.y);peak=maxf(peak,s.speed)
		support+=int(s.grounded);var r:=false;var a:=false;var x:=false;var g:=false
		for b in robot.wheel.get_colliding_bodies():
			var name:=str(b.name)
			r=r or name.begins_with("TurnbackRim");a=a or name.begins_with("TurnbackApron");x=x or name.begins_with("TurnbackExit");g=g or name=="CanopyEnd"
		rim+=int(r);apron+=int(a);end+=int(x);old+=int(g and cursor>12)
		if (r or a) and s.grounded:course_ticks+=1;low=minf(low,s.position.y)
		step=i
		if i%120==0:print("TRACE ",inner," ",i," cursor=",cursor," p=",pos," speed=",s.speed," up=",s.upright)
		if cursor==targets.size()-1 and point.distance_to(targets[cursor])<1.5 and old>2:break
		if pos.y<-12.5 or absf(pos.x)>30:break
	var result={"inner":inner,"transfer":transfer,"markers":markers,"rim":rim,"apron":apron,"return":end,"old_end":old,"ground":support,"course_ticks":course_ticks,"peak":peak,"minimum":minimum,"max_step":max_step,"cursor":cursor,"target_count":targets.size(),"ticks":step,"end":str(prior),"hop":robot.hop_count}
	room.queue_free();await ticks(4);return result
func structure()->Dictionary:
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var previous:Array=[]
	for key in room.surfaces:
		if str(key).begins_with("Turnback"):continue
		var body:StaticBody3D=room.surfaces[key];var cols:Array=[]
		for child in body.get_children():
			if child is CollisionShape3D:
				var shape:Shape3D=child.shape
				cols.append([str(child.transform),str(shape.size) if shape is BoxShape3D else str(shape.points)])
		previous.append([str(key),str(body.transform),cols])
	var marker_data:Array=[]
	for key in room.marker_positions():
		if not str(key).begins_with("turnback_"):marker_data.append([str(key),str(room.marker_positions()[key])])
	var old_hash:=JSON.stringify([previous,marker_data]).sha256_text()
	var strips:=0;var seams:=0
	for i in 12:
		var pair:Array=[]
		for prefix in ["TurnbackApron","TurnbackRim"]:
			var id:String=prefix+"%02d"%i
			if not room.surfaces.has(id):continue
			var body:StaticBody3D=room.surfaces[id]
			var all_points:Array[Vector3]=[];var col_count:=0;var mesh_count:=0
			for child in body.get_children():
				if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
					col_count+=1
					for v in child.shape.points:
						if not v in all_points:all_points.append(v)
				if child is MeshInstance3D and child.mesh!=null:mesh_count+=1
			if col_count==2 and mesh_count>=1:strips+=1
			pair.append(all_points)
		if pair.size()==2:
			var shared:=0
			for v in pair[0]:shared+=int(v in pair[1])
			if shared==4:seams+=1
	var out={"old_hash":old_hash,"old_surfaces":previous.size(),"old_markers":marker_data.size(),"strips":strips,"shared_seams":seams}
	room.queue_free();await ticks(4);return out
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var geometry:=await structure();print("BOWL STRUCTURE ",JSON.stringify(geometry))
	check(geometry.strips==24 and geometry.shared_seams==12,"native mesh faces and real shared collision seams for both strips")
	var a:=await traverse(false);var b:=await traverse(true);var c:=await traverse(true,true)
	print("BOWL RECEIPT ",JSON.stringify([a,b,c]))
	for d in [a,b,c]:
		check("turnback_entry" in d.markers and "turnback_rejoin" in d.markers and d.old_end>2 and d.cursor==d.target_count-1,"continuous native optional turnback returns to original GardenEnd")
		check(d.hop==0 and d.max_step<.25 and d.minimum>-11 and d.ground>d.ticks*.80,"ordinary rolling only, sustained physical support, no teleport")
	check(a.rim>100 and a.apron<30 and a.peak>3 and "turnback_rim" in a.markers and not "turnback_apron" in a.markers,"outer bank physical momentum and route-specific marker")
	check(b.apron>100 and b.rim<30 and b.peak>2 and "turnback_apron" in b.markers and not "turnback_rim" in b.markers,"inner recovery apron genuine native wheel contact and route-specific marker")
	check(c.rim>30 and c.apron>80 and "turnback_apron" in c.markers and c.old_end>2,"ordinary deliberate inward drift from outer rim to lower apron and recovery")
	print("BOWL RESULT ",good,"/",good+bad);quit(1 if bad else 0)
