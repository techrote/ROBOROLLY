extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
 for i in n:await physics_frame
var good:=0
var bad:=0
func check(ok:bool,label:String)->void:
 good+=int(ok);bad+=int(not ok);print("RIGHT ", "PASS " if ok else "FAIL ",label)
func trial(roll:float,brake:bool)->Dictionary:
 var room:=Node3D.new();root.add_child(room)
 var floor:=StaticBody3D.new();room.add_child(floor);floor.position.y=-.2
 var box:=BoxShape3D.new();box.size=Vector3(30,.4,30)
 var col:=CollisionShape3D.new();col.shape=box;floor.add_child(col)
 var r=Rolly.instantiate()
 r.position=Vector3(0,1.05,0);r.rotation.z=deg_to_rad(roll)
 room.add_child(r)
 r.set_intent(0,0,false,brake)
 var recovery_tick:=-1
 var upside_ticks:=0
 var shell_contacts:=0
 var wheel_contact:=0
 var assist:=0
 var invalid_assist:=0
 var max_step:=0.0
 var start:Vector3=r.chassis.global_position
 var prior:=start
 var up:float=-1.0
 for i in 360:
  await physics_frame
  var s:Dictionary=r.motion_snapshot()
  up=s.upright
  if s.get("inverted_recovery",false):
   assist+=1;invalid_assist+=int(s.grounded or r.chassis.get_contact_count()==0 or r.wheel.get_contact_count()>0)
  shell_contacts+=int(r.chassis.get_contact_count()>0)
  wheel_contact+=int(s.grounded)
  upside_ticks+=int(up<-.85)
  max_step=maxf(max_step,s.position.distance_to(prior));prior=s.position
  if recovery_tick<0 and up>.85 and s.grounded:recovery_tick=i
  if i in [0,29,59,119,179,239,359]:print("TRACE ",roll," ",brake," t=",i," up=",up," p=",s.position," g=",s.grounded," shell=",r.chassis.get_contact_count())
 var result={"roll":roll,"brake":brake,"recovery_tick":recovery_tick,"upside_ticks":upside_ticks,"shell_contacts":shell_contacts,"ground_ticks":wheel_contact,"last_up":up,"last_pos":str(prior),"distance":prior.distance_to(start),"max_step":max_step,"hop":r.hop_count,"assist_ticks":assist,"invalid_assist":invalid_assist}
 room.queue_free();await ticks(4);return result
func airborne()->Dictionary:
 var room:=Node3D.new();root.add_child(room)
 var floor:=StaticBody3D.new();room.add_child(floor);floor.position.y=-.2
 var box:=BoxShape3D.new();box.size=Vector3(30,.4,30)
 var col:=CollisionShape3D.new();col.shape=box;floor.add_child(col)
 var r=Rolly.instantiate();r.position=Vector3(0,5,0);r.rotation.z=PI;room.add_child(r)
 var assist:=0;var contact:=0
 for i in 15:
  await physics_frame
  var s:Dictionary=r.motion_snapshot()
  assist+=int(s.get("inverted_recovery",false))
  contact+=r.chassis.get_contact_count()+r.wheel.get_contact_count()
 var out={"assist":assist,"contact":contact,"position":str(r.chassis.global_position),"velocity":str(r.chassis.linear_velocity),"up":r.motion_snapshot().upright,"hop":r.hop_count}
 room.queue_free();await ticks(4);return out
func run()->void:
 check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
 var a:=await trial(180,false);var b:=await trial(-180,true);var c:=await trial(160,false);var d:=await trial(30,false);var e:=await airborne()
 print("RECOVERY ",JSON.stringify([a,b,c,d,e]))
 for x in [a,b]:
  check(x.recovery_tick>=0 and x.recovery_tick<=130 and x.ground_ticks>200 and x.last_up>.98,"exact inversion rights onto actual wheel")
  check(x.assist_ticks>0 and x.invalid_assist==0 and x.hop==0 and x.max_step<.1 and x.distance<2.5,"body torque only with actual shell support; no teleport/hop")
 check(c.recovery_tick>=0 and c.recovery_tick<=100 and c.assist_ticks==0 and c.last_up>.98,"ordinary near-side fall keeps original controller")
 check(d.recovery_tick>=0 and d.recovery_tick<=50 and d.assist_ticks==0 and d.last_up>.98,"ordinary shallow tilt unchanged")
 check(e.assist==0 and e.contact==0 and e.hop==0,"unsupported inverted flight does not engage recovery")
 print("RIGHT RESULT ",good,"/",good+bad)
 quit(1 if bad else 0)
