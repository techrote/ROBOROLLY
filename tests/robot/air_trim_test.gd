extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print("AIR ", "PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func setup()->Node3D:
	var room:=Node3D.new();root.add_child(room)
	var floor:=StaticBody3D.new();room.add_child(floor);floor.position.y=-.2
	var box:=BoxShape3D.new();box.size=Vector3(60,.4,100)
	var col:=CollisionShape3D.new();col.shape=box;floor.add_child(col)
	var r=Rolly.instantiate();r.position=Vector3(0,.66,24);room.add_child(r)
	return room
func center(r:Node3D)->Vector3:
	return (r.chassis.global_position*r.chassis.mass+r.wheel.global_position*r.wheel.mass)/(r.chassis.mass+r.wheel.mass)
func trial(steer:float,brake:=false)->Dictionary:
	var room:=setup();var r:Node3D=room.get_child(1);await ticks(90)
	r.set_intent(.75,0,true,false);await ticks(60)
	var charge:float=r.charge;var start:=center(r)
	r.set_intent(.75,0,false,false)
	var entered:=false;var landed:=false;var trim_ticks:=0;var invalid:=0;var duration:=0;var peak:=0.0;var max_perp:=0.0;var start_speed:=0.0
	var end:=start
	for i in 110:
		await physics_frame
		var s:Dictionary=r.motion_snapshot();var a:Vector3=s.get("air_trim",Vector3.ZERO)
		if not entered and not s.grounded and r.hop_count==1 and r.wheel.get_contact_count()==0:
			entered=true;start_speed=Vector2(s.velocity.x,s.velocity.z).length();r.set_intent(.75,steer,false,brake)
		if entered:
			if s.grounded:
				landed=true;end=center(r);break
			duration+=1;peak=maxf(peak,center(r).y-start.y)
			if a.length()>.0001:
				trim_ticks+=1
				invalid+=int(s.grounded or s.brake or absf(a.y)>.00001 or a.length()>4.8001)
				max_perp=maxf(max_perp,absf(s.get("air_trim_along",0.0)))
	if not landed:end=center(r)
	r.clear_intent();await ticks(3)
	var cleared:bool=r.motion_snapshot().get("air_trim",Vector3.ZERO).length()==0.0
	var result={"x":end.x-start.x,"z":end.z-start.z,"charge":charge,"hop":r.hop_count,"landed":landed,"duration":duration,"apex":peak,"trim":trim_ticks,"invalid":invalid,"max_along_same_tick":max_perp,"start_speed":start_speed,"cleared":cleared}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","native backend")
	var neutral:=await trial(0.0);var left:=await trial(-1.0);var right:=await trial(1.0);var brake:=await trial(1.0,true)
	print("AIR RECEIPT ",JSON.stringify({"neutral":neutral,"left":left,"right":right,"brake":brake}))
	for a in [neutral,left,right,brake]:
		check(a.hop==1 and a.landed and a.duration>10 and a.charge>.9 and a.cleared,"physical single hop and landing; clear intent")
	check(neutral.trim==0 and brake.trim==0,"neutral and brake never trim")
	check(left.trim>15 and right.trim>15 and left.invalid==0 and right.invalid==0 and left.max_along_same_tick<.00001 and right.max_along_same_tick<.00001,"only unsupported bounded no-lift trim")
	check(left.x<neutral.x-.2 and right.x>neutral.x+.2,"opposing input produces actual lateral landing correction")
	check(absf(left.apex-neutral.apex)<.15 and absf(right.apex-neutral.apex)<.15 and abs(left.duration-neutral.duration)<8 and abs(right.duration-neutral.duration)<8,"no added jump lift or sustained airtime")
	check(absf(left.z-neutral.z)<1.0 and absf(right.z-neutral.z)<1.0,"forward progress retained without air thrust")
	print("AIR RESULT ",good,"/",good+bad);quit(1 if bad else 0)

