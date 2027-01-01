extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Extension=preload("res://world/condensate_spillway.gd")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func traverse(route:String)->Dictionary:
	var room=Room.instantiate()
	root.add_child(room)
	var robot=Robot.instantiate()
	# Supported initial fixture at the existing physical service exit; this
	# tests only the new extension and never relocates a live actor.
	robot.transform=Transform3D(Basis.IDENTITY,Extension.ENTRY)
	room.add_child(robot)
	room.bind_actor(robot.chassis)
	var markers:Array[String]=[]
	room.marker_crossed.connect(func(id:String,_position:Vector3):markers.append(id))
	await ticks(100)
	var peak:=0.
	var bank:=0
	var rail:=0
	var tray:=0
	var basin:=0
	var cleared_while_held:=0
	var grind:=0
	var slide:=0
	var invalid:=0
	var max_step:=0.
	var previous:Vector3=robot.chassis.global_position
	var start:Vector3=previous
	var lowest:=100.
	var end_tick:=0
	for i in 1800:
		var s:Dictionary=robot.motion_snapshot()
		var p:Vector3=s.position
		var target:=3.4
		if route=="bank":
			target=-3.1 if p.z>-54 else (-5.0 if p.z>-69 else -3.1)
		elif route=="tray":target=5.5
		var desired:=atan2(target-p.x,6.0)
		var yaw:=atan2(robot.heading.x,-robot.heading.z)
		var steer:=clampf(wrapf(desired-yaw,-PI,PI)*1.5,-.72,.72)
		var drive:=.46 if route=="bank" else .39
		robot.set_intent(drive,steer,false,false)
		robot.set_slide_intent(route!="bank" and p.z<-55 and p.z>-78.0)
		await physics_frame
		s=robot.motion_snapshot()
		peak=maxf(peak,s.speed);lowest=minf(lowest,s.position.y)
		max_step=maxf(max_step,previous.distance_to(s.position));previous=s.position
		grind+=int(s.grind and s.grind_surface=="condensate_spillway_rail")
		slide+=int(s.slide)
		if route=="rail" and s.position.z<-70 and s.position.z>-77.8 and robot.slide_intent and s.grounded and not s.grind:cleared_while_held+=1
		if s.grind:invalid+=int(not s.grounded or s.grind_surface!="condensate_spillway_rail")
		for body in robot.wheel.get_colliding_bodies():
			if str(body.name).begins_with("SpillBank"):bank+=1
			if str(body.name)=="SpillRail":rail+=1
			if str(body.name)=="SpillUndertray":tray+=1
			if str(body.name)=="SpillBasin":basin+=1
		end_tick=i
		if i%180==0:print("TRACE ",route," ",i," ",s.position," ",s.speed," ",s.grind," ",s.grind_surface)
		if "spill_exit" in markers:break
		if s.position.y<-10 or absf(s.position.x)>17:break
	var result={"route":route,"markers":markers.duplicate(),"peak":peak,"bank":bank,"rail":rail,"tray":tray,"basin":basin,"cleared_while_held":cleared_while_held,"slide":slide,"grind":grind,"invalid_grind":invalid,"max_step":max_step,"low":lowest,"start":str(start),"end":str(previous),"ticks":end_tick,"hops":robot.hop_count}
	room.queue_free();await ticks(3)
	return result
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual native Rapier")
	var b:=await traverse("bank")
	var r:=await traverse("rail")
	var t:=await traverse("tray")
	print("SPILLWAY ",JSON.stringify([b,r,t]))
	check(b.markers==["spill_entry","spill_bank","spill_rejoin","spill_exit"] and b.bank>50 and b.grind==0 and b.basin>30,"actual descending swept-bank route from service exit")
	check(r.markers==["spill_entry","spill_rail","spill_rejoin","spill_exit"] and r.grind>25 and r.rail>30 and r.basin>30,"continuous supported native grind line and physical exit")
	check(t.markers==["spill_entry","spill_undertray","spill_rejoin","spill_exit"] and t.tray>40 and t.grind==0 and t.basin>30,"misaligned entry drops to lower tray and recovers at basin")
	check(r.cleared_while_held>30,"native grind clears on real supported exit while still holding slide")
	for a in [b,r,t]:
		check(a.hops==0 and a.invalid_grind==0 and a.max_step<.5,"no jump, stale grind or actor relocation on "+a.route)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
