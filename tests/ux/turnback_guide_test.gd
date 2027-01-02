extends SceneTree
const Entry=preload("res://core/play_room.gd")
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Camera=preload("res://camera/rolly_camera.gd")
const Hud=preload("res://ui/room_hud.gd")
const Guide=preload("res://ui/turnback_guide.gd")
const Fixture=preload("res://tests/ux/canopy_native_receipts_2040.json")
var good:=0
var bad:=0
class Sample:
	extends Node
	var state:Dictionary={}
	func status_snapshot()->Dictionary:return state.duplicate(true)
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print("TURNBACK_GUIDE ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func key(k:int,pressed:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()
func probe(pos:Vector3,kind:String)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	var robot=Robot.instantiate();robot.position=pos;room.add_child(robot);room.bind_actor(robot.chassis)
	var camera=Camera.new();room.add_child(camera);camera.bind(robot)
	var sample:=Sample.new();sample.state=Fixture.data.earned.duplicate(true);room.add_child(sample)
	var hud=Hud.new();room.add_child(hud);hud.bind(robot,sample,room,camera)
	var legacy=Hud.new();room.add_child(legacy);legacy.bind(robot,sample)
	var found:Dictionary={};var old_display:Dictionary={};var supports:Array[String]=[];var at:=Vector3.INF
	for i in 55:
		await physics_frame;hud.refresh()
		var d:Dictionary=hud.display_snapshot()
		if d.turnback_kind==kind:
			found=d;legacy.refresh();old_display=legacy.display_snapshot();at=robot.chassis.global_position
			for b:Node3D in robot.wheel.get_colliding_bodies():supports.append(str(b.name))
			break
	var unchanged:bool=not found.is_empty() and not old_display.turnback_visible and old_display.canopy.contains("Offset Hop") and old_display.spillway.contains("Rail Grind")
	for k:String in ["headline","detail","charge","controls","motion","spillway","spillway_visible","canopy","canopy_visible"]:
		unchanged=unchanged and found.get(k)==old_display.get(k)
	var turned:=""
	if not found.is_empty():
		camera.orbit(Vector2(PI/.006,0));hud.refresh();turned=hud.display_snapshot().turnback_bearing
	var result:={"kind":kind,"shown":found.get("turnback",""),"bearing":found.get("turnback_bearing",""),"reversed":turned,"physical_pos":str(at),"supports":supports,"original_receipts":unchanged,"same_fixture":sample.state==Fixture.data.earned}
	room.queue_free();await ticks(3);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native Rapier")
	var entry=Entry.new();root.add_child(entry);await ticks(30)
	var initial:Dictionary=entry.hud.display_snapshot()
	check(entry.ready_ok and not initial.turnback_visible and initial.turnback.is_empty(),"ordinary main spawn hides distant optional practice")
	var old:Node=entry.robot
	key(KEY_F,true);await ticks(2);key(KEY_F,false)
	key(KEY_R,true);await ticks(6);key(KEY_R,false);await ticks(3)
	var fresh:Dictionary=entry.hud.display_snapshot()
	check(entry.robot!=old and entry.ready_ok and not fresh.turnback_visible and fresh.turnback.is_empty(),"ordinary F/R rebind clears optional guide")
	check(fresh.controls==initial.controls and not fresh.spillway_visible and not fresh.canopy_visible,"original unearned UI and bindings unchanged")
	entry.queue_free();await ticks(3)
	var cases:Array=[[Vector3(0,-6.74,-125.5),"NEARBY"],[Vector3(1.5,-7.05,-133),"CHOICE"],[Vector3(10,-8.65,-150),"HIGH RIM"],[Vector3(10,-9.7,-145.5),"LOW APRON"],[Vector3(18.5,-7.5,-136.5),"RETURN"],[Vector3(18.1,-7.0,-128.4),"RETURN"],[Vector3(10,-6.65,-126.5),"REJOIN"]]
	for item:Array in cases:
		var r:=await probe(item[0],item[1]);print("TURNBACK_GUIDE_NATIVE ",JSON.stringify(r))
		check(not r.shown.is_empty() and r.shown.contains("UNTIMED PRACTICE") and not r.shown.contains("COMPLETE") and not r.supports.is_empty(),"actual physical support "+item[1]+" shows non-scored contextual guide")
		check(r.original_receipts and r.same_fixture,"existing actual retained three-stage receipt unchanged "+item[1])
		check(not r.bearing.is_empty() and not r.reversed.is_empty() and r.bearing!=r.reversed,"camera orbit changes read-only screen-relative bearing "+item[1])
	var room=Room.instantiate();root.add_child(room);await ticks(2)
	var markers:Dictionary=room.marker_positions()
	check(Guide.suggest(Vector3(10,-9,-150),false,["TurnbackRim06"],markers,Vector3.FORWARD,Vector3.RIGHT).is_empty(),"airborne cannot claim rim support")
	check(Guide.suggest(Vector3(0,-6,-125),true,["CanopyEnd"],{},Vector3.FORWARD,Vector3.RIGHT).is_empty(),"missing authored markers hide guide")
	check(Guide.suggest(Vector3(0,-6,-117),true,["CanopyEnd"],markers,Vector3.FORWARD,Vector3.RIGHT).is_empty(),"far previous deck no premature guide")
	check(Guide.suggest(Vector3(10,-9,-150),true,["CanopyCatch"],markers,Vector3.FORWARD,Vector3.RIGHT).is_empty(),"ordinary unrelated support cannot claim bowl")
	room.queue_free()
	print("TURNBACK_GUIDE_RESULT ",good,"/",good+bad);quit(1 if bad else 0)
