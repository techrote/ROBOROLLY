extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
const Extension=preload("res://world/condensate_spillway.gd")
var checks:=0
var fails:=0
var original_receipts:Array[Dictionary]=[]
var spill_receipts:Array[Dictionary]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func make_actor(room:Node3D,pose:Transform3D)->Node3D:
	var robot=Robot.instantiate();robot.transform=pose;room.add_child(robot);return robot
func drive(robot:Node,challenge:Node,route:String)->Dictionary:
	await ticks(100)
	var charged:=false;var released:=false
	var original:Dictionary={}
	var max_step:=0.0
	var previous:Vector3=robot.chassis.global_position
	for i in 3200:
		var s:Dictionary=robot.motion_snapshot();var p:Vector3=s.position
		var status:Dictionary=challenge.status_snapshot()
		var right:=route=="rail"
		var desired:=0.0;var power:=0.0;var jump:=false
		if status.phase!="FINISHED":
			var target_x:=0.0
			if p.z<-3:
				target_x=3.2 if right else -3.2
				if not right and p.z<-15 and p.z>-30:target_x=-3.8
			desired=atan2(target_x-p.x,6.5)
			power=.75 if right else .6
			if right and p.z<-17 and p.z>-21.55 and not released:
				jump=true;charged=true
			elif charged and not released:released=true
			robot.set_slide_intent(false)
		else:
			if original.is_empty():original=status.result.duplicate(true)
			var target:=3.4 if right else (-3.1 if p.z>-54 else (-5.0 if p.z>-69 else -3.1))
			desired=atan2(target-p.x,6.0)
			power=.39 if right else .46
			robot.set_slide_intent(right and p.z<-55 and p.z>-78.0)
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var steer:=clampf(wrapf(desired-yaw,-PI,PI)*1.5,-.78,.78)
		robot.set_intent(power,steer,jump,false)
		await physics_frame
		max_step=maxf(max_step,previous.distance_to(robot.chassis.global_position));previous=robot.chassis.global_position
		status=challenge.status_snapshot()
		if i%240==0:print("TRACE ",route," ",i," ",previous," ",status.hint)
		if status.spillway.phase in ["FINISHED","INVALID"] or status.phase=="INVALID" or previous.y<-10 or absf(previous.x)>17:break
	robot.set_intent(0,0,false,true);robot.set_slide_intent(false)
	return {"status":challenge.status_snapshot(),"original":original,"max_step":max_step,"final_position":str(previous)}
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned native Rapier")
	var room=Room.instantiate();root.add_child(room)
	var robot=make_actor(room,room.spawn_transform())
	var challenge=Challenge.new();root.add_child(challenge)
	challenge.finished.connect(func(receipt:Dictionary):original_receipts.append(receipt))
	challenge.spillway_finished.connect(func(receipt:Dictionary):spill_receipts.append(receipt))
	check(challenge.bind(room,robot) and challenge.status_snapshot().spillway.phase=="LOCKED","spillway starts locked")
	var a:=await drive(robot,challenge,"bank");print("BANK ",JSON.stringify(a))
	var s:Dictionary=a.status
	check(s.phase=="FINISHED" and s.result.route=="GUTTER" and s.result==a.original and original_receipts.size()==1,"original route result retained exactly")
	check(s.spillway.phase=="FINISHED" and s.spillway.result.route=="SWEPT_BANK" and spill_receipts.size()==1,"earned continuous swept-bank extension")
	check(a.max_step<.5 and s.spillway.result.contact_ticks.bank>=8 and s.spillway.result.contact_ticks.basin>=8,"physical bank/basin contact and no relocation")
	await ticks(40)
	check(challenge.status_snapshot().spillway.result==s.spillway.result and spill_receipts.size()==1 and original_receipts.size()==1,"no duplicate reward or continued clock")
	var copy:Dictionary=challenge.status_snapshot();copy.spillway.result.route="FAKE"
	check(challenge.status_snapshot().spillway.result.route=="SWEPT_BANK","nested receipt copy isolated")
	var token:int=challenge.request_retry();robot.queue_free();await ticks(3)
	robot=make_actor(room,room.spawn_transform())
	check(challenge.accept_restart(token,room,robot) and challenge.status_snapshot().spillway.phase=="LOCKED" and challenge.status_snapshot().spillway.best_ticks.has("SWEPT_BANK"),"fresh retry, optional record retained")
	var b:=await drive(robot,challenge,"rail");print("RAIL ",JSON.stringify(b))
	var t:Dictionary=b.status
	check(t.phase=="FINISHED" and t.result.route=="JUMP" and t.result==b.original and original_receipts.size()==2,"distinct original jump receipt retained")
	check(t.spillway.phase=="FINISHED" and t.spillway.result.route=="RAIL_GRIND" and spill_receipts.size()==2 and t.spillway.best_ticks.has("SWEPT_BANK"),"earned distinct real rail extension")
	check(b.max_step<.5 and t.spillway.result.contact_ticks.rail_grind>=8 and t.spillway.result.contact_ticks.basin>=8,"physical native grind/basin contact no relocation")
	robot.queue_free();room.queue_free();challenge.queue_free();await ticks(3)
	# The actual optional extension is traversable from this explicit initial
	# fixture, but without the original earned run it must never award.
	room=Room.instantiate();root.add_child(room);robot=make_actor(room,Transform3D(Basis.IDENTITY,Extension.ENTRY))
	challenge=Challenge.new();root.add_child(challenge);challenge.bind(room,robot)
	var observed:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_p:Vector3):observed.append(id))
	await ticks(100)
	for i in 1800:
		var p:Vector3=robot.chassis.global_position
		var desired:=atan2((-3.1 if p.z>-54 else (-5.0 if p.z>-69 else -3.1))-p.x,6.0)
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		robot.set_intent(.46,clampf(wrapf(desired-yaw,-PI,PI)*1.5,-.72,.72),false,false)
		await physics_frame
		if "spill_exit" in observed or p.y<-10:break
	check("spill_entry" in observed and "spill_exit" in observed and challenge.status_snapshot().spillway.phase=="LOCKED" and challenge.status_snapshot().spillway.result.is_empty(),"actual extension-only fixture cannot award an unearned challenge")
	print("SPILL_CHALLENGE_RESULT ",checks-fails,"/",checks," ",observed)
	quit(1 if fails else 0)
