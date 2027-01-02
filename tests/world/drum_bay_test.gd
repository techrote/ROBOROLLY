extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(v:bool,label:String)->void:
	checks+=1;fails+=int(not v);print(("PASS " if v else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func collect(r:Node3D,drum:RigidBody3D,m:Dictionary)->void:
	var s:Dictionary=r.motion_snapshot();var p:Vector3=s.position
	m.ticks+=1;m.min_y=minf(m.min_y,p.y);m.upright=minf(m.upright,s.upright)
	m.peak=maxf(m.peak,s.speed);m.support+=int(s.grounded)
	m.max_step=maxf(m.max_step,p.distance_to(m.last));m.last=p
	for b in r.wheel.get_colliding_bodies():
		if str(b.name)=="DrumBayFloor":m.bay+=1
		if str(b.name)=="Arrival":m.arrival+=1
	if is_instance_valid(drum):
		m.spin=maxf(m.spin,absf(drum.angular_velocity.x))
		m.max_axle_x=maxf(m.max_axle_x,absf(drum.global_position.x-10.))
		m.drum_min=minf(m.drum_min,drum.global_position.z)
		for b in drum.get_colliding_bodies():
			if b==r.wheel:m.wheel_hits+=1
			if str(b.name)=="DrumBayCatchStop":m.stop_hits+=1
func steer_to(r:Node3D,dest:Vector2,drive:float)->void:
	var s:Dictionary=r.motion_snapshot();var pos:Vector3=s.position
	var delta:=dest-Vector2(pos.x,pos.z)
	var heading:=Vector3(delta.x,0,delta.y).normalized()
	var yaw:float=r.heading.signed_angle_to(heading,Vector3.UP)
	r.set_intent(drive,clampf(-yaw*2.6,-1.,1.),false,false)
func go(r:Node3D,drum:RigidBody3D,m:Dictionary,dest:Vector2,drive:float,tol:float)->bool:
	for i in 420:
		var p:Vector3=r.motion_snapshot().position
		if Vector2(p.x,p.z).distance_to(dest)<tol:
			m.legs.append([str(dest),i,str(p)]);return true
		steer_to(r,dest,drive);await physics_frame;collect(r,drum,m)
		if p.y<-3:break
	m.legs.append([str(dest),"miss",str(r.motion_snapshot().position)])
	return false
func geometry()->Dictionary:
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var old:Array=[];var added:Array=[];var marks:Array=[]
	for key in room.surfaces:
		var body:StaticBody3D=room.surfaces[key];var cols:Array=[]
		for child in body.get_children():
			if child is CollisionShape3D:
				var sh:Shape3D=child.shape
				cols.append([str(child.transform),str(sh.size) if sh is BoxShape3D else str(sh.points)])
		var entry:Array=[str(key),str(body.transform),cols]
		if str(key).begins_with("DrumBay"):added.append(entry)
		else:old.append(entry)
	for key in room.marker_positions():marks.append([str(key),str(room.marker_positions()[key])])
	var d:RigidBody3D=room.get_node_or_null("DrumBayRoller")
	var result={"old_hash":JSON.stringify([old,marks]).sha256_text(),"old_surfaces":old.size(),"old_markers":marks.size(),"added":added,"dynamic":is_instance_valid(d)}
	room.queue_free();await ticks(4);return result
func traverse()->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.transform=room.spawn_transform();room.add_child(r);room.bind_actor(r.chassis)
	var crosses:Array[String]=[];room.marker_crossed.connect(func(id:String,_p:Vector3):crosses.append(id))
	await ticks(80);var d:RigidBody3D=room.get_node_or_null("DrumBayRoller")
	var start:Vector3=d.global_position if is_instance_valid(d) else Vector3.ZERO
	var m:Dictionary={"legs":[],"bay":0,"arrival":0,"wheel_hits":0,"stop_hits":0,"spin":0.,"max_axle_x":0.,"drum_min":start.z,"min_y":r.motion_snapshot().position.y,"upright":1.,"peak":0.,"support":0,"ticks":0,"last":r.motion_snapshot().position,"max_step":0.,"reached":false,"return":false}
	var all:=true
	for goal in [Vector2(2.7,5.3),Vector2(6.5,7.6),Vector2(9.5,7.65)]:
		if not await go(r,d,m,goal,.30,.65):all=false;break
	if all and is_instance_valid(d):
		all=await go(r,d,m,Vector2(10,4.8),.31,.40)
		if all:all=await go(r,d,m,Vector2(10,2.6),.38,.35)
		if all:
			for i in 120:
				steer_to(r,Vector2(10,1.5),.30);await physics_frame;collect(r,d,m)
				if m.stop_hits>3:break
			m.reached=m.wheel_hits>0 and m.stop_hits>0
			m.push_hits=m.wheel_hits;m.push_stop_hits=m.stop_hits;m.push_displacement=start.z-m.drum_min
			r.set_intent(-.45,0,false,false)
			for i in 300:
				await physics_frame;collect(r,d,m)
				if r.motion_snapshot().position.z>7.55:break
			r.set_intent(0,0,false,true)
			for i in 30:await physics_frame;collect(r,d,m)
			for goal in [Vector2(7.5,7.5),Vector2(4.5,6.5)]:
				if not await go(r,d,m,goal,.27,.65):all=false;break
			m.return=all and r.motion_snapshot().position.x<6 and r.motion_snapshot().grounded
	m.end=str(r.motion_snapshot().position);m.drum_start=str(start);m.drum_end=str(d.global_position) if is_instance_valid(d) else "absent"
	m.displacement=start.z-d.global_position.z if is_instance_valid(d) else 0.;m.hops=r.hop_count;m.markers=crosses
	m.erase("last");room.queue_free();await ticks(4);return m
func passive(duration:int)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.transform=room.spawn_transform();room.add_child(r);room.bind_actor(r.chassis)
	await ticks(80);var d:RigidBody3D=room.get_node_or_null("DrumBayRoller")
	if not is_instance_valid(d):room.queue_free();await ticks(4);return {"absent":true}
	var start:=d.global_position;var max_spin:=0.
	for i in duration:
		await physics_frame;max_spin=maxf(max_spin,d.angular_velocity.length())
	var result={"movement":start.distance_to(d.global_position),"spin":max_spin,"actor":str(r.motion_snapshot().position)}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned native Rapier backend")
	var g:=await geometry();var a:=await traverse();var p:=await passive(a.ticks)
	print("DRUM BAY ",JSON.stringify({"geometry":g,"run":a,"passive":p}))
	check(g.old_hash=="765b44ac6b11bce8e56b19391aac3ef454664ff475db4d761221abdcc67ad007" and g.old_surfaces==99 and g.old_markers==26,"all 99 prior physical surfaces and 26 marker positions exact")
	if "--stock" in OS.get_cmdline_user_args():
		check(not g.dynamic and g.added.is_empty() and not a.return and a.min_y<-3 and a.bay==0,"stock identical approach falls beyond original arrival edge")
	else:
		check(g.dynamic and g.added.size()==8 and a.bay>100,"connected real side bay with dynamic drum")
		check(a.reached and a.push_hits>30 and a.push_stop_hits>0 and a.push_displacement>3.5 and a.displacement>3.2 and a.spin>1 and a.max_axle_x<.001,"native wheel transfers physical momentum into drum and catch stop")
		check(a.return and a.arrival>100 and a.upright>.75 and a.min_y>-.01 and a.hops==0 and a.markers.is_empty() and a.max_step<.25 and a.support>a.ticks*.85,"same actor ordinary climb-free steering and reverse return to original Arrival")
		check(p.movement<.001 and p.spin<.001,"without actual contact drum remains still across matched-duration idle")
	print("RESULT ",checks-fails,"/",checks);quit(1 if fails else 0)
