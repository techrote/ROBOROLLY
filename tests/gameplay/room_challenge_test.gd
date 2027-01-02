extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Rolly=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
var checks:=0
var fails:=0
var receipts:Array[Dictionary]=[]
var requested:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func make_actor(room:Node3D,pose:Transform3D)->Node3D:
	var robot=Rolly.instantiate();robot.transform=pose;room.add_child(robot);return robot
func drive(robot:Node,right:bool,hop:bool,challenge:Node)->Dictionary:
	await ticks(100)
	var charged:=false
	var released:=false
	var escape_turn:=false
	for i in 2200:
		var s:Dictionary=robot.motion_snapshot()
		var pos:Vector3=s.position
		var target_x:=0.0
		if pos.z<-3:
			target_x=3.2 if right else -3.2
			if not right and pos.z<-15 and pos.z>-30:target_x=-3.8
		var in_catch:bool=right and not hop and pos.y<.45 and pos.z<-22
		if in_catch or (right and not hop and pos.z<-28):target_x=8.8
		if right and not hop and pos.z<-41.15:escape_turn=true
		var desired:=atan2(target_x-pos.x,6.5)
		if in_catch and pos.x<7.7:desired=PI*.5
		if escape_turn:desired=-PI*.5
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var steering:=clampf(wrapf(desired-yaw,-PI,PI)*1.45,-.8,.8)
		var power:=.6 if not right else (.75 if hop else .30)
		if in_catch or (right and not hop and pos.z<-28):
			power=.48 if absf(wrapf(desired-yaw,-PI,PI))<.55 else 0.0
		if escape_turn:power=.45 if absf(wrapf(desired-yaw,-PI,PI))<.45 else 0.0
		var jump:=false
		if right and hop and pos.z<-17.0 and pos.z>-21.55 and not released:
			jump=true;charged=true
		elif charged and not released:released=true
		robot.set_intent(power,steering,jump,escape_turn and power==0.0)
		await physics_frame
		var read:Dictionary=challenge.status_snapshot()
		if read.phase in ["FINISHED","INVALID"]:break
		if robot.chassis.global_position.y < -7:break
	robot.set_intent(0,0,false,true)
	return challenge.status_snapshot()
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual native Rapier")
	var room=Room.instantiate();root.add_child(room)
	var robot=make_actor(room,room.spawn_transform())
	var challenge=Challenge.new();root.add_child(challenge)
	challenge.finished.connect(func(receipt:Dictionary):receipts.append(receipt))
	challenge.restart_requested.connect(func(token:int):requested=token)
	check(challenge.bind(room,robot) and challenge.status_snapshot().phase=="ARMED","bind real actor and actual room")
	await ticks(70)
	check(challenge.status_snapshot().ticks==0 and receipts.is_empty(),"stationary start cannot accrue timing/result")
	var a:Dictionary=await drive(robot,false,false,challenge)
	print("GUTTER ",JSON.stringify(a))
	check(a.phase=="FINISHED" and a.result.route=="GUTTER" and a.result.ticks>0 and receipts.size()==1,"actual physical gutter completion")
	await ticks(100)
	check(receipts.size()==1 and challenge.status_snapshot().result==a.result and challenge.status_snapshot().ticks==a.ticks,"after finish no duplicate reward or time")
	var mutated:Dictionary=challenge.status_snapshot();mutated.result.route="FAKE";mutated.markers.clear()
	check(challenge.status_snapshot().result.route=="GUTTER" and not challenge.status_snapshot().markers.is_empty(),"read-only status copy isolated")
	var token:int=challenge.request_retry()
	check(token>0 and requested==token and challenge.status_snapshot().phase=="RESTART_PENDING","retry emits token but owns no body move")
	check(not challenge.accept_restart(token,room,robot) and not challenge.accept_restart(token+1,room,robot),"same actor and wrong token refused")
	robot.queue_free();await ticks(3)
	robot=make_actor(room,room.spawn_transform())
	check(challenge.accept_restart(token,room,robot) and challenge.status_snapshot().run_id==2 and challenge.status_snapshot().ticks==0,"fresh replacement at original spawn accepted")
	var b:Dictionary=await drive(robot,true,true,challenge)
	print("JUMP ",JSON.stringify(b))
	check(b.phase=="FINISHED" and b.result.route=="JUMP" and receipts.size()==2 and robot.hop_count==1,"actual charged gap and receiving contact identifies jump")
	token=challenge.request_retry();robot.queue_free();await ticks(3)
	robot=make_actor(room,room.spawn_transform())
	check(challenge.accept_restart(token,room,robot),"second valid restart")
	var c:Dictionary=await drive(robot,true,false,challenge)
	print("CATCH ",JSON.stringify(c))
	check(c.phase=="FINISHED" and c.result.route=="CATCH_RECOVERY" and receipts.size()==3 and robot.hop_count==0 and c.best_ticks.size()==3,"actual missed jump lower physical escape distinct honest result")
	robot.queue_free();room.queue_free();challenge.queue_free();await ticks(3)
	room=Room.instantiate();root.add_child(room)
	# Explicit negative fixture near finish: actual real marker crossed without
	# prior arrival/crest; no fake claim that this is a traversed route.
	robot=make_actor(room,Transform3D(Basis.IDENTITY,Vector3(0,.66,-38)))
	challenge=Challenge.new();root.add_child(challenge);challenge.bind(room,robot)
	var markers:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_p:Vector3):markers.append(id))
	await ticks(100);robot.set_intent(.5,0,false,false);await ticks(140)
	check("finish" in markers and challenge.status_snapshot().phase=="ARMED" and challenge.status_snapshot().result.is_empty(),"actual finish-only fixture cannot claim earned run")
	print("CHALLENGE_RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
