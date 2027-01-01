extends SceneTree
const Entry=preload("res://core/play_room.gd")
const Hud=preload("res://ui/room_hud.gd")
var good:=0
var bad:=0
class Sample:
	extends Node
	var state:Dictionary={}
	func status_snapshot()->Dictionary:return state.duplicate(true)
func check(ok:bool,msg:String)->void:
	print("UX2000 ","PASS " if ok else "FAIL ",msg)
	good+=int(ok);bad+=int(not ok)
func ticks(n:int)->void:
	for i in n:await physics_frame
func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=code;e.pressed=pressed;Input.parse_input_event(e)
func pad(button:int,pressed:bool,device:=0)->void:
	var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=pressed;Input.parse_input_event(e)
func _initialize()->void:run.call_deferred()
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","native backend")
	var entry=Entry.new();root.add_child(entry);await ticks(30)
	check(entry.ready_ok and not entry.hud.display_snapshot().spillway_visible,"normal composition; unearned spillway hidden")
	key(KEY_C,true);await ticks(4)
	check(entry.robot.slide_intent and not entry.robot.sliding,"stationary held C requests but no false slide")
	key(KEY_W,true)
	var slide:=0;var visible:=0;var illegal:=0
	for i in 130:
		await physics_frame
		var s:Dictionary=entry.robot.motion_snapshot()
		entry.hud.refresh()
		if s.slide:
			slide+=1;visible+=int(entry.hud.display_snapshot().motion.begins_with("SLIDE") or entry.hud.display_snapshot().motion.begins_with("GRIND"))
			illegal+=int(not s.grounded)
	check(slide>0 and visible==slide and illegal==0,"ordinary W+C engages physical supported slide, HUD reflects same sample "+str(slide))
	key(KEY_C,false);await ticks(3)
	check(not entry.robot.slide_intent and not entry.robot.sliding,"release C clears actual slide")
	pad(JOY_BUTTON_X,true);await ticks(3)
	check(entry.robot.slide_intent,"pad X held")
	pad(JOY_BUTTON_X,false,1);await ticks(3)
	check(entry.robot.slide_intent,"other pad cannot release active input")
	pad(JOY_BUTTON_X,false);await ticks(3)
	check(not entry.robot.slide_intent,"active pad X release")
	key(KEY_C,true);key(KEY_SHIFT,true);await ticks(3)
	check(entry.robot.slide_intent and entry.robot.brake_intent and not entry.robot.sliding,"brake authoritative")
	entry.controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT);await ticks(3)
	check(not entry.robot.slide_intent and not entry.robot.brake_intent and entry.robot.drive_intent==0.0,"focus clears all actual intent")
	key(KEY_C,true);await ticks(2)
	entry.controls.bind(entry.robot,entry.camera,entry.challenge);await ticks(2)
	check(not entry.robot.slide_intent,"rebind clears")
	key(KEY_C,true);key(KEY_R,true);await ticks(6);key(KEY_R,false)
	check(not entry.robot.slide_intent and entry.ready_ok,"ordinary retry clears; fresh composed actor")
	# Read-only presenter fixture only: no simulated scoring or route replay.
	var fixture:=Sample.new();root.add_child(fixture)
	var hud:=Hud.new();root.add_child(hud);hud.bind(entry.robot,fixture)
	fixture.state={"phase":"FINISHED","ticks":600,"hint":"Roll ahead","result":{"route":"GUTTER","ticks":600},"best_ticks":{"GUTTER":570},"spillway":{"phase":"AVAILABLE","ticks":0}}
	hud.refresh();var a:Dictionary=hud.display_snapshot()
	check(a.headline.contains("10.00s") and a.detail.contains("Greenhouse complete") and a.spillway.contains("AVAILABLE"),"earned optional available separate from greenhouse")
	fixture.state.spillway={"phase":"RUNNING","ticks":105,"distance":12.3};fixture.state.hint="Choose swept bank"
	hud.refresh();var b:Dictionary=hud.display_snapshot()
	check(a.headline==b.headline and b.spillway.contains("1.75s") and b.spillway.contains("12.3") and b.spillway.contains("Choose swept bank"),"independent running timer and hint")
	fixture.state.spillway={"phase":"FINISHED","ticks":240,"result":{"route":"RAIL_GRIND","ticks":240},"best_ticks":{"RAIL_GRIND":210}}
	hud.refresh();var c:Dictionary=hud.display_snapshot()
	check(a.headline==c.headline and a.detail==c.detail and c.spillway.contains("4.00s") and c.spillway.contains("3.50s") and c.spillway.contains("Rail Grind"),"independent result/PB; original unchanged")
	fixture.state.spillway={"phase":"INVALID","ticks":111};fixture.state.hint="Missing physical branch"
	hud.refresh();check(hud.display_snapshot().spillway.contains("INVALID") and hud.display_snapshot().spillway.contains("Missing physical branch"),"invalid optional explicit")
	fixture.state.spillway={"phase":"LOCKED","ticks":0};hud.refresh()
	check(not hud.display_snapshot().spillway_visible and hud.display_snapshot().spillway.is_empty(),"locked clears previous text")
	print("UX2000 RESULT ",good,"/",good+bad);quit(1 if bad else 0)

