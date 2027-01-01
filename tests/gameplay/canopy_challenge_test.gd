extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
const Garden=preload("res://world/hanging_garden.gd")
var checks:=0
var fails:=0
var first_receipts:Array[Dictionary]=[]
var second_receipts:Array[Dictionary]=[]
var third_receipts:Array[Dictionary]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func actor(room:Node3D,pose:Transform3D)->Node3D:
 var robot=Robot.instantiate();robot.transform=pose;room.add_child(robot);return robot
func steer_for(robot:Node,x:float,p:Vector3,look:float)->float:
 var yaw:=atan2(robot.heading.x,-robot.heading.z)
 return clampf(wrapf(atan2(x-p.x,look)-yaw,-PI,PI)*1.5,-.78,.78)
func drive_earned(robot:Node,challenge:Node)->Dictionary:
 await ticks(100)
 var charged:=false;var released:=false;var canopy_released:=false
 var first:Dictionary={};var second:Dictionary={}
 var prev:Vector3=robot.chassis.global_position
 var max_step:=0.0;var released_position:=Vector3.ZERO;var canopy_hops:=0;var entered:=false;var air_ticks:=0
 for i in 4300:
  var s:Dictionary=robot.motion_snapshot();var p:Vector3=s.position
  var t:Dictionary=challenge.status_snapshot()
  var target:=0.0;var power:=0.0;var jump:=false
  if t.phase!="FINISHED":
   target=3.2 if p.z<-3 else 0.0
   power=.75
   if p.z<-17 and p.z>-21.55 and not released:
    jump=true;charged=true
   elif charged and not released:released=true
   robot.set_slide_intent(false)
  elif t.spillway.phase!="FINISHED":
   if first.is_empty():first=t.result.duplicate(true)
   target=3.4;power=.39
   robot.set_slide_intent(p.z<-55 and p.z>-78.0)
  else:
   if second.is_empty():second=t.spillway.result.duplicate(true)
   if not entered:
    canopy_hops=int(s.hop_count);entered=true
   target=4.35 if p.z<-100 else 3.4
   power=.63
   robot.set_slide_intent(false)
   jump=p.z<-94.0 and not canopy_released
   if jump and p.z<-98.3:
    canopy_released=true;jump=false;released_position=p
  var steer:=steer_for(robot,target,p,5.8 if not second.is_empty() else 6.5)
  if entered and canopy_released and int(s.hop_count)>canopy_hops and not s.grounded and p.z>-102.6:
   steer=clampf((4.4-p.x)*1.4,-.8,.8)
  if entered and int(s.hop_count)>canopy_hops and not s.grounded and s.air_trim.length()>.01:air_ticks+=1
  robot.set_intent(power,steer,jump,false)
  await physics_frame
  max_step=maxf(max_step,prev.distance_to(robot.chassis.global_position));prev=robot.chassis.global_position
  t=challenge.status_snapshot()
  if i%240==0:print("TRACE EARNED ",i," ",prev," ",t.hint)
  if t.canopy.phase in ["FINISHED","INVALID"] or t.phase=="INVALID" or t.spillway.phase=="INVALID" or prev.y<-13 or absf(prev.x)>17:break
 robot.set_intent(0,0,false,true);robot.set_slide_intent(false)
 return {"state":challenge.status_snapshot(),"first":first,"second":second,"max_step":max_step,"release":str(released_position),"air_trim_ticks":air_ticks,"position":str(prev)}
func run()->void:
 check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","pinned actual native Rapier")
 var room=Room.instantiate();root.add_child(room)
 var robot=actor(room,room.spawn_transform());var c=Challenge.new();root.add_child(c)
 c.finished.connect(func(r:Dictionary):first_receipts.append(r))
 c.spillway_finished.connect(func(r:Dictionary):second_receipts.append(r))
 c.canopy_finished.connect(func(r:Dictionary):third_receipts.append(r))
 check(c.bind(room,robot) and c.status_snapshot().canopy.phase=="LOCKED","garden locked at ordinary initial spawn")
 var a:=await drive_earned(robot,c)
 print("CANOPY EARNED ",JSON.stringify(a))
 var s:Dictionary=a.state;var result:Dictionary=s.canopy.result
 check(s.phase=="FINISHED" and s.result==a.first and first_receipts.size()==1 and first_receipts[0]==s.result,"original earned receipt untouched")
 check(s.spillway.phase=="FINISHED" and s.spillway.result==a.second and second_receipts.size()==1 and second_receipts[0]==s.spillway.result,"spillway earned receipt untouched")
 check(s.canopy.phase=="FINISHED" and result.get("route","")=="OFFSET_HOP" and third_receipts.size()==1,"genuine third-stage offset hop award")
 check(result.get("markers",[])==["canopy_entry","canopy_takeoff","canopy_receiver","canopy_rejoin","canopy_exit"] and result.get("hops",0)==1,"ordered markers and actual new charged hop")
 check(a.max_step<.5 and a.air_trim_ticks>5 and result.get("contact_ticks",{}).get("receiver",0)>=8 and result.get("contact_ticks",{}).get("end",0)>=8,"native receiver/end contacts and airborne trim, no relocation")
 await ticks(80)
 check(c.status_snapshot().canopy.result==result and third_receipts.size()==1 and first_receipts.size()==1 and second_receipts.size()==1,"stationary finish cannot farm or alter clock")
 var copy:Dictionary=c.status_snapshot()
 copy.canopy.result.route="FAKE"
 check(c.status_snapshot().canopy.result==result,"snapshot receipt copy isolated")
 var token:int=c.request_retry()
 robot.queue_free();await ticks(3)
 robot=actor(room,room.spawn_transform())
 check(c.accept_restart(token,room,robot) and c.status_snapshot().canopy.phase=="LOCKED" and c.status_snapshot().canopy.best_ticks.has("OFFSET_HOP"),"fresh retry resets lock but retains earned garden PB")
 robot.queue_free();room.queue_free();c.queue_free();await ticks(5)
 # Actual world traversal from an explicitly separate fixture starting near the
 # garden, not a respawn/warp during the earned run. No prior receipts -> locked.
 room=Room.instantiate();root.add_child(room)
 robot=actor(room,Transform3D(Basis.IDENTITY,Garden.ENTRY));c=Challenge.new();root.add_child(c)
 c.bind(room,robot)
 var markers:Array[String]=[];var negative_awards:Array[Dictionary]=[]
 room.marker_crossed.connect(func(id:String,_p:Vector3):markers.append(id))
 c.canopy_finished.connect(func(r:Dictionary):negative_awards.append(r))
 await ticks(90)
 var prev:Vector3=robot.chassis.global_position;var max_step:=0.0;var bank_ticks:=0
 for i in 1400:
  var p:Vector3=robot.chassis.global_position
  var target:=-3.6 if p.z>-94 else (-5.2 if p.z>-110 else -3.5)
  robot.set_intent(.43,steer_for(robot,target,p,5.8),false,false)
  await physics_frame
  max_step=maxf(max_step,prev.distance_to(robot.chassis.global_position));prev=robot.chassis.global_position
  for body in robot.wheel.get_colliding_bodies():
   if str(body.name).begins_with("CanopyBank"):bank_ticks+=1
  if "canopy_exit" in markers or p.y<-13:break
 print("CANOPY NEGATIVE ",JSON.stringify({"markers":markers,"bank_ticks":bank_ticks,"max_step":max_step,"state":c.status_snapshot(),"awards":negative_awards.size()}))
 check("canopy_entry" in markers and "canopy_bank" in markers and "canopy_rejoin" in markers and "canopy_exit" in markers and bank_ticks>40 and max_step<.5,"negative genuinely traverses all garden bank markers and physical wheel support")
 check(c.status_snapshot().canopy.phase=="LOCKED" and c.status_snapshot().canopy.result.is_empty() and negative_awards.is_empty(),"actual unearned garden traversal refuses award")
 print("CANOPY CHALLENGE RESULT ",checks-fails,"/",checks)
 quit(1 if fails else 0)

