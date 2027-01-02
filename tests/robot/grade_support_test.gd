extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
const Profile=preload("res://physics/rolly_profile.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func segment(room:Node3D,a:Vector3,b:Vector3)->StaticBody3D:
	var along:Vector3=(b-a).normalized();var cross:Vector3=Vector3.UP.cross(along).normalized();var normal:Vector3=along.cross(cross).normalized()
	var body:=StaticBody3D.new();room.add_child(body);body.transform=Transform3D(Basis(cross,normal,along),(a+b)*.5-normal*.2)
	var shape:=BoxShape3D.new();shape.size=Vector3(18,.4,a.distance_to(b)+.04)
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
	return body
func trial(deg:float)->Dictionary:
	var room:=Node3D.new();root.add_child(room)
	segment(room,Vector3(0,0,28),Vector3(0,0,0))
	var grade:=segment(room,Vector3(0,0,0),Vector3(0,tan(deg_to_rad(deg))*26,-26))
	var r=Robot.instantiate();r.position=Vector3(0,.66,16);room.add_child(r)
	await ticks(90)
	r.set_intent(1,0,false,false)
	var charging:=false;var fast:=0;var false_fast:=0;var supported:=0;var false_contact:=0;var peak_y:=0.0;var max_sep:=0.0;var release_ground:=false;var release_charge:=0.0;var air:=0;var false_air:=0;var unsupported_streak:=0;var release_z:=0.0;var released:=false
	for i in 500:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		var p:Vector3=r.wheel.global_position
		var v:Vector3=r.wheel.linear_velocity
		if not charging and s.position.z<4:
			charging=true;r.set_intent(1,0,true,false)
		var space=room.get_world_3d().direct_space_state
		var ray:=PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*(Profile.RADIUS+.15),1)
		var hit:Dictionary=space.intersect_ray(ray)
		var actual:bool=not hit.is_empty() and hit.collider==grade and grade in r.wheel.get_colliding_bodies() and hit.normal.y>.36 and v.dot(hit.normal)<1.5
		if not released and actual:
			supported+=1;false_contact+=int(not s.grounded)
			peak_y=maxf(peak_y,v.y);max_sep=maxf(max_sep,absf(v.dot(hit.normal)))
			if v.y>1.5:fast+=1;false_fast+=int(not s.grounded)
			if (deg>0 and fast>=15) or (deg<=0 and supported>=30):
				release_ground=s.grounded;release_charge=s.charge;release_z=s.position.z;released=true;r.set_intent(1,0,false,false)
		if released:
			if r.wheel.get_contact_count()==0 and r.chassis.get_contact_count()==0:
				air+=1;unsupported_streak+=1
				# motion_snapshot is the preceding physics process; a single
				# transition sample may precede cleared native contact.
				if unsupported_streak>1:false_air+=int(s.grounded)
			else:unsupported_streak=0
			if s.hop_count>0 and air>10:break
			if s.position.z<release_z-8:break
	var result={"degree":deg,"supported":supported,"false_contact":false_contact,"fast":fast,"false_fast":false_fast,"peak_y":peak_y,"max_sep":max_sep,"released":released,"release_z":release_z,"release_ground":release_ground,"release_charge":release_charge,"hop":r.hop_count,"last_hop":str(r.last_hop),"air":air,"false_air":false_air,"end":str(r.chassis.global_position)}
	room.queue_free();await ticks(5);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned Rapier")
	var up:=await trial(18.0);var flat:=await trial(0.0);var down:=await trial(-18.0)
	print("SUPPORT ",JSON.stringify({"up":up,"flat":flat,"down":down}))
	check(up.fast>=15 and up.max_sep<1.5 and up.peak_y>1.5 and up.released,"actual fast contacting uphill tangential motion")
	if "--stock" in OS.get_cmdline_user_args():
		check(up.false_fast>=10 and not up.release_ground and up.hop==0,"stock erroneously airborne on actual climbing support, loses charged hop")
	else:
		check(up.false_fast<=1 and up.release_ground and up.release_charge>.5 and up.hop==1 and up.air>10 and up.false_air==0,"actual supported ascent retains charge and genuine supported release launches once, no false air support")
	for row in [flat,down]:
		check(row.released and row.release_ground and row.release_charge>.5 and row.hop==1 and row.air>10 and row.false_air==0,"flat/downhill usual supported hop and real airborne refusal")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
