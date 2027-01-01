extends SceneTree
## Actual normal main scene, input events only, no direct actor intent or relocation.
var count:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	count+=1;failed+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func key(code:int,down:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e)
func axis(a:int,v:float)->void:
	var e:=InputEventJoypadMotion.new();e.device=0;e.axis=a;e.axis_value=signf(v)*(.18+.82*absf(v)) if absf(v)>.001 else 0.0
	Input.parse_input_event(e)
func run()->void:
	if DisplayServer.get_name().to_lower()!="headless":quit(2);return
	var scene:=load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	var boot=scene.instantiate();root.add_child(boot);current_scene=boot
	await ticks(3)
	if "--expect-refusal" in OS.get_cmdline_user_args():
		check(not boot.admitted and not is_instance_valid(boot.entry) and boot.get_node_or_null("PlayableRoom")==null,"unverified native runtime refused")
		quit(1 if failed else 0);return
	check(boot.admitted and boot.receipt.verified_rapier and not boot.receipt.graphical_vulkan,"actual admitted headless Rapier main")
	if not boot.admitted:quit(2);return
	var e=boot.entry
	var old_id:int=e.robot.get_instance_id()
	var world_id:int=e.room.get_instance_id()
	var camera_id:int=e.camera.get_instance_id()
	await ticks(60)
	check(e.challenge.status_snapshot().phase=="ARMED" and e.challenge.status_snapshot().ticks==0 and e.robot.motion_snapshot().grounded,"stationary actual spawn no timing")
	key(KEY_W,true);await ticks(90);key(KEY_W,false);await ticks(2)
	check(e.challenge.status_snapshot().phase=="RUNNING" and e.robot.chassis.global_position.z<3.5,"ordinary keyboard starts actual challenge")
	var done:Dictionary={}
	var max_y:float=0.0
	var gutter_contacts:=0
	for i in 1600:
		var s:Dictionary=e.robot.motion_snapshot()
		var pos:Vector3=s.position
		var target_x:=0.0 if pos.z>=-3 else (-3.8 if pos.z<-15 and pos.z>-30 else -3.2)
		var desired:=atan2(target_x-pos.x,6.5)
		var power:=.60
		axis(JOY_AXIS_LEFT_X,sin(desired)*power)
		axis(JOY_AXIS_LEFT_Y,-cos(desired)*power)
		await physics_frame
		max_y=maxf(max_y,pos.y)
		for b in e.robot.wheel.get_colliding_bodies():
			if str(b.name).begins_with("Gutter"):gutter_contacts+=1
		done=e.challenge.status_snapshot()
		if done.phase in ["FINISHED","INVALID"] or pos.y<-6:break
	axis(JOY_AXIS_LEFT_X,0);axis(JOY_AXIS_LEFT_Y,0)
	print("INTEGRATED_ROUTE ",JSON.stringify(done)," max_y=",max_y," contacts=",gutter_contacts)
	check(done.phase=="FINISHED" and done.result.get("route","")=="GUTTER" and gutter_contacts>0 and max_y>1.8,"actual ordinary analog input climbs and finishes physical gutter")
	await ticks(2)
	check(e.hud.display_snapshot().headline.begins_with("FINISHED") and e.hud.display_snapshot().detail.contains("Gutter"),"HUD actual completed route")
	key(KEY_SPACE,true);await ticks(5);key(KEY_R,true);await ticks(4);key(KEY_R,false)
	check(e.robot.get_instance_id()!=old_id and not is_instance_id_valid(old_id) and e.room.get_instance_id()==world_id and e.camera.get_instance_id()==camera_id,"R swaps one actor only, retains world/camera")
	check(e.challenge.status_snapshot().phase=="ARMED" and e.challenge.status_snapshot().run_id==2 and e.challenge.status_snapshot().ticks==0 and e.challenge.status_snapshot().result.is_empty() and e.challenge.status_snapshot().best_ticks==done.best_ticks,"fresh session run preserves prior actual best only")
	check(e.robot.chassis.global_position.distance_to(e.room.spawn_transform().origin)<.3 and not e.robot.jump_intent and e.robot.hop_count==0 and e.costume.get_parent()==e.robot.visual_anchor and e.camera.global_transform.is_finite(),"new physical spawn and attached costume, held hop cleared")
	key(KEY_SPACE,false);key(KEY_W,true);await ticks(115);key(KEY_W,false);await ticks(3)
	check(e.challenge.status_snapshot().phase=="RUNNING" and e.robot.chassis.global_position.z<3.5 and e.hud.display_snapshot().headline.begins_with("RUNNING"),"ordinary input works after retry")
	print("ROBOROLLY_INTEGRATION_RESULT ",count-failed,"/",count)
	quit(1 if failed else 0)

