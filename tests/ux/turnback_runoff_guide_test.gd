extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Camera=preload("res://camera/rolly_camera.gd")
const Hud=preload("res://ui/room_hud.gd")
const Guide=preload("res://ui/turnback_guide.gd")
const Fixture=preload("res://tests/ux/canopy_native_receipts_2040.json")
var checks:=0
var failures:=0
class Sample:
	extends Node
	var state:Dictionary={}
	func status_snapshot()->Dictionary:return state.duplicate(true)
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func probe(pos:Vector3,prefix:String)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.position=pos;room.add_child(r);room.bind_actor(r.chassis)
	var camera=Camera.new();room.add_child(camera);camera.bind(r)
	var sample=Sample.new();sample.state=Fixture.data.earned.duplicate(true);sample.state.practice={"available":true,"active":true,"pending":false};room.add_child(sample)
	var hud=Hud.new();room.add_child(hud);hud.bind(r,sample,room,camera)
	var legacy=Hud.new();room.add_child(legacy);legacy.bind(r,sample)
	var first:Dictionary={};var supports:Array[String]=[];var actual_pos:=Vector3.INF
	var same:=false
	for i in 70:
		await physics_frame
		if not r.grounded:continue
		supports.clear()
		for body in r.wheel.get_colliding_bodies():
			if is_instance_valid(body):supports.append(str(body.name))
		var actual:=false
		for id in supports:actual=actual or id.begins_with(prefix)
		if not actual:continue
		hud.refresh();legacy.refresh();first=hud.display_snapshot();actual_pos=r.chassis.global_position
		var old:Dictionary=legacy.display_snapshot();same=true
		for k in ["headline","detail","charge","controls","motion","spillway","spillway_visible","canopy","canopy_visible","practice","practice_visible"]:same=same and first[k]==old[k]
		break
	var flipped:Dictionary={}
	if not first.is_empty():
		camera.orbit(Vector2(PI/.006,0));hud.refresh();flipped=hud.display_snapshot()
	var actual={"kind":first.get("turnback_kind",""),"bearing":first.get("turnback_bearing",""),"text":first.get("turnback",""),"flipped":flipped.get("turnback_bearing",""),"pos":str(actual_pos),"supports":supports.duplicate(),"score_and_practice_same":same,"fixture_same":sample.state.result==Fixture.data.earned.result and sample.state.canopy==Fixture.data.earned.canopy}
	room.queue_free();await ticks(4);return actual
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var a:=await probe(Vector3(10,-7.45,-155.0),"TurnbackRimRunoff")
	var b:=await probe(Vector3(10,-8.5,-150.0),"TurnbackRim")
	var c:=await probe(Vector3(10,-9.45,-145.5),"TurnbackApron")
	print("GUIDE ",JSON.stringify({"runoff":a,"rim":b,"apron":c}))
	if "--stock" in OS.get_cmdline_user_args():
		check(a.kind=="HIGH RIM" and a.bearing=="right" and a.flipped=="left","stock runoff misclassified as ordinary high rim")
	else:
		check(a.kind=="OUTER RUNOFF" and a.bearing=="back-right" and a.flipped=="ahead-left" and a.text.contains("Steer inward"),"actual runoff guides inward-forward merge and camera flip")
	check(b.kind=="HIGH RIM" and b.bearing=="right" and b.flipped=="left","ordinary high rim unchanged")
	check(c.kind=="LOW APRON" and c.bearing=="right" and c.flipped=="left","inside apron unchanged")
	check(a.score_and_practice_same and b.score_and_practice_same and c.score_and_practice_same and a.fixture_same and b.fixture_same and c.fixture_same,"same existing earned receipts and explicit unranked practice display")
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var markers:Dictionary=room.marker_positions()
	var outside:=Vector3(10,-8,-155)
	check(Guide.suggest(outside,false,["TurnbackRimRunoff05"],markers,Vector3.FORWARD,Vector3.RIGHT).is_empty(),"unsupported airborne suppresses runoff cue")
	check(Guide.suggest(outside,true,["CanopyEnd"],markers,Vector3.FORWARD,Vector3.RIGHT).is_empty(),"unrelated support cannot fabricate runoff")
	room.queue_free();await ticks(2)
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
