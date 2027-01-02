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
func probe(at:Vector3)->Dictionary:
	var room=Room.instantiate();root.add_child(room)
	# Native fixture starts on an actual authored support; never move pose.
	var r=Robot.instantiate();r.position=at;room.add_child(r)
	var c=Challenge.new();room.add_child(c);c.bind(room,r)
	var camera=Camera.new();room.add_child(camera);camera.bind(r)
	var h=Hud.new();room.add_child(h);h.bind(r,c,room,camera)
	var legacy=Hud.new();room.add_child(legacy);legacy.bind(r,c)
	await ticks(80)
	var actual:Array[String]=[]
	for b in r.wheel.get_colliding_bodies():
		if is_instance_valid(b):actual.append(str(b.name))
	var before:=snap(h);var old:=snap(legacy);camera.orbit(Vector2(PI/.006,0));var flipped:=snap(h)
	var same:=true
	for k in before:
		if k!="detail":same=same and before[k]==old[k] and flipped[k]==old[k]
	var result={"detail":before.detail,"flip":flipped.detail,"legacy":old.detail,"same":same,"phase":c.status_snapshot().phase,"practice":before.practice_visible,"support":actual,"grounded":r.grounded,"position":str(r.chassis.global_position)}
	room.queue_free();await ticks(4);return result
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var side:=await probe(Vector3(7.55,.66,6.0));var track:=await probe(Vector3(10,.66,7.65));var approach:=await probe(Vector3(0,.66,6));var slope:=await probe(Vector3(0,.88,12))
	print("DRUM_GUIDE ",JSON.stringify({"side":side,"track":track,"approach":approach,"slope":slope}))
	if "--stock" in OS.get_cmdline_user_args():
		check(side.detail.contains("Roll through arrival") and track.detail.contains("Roll through arrival"),"stock distinct actual drum bay support incorrectly gives generic start cue")
	else:
		check(side.detail.contains("UNTIMED DRUM") and side.detail.contains("Exit lane: Left") and side.flip.contains("Exit lane: Right"),"actual clear side lane gives safe camera-relative return")
		check(track.detail.contains("UNTIMED DRUM") and track.detail.contains("Return via open side lane") and track.flip==track.detail,"actual guide-beam track avoids misleading direct shortcut arrow")
	check(side.grounded and track.grounded and side.support.has("DrumBayFloor") and track.support.has("DrumBayFloor") and side.phase=="ARMED" and track.phase=="ARMED" and side.same and track.same and not side.practice and not track.practice,"actual native support and no progress/mode or other HUD mutation")
	check(approach.detail.contains("Practice slope: Back | Start: Ahead") and slope.detail.contains("UNTIMED SLOPE") and slope.flip.contains("Return to start: Back"),"existing fresh arrival and rear slope cues unchanged")
	print("RESULT ",checks-failures,"/",checks);quit(1 if failures else 0)
