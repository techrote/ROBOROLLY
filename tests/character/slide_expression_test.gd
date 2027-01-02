extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
const Shell=preload("res://character/rolly_shell.tscn")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","native backend")
	var body:=StaticBody3D.new();root.add_child(body);body.position=Vector3(0,-.25,0)
	var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(90,.5,130);col.shape=box;body.add_child(col)
	var r=Robot.instantiate();r.position=Vector3(0,.66,30);root.add_child(r)
	await ticks(90)
	var cm:float=r.chassis.mass;var wm:float=r.wheel.mass;var rid:RID=r.chassis.get_rid();var wrid:RID=r.wheel.get_rid();var axle:Node=r.axle
	var costume=Shell.instantiate();check(costume.attach_to(r),"native cosmetic attachment")
	costume.set_process(false)
	var ear:Node3D=costume.get_node("FeltShell/ShellRegion_crown/FeltTabLeft")
	var eye:Node3D=costume.get_node("FeltShell/ShellRegion_face/EyeLeft")
	r.set_slide_intent(true);await ticks(2)
	for i in 20:costume._process(1.0/60)
	check(not r.motion_snapshot().slide and costume.cosmetic_snapshot().slide_brace==0,"ordinary stationary held intent produces no brace")
	r.set_slide_intent(false);r.set_intent(1,0,false,false)
	await ticks(125)
	for i in 20:costume._process(1.0/60)
	var ordinary:Dictionary=r.motion_snapshot()
	check(ordinary.grounded and ordinary.speed>2 and not ordinary.slide and costume.cosmetic_snapshot().slide_brace==0 and absf(ear.rotation.x-clampf(ordinary.speed*.028,0,.22))<.001,"normal actual drive keeps old tab animation")
	r.set_slide_intent(true)
	var supported:=0
	for i in 40:
		await physics_frame
		costume._process(1.0/60)
		supported+=int(r.motion_snapshot().grounded and r.motion_snapshot().slide)
	var s:Dictionary=r.motion_snapshot()
	var brace:float=costume.cosmetic_snapshot().slide_brace
	var delta:float=ear.rotation.x-clampf(s.speed*.028,0,.22)
	var blink:float=eye.scale.y
	check(supported>30 and brace>.99 and absf(delta-.32)<.001 and blink<.90,"actual supported moving slide visibly tucks tabs and squints")
	r.set_intent(0,0,false,true);await ticks(2)
	costume._process(1.0/60);var release:float=costume.cosmetic_snapshot().slide_brace
	for i in 20:
		await physics_frame
		costume._process(1.0/60)
	var after:Dictionary=r.motion_snapshot()
	check(after.brake and not after.slide and release>0 and release<1 and costume.cosmetic_snapshot().slide_brace==0 and absf(ear.rotation.x-clampf(after.speed*.028,0,.22))<.001,"authoritative brake restores relaxed tabs smoothly")
	check(r.chassis.mass==cm and r.wheel.mass==wm and r.chassis.get_rid()==rid and r.wheel.get_rid()==wrid and r.axle==axle and costume.find_children("*","CollisionShape3D",true,false).is_empty(),"physical actor identity and masses unchanged; costume noncolliding")
	costume.set_under_shell_preview(true);check(not costume.get_node("FeltShell").visible and costume.get_node("UnderShellPreview").visible,"existing hidden preview remains isolated")
	print("BRACE ",JSON.stringify({"ordinary_speed":ordinary.speed,"supported_ticks":supported,"brace":brace,"tab_delta_rad":delta,"eye_scale_y":blink,"brake_first_relax":release,"brake_final_relax":costume.cosmetic_snapshot().slide_brace,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
