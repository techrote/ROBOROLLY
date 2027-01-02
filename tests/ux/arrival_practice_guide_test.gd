extends SceneTree
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
const Camera=preload("res://camera/rolly_camera.gd")
const Hud=preload("res://ui/room_hud.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func snap(h:Node)->Dictionary:
	h.refresh();return h.display_snapshot()
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native Rapier")
	var room=Room.instantiate();root.add_child(room)
	var r=Robot.instantiate();r.transform=room.spawn_transform();room.add_child(r)
	var challenge=Challenge.new();root.add_child(challenge);check(challenge.bind(room,r),"native actor bound to actual scoring challenge")
	var camera=Camera.new();room.add_child(camera);camera.bind(r)
	var hud=Hud.new();room.add_child(hud);hud.bind(r,challenge,room,camera)
	var legacy=Hud.new();room.add_child(legacy);legacy.bind(r,challenge)
	await ticks(80)
	var initial:Dictionary=challenge.status_snapshot();var approach:=snap(hud);var approach_legacy:=snap(legacy)
	camera.orbit(Vector2(PI/.006,0));var approach_flip:=snap(hud);camera.orbit(Vector2(PI/.006,0))
	r.set_intent(-.8,0,false,false)
	var support:=0;var ground:Dictionary={}
	for i in 220:
		await physics_frame
		for body in r.wheel.get_colliding_bodies():
			if is_instance_valid(body) and r.grounded and str(body.name).begins_with("ArrivalPractice"):support+=1
		if support>=12:ground=snap(hud);break
	camera.orbit(Vector2(PI/.006,0));var practice_flip:=snap(hud);camera.orbit(Vector2(PI/.006,0))
	var older:=snap(legacy);var same:=true
	for k in ground:
		if k!="detail":same=same and ground[k]==older[k]
	check(support>=12 and challenge.status_snapshot()==initial and same and not ground.practice_visible,"actual short rear support with untouched earned/locked state and legacy display fields")
	r.set_intent(0,0,false,true);await ticks(60);r.set_intent(.65,0,false,false)
	for i in 400:
		await physics_frame
		if challenge.status_snapshot().phase=="RUNNING":break
	await ticks(5)
	var running:=snap(hud);var running_legacy:=snap(legacy)
	check(challenge.status_snapshot().phase=="RUNNING" and running==running_legacy and running.detail.contains("Climb to crest"),"actual forward arrival restores ordinary timed HUD exactly")
	if "--stock" in OS.get_cmdline_user_args():
		check(approach==approach_legacy and approach.detail.contains("Roll through arrival") and ground==older,"stock lacks actual pre-course guidance")
	else:
		check(approach.detail.contains("Practice slope: Back") and approach.detail.contains("Start: Ahead") and approach_flip.detail.contains("Practice slope: Ahead") and approach_flip.detail.contains("Start: Back"),"ordinary spawn now offers distinct camera-relative discovery and start")
		check(ground.detail.contains("UNTIMED SLOPE") and ground.detail.contains("Return to start: Ahead") and practice_flip.detail.contains("Return to start: Back"),"actual supported practice identifies untimed return and camera flip")
	print("ARRIVAL_GUIDE ",JSON.stringify({"approach":approach,"approach_flip":approach_flip,"practice":ground,"practice_flip":practice_flip,"running":running,"support":support,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
