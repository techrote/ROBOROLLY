extends Node3D
## Composition only: world owns spawn, robot owns movement, gameplay owns scoring.
const Room=preload("res://world/greenhouse_room.tscn")
const Robot=preload("res://robot/rolly.tscn")
const Costume=preload("res://character/rolly_shell.tscn")
const Challenge=preload("res://gameplay/room_challenge.gd")
const Camera=preload("res://camera/rolly_camera.gd")
const Controls=preload("res://input/rolly_input.gd")
const Hud=preload("res://ui/room_hud.gd")
var room:Node3D
var robot:Node3D
var costume:Node3D
var challenge:Node
var camera:Camera3D
var controls:Node
var hud:CanvasLayer
var ready_ok:=false
var _pending:=0
func _ready()->void:
	# A simple original daylight rig. GPU appearance is not qualified by headless.
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#243c38")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d6e6c9")
	env.environment.ambient_light_energy=.5
	add_child(env)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-49,-29,0)
	key.light_color=Color("#fff2cf")
	key.light_energy=1.65
	key.shadow_enabled=true
	add_child(key)
	room=Room.instantiate();room.name="GreenhouseRoom";add_child(room)
	challenge=Challenge.new();challenge.name="RoomChallenge";add_child(challenge)
	camera=Camera.new();camera.name="ChaseCamera";camera.near=.08;add_child(camera)
	controls=Controls.new();controls.name="Controls";add_child(controls)
	hud=Hud.new();hud.name="HUD";add_child(hud)
	controls.set_enabled(false)
	robot=_create_robot()
	if not challenge.bind(room,robot):
		push_error("ROBOROLLY: challenge admission failed");return
	challenge.restart_requested.connect(_queue_retry)
	challenge.practice_restart_requested.connect(_queue_practice_retry)
	ready_ok=_bind_view()
	controls.set_enabled(ready_ok)
func _create_robot(practice_spawn:Variant=null)->Node3D:
	var a=Robot.instantiate()
	a.transform=room.spawn_transform() if practice_spawn==null else global_transform.affine_inverse()*practice_spawn
	add_child(a,true)
	return a
func _bind_view()->bool:
	costume=Costume.instantiate()
	if not costume.attach_to(robot):
		costume.free();costume=null;return false
	if not camera.bind(robot):return false
	camera.make_current()
	if not controls.bind(robot,camera,challenge):return false
	hud.bind(robot,challenge,room,camera)
	return true
func _queue_retry(token:int)->void:
	if _pending!=0:return
	_pending=token
	controls.set_enabled(false)
	_restart.call_deferred(token)
func _restart(token:int)->void:
	if token!=_pending:return
	var old:=robot
	var candidate:=_create_robot()
	if not challenge.accept_restart(token,room,candidate):
		remove_child(candidate);candidate.queue_free()
		push_error("ROBOROLLY: restart refused; input remains disabled")
		return
	# Both actors existed only within this deferred callback, never across
	# a physics frame. Old shell and joint are owned by the old root.
	remove_child(old);old.queue_free()
	robot=candidate
	ready_ok=_bind_view()
	_pending=0
	controls.set_enabled(ready_ok)



func _queue_practice_retry(token:int)->void:
	if _pending!=0:return
	_pending=token
	controls.set_enabled(false)
	_restart_practice.call_deferred(token)
func _restart_practice(token:int)->void:
	if token!=_pending:return
	var spawn:Variant=challenge.practice_spawn_transform(token)
	if spawn==null:
		challenge.cancel_practice_retry(token);_pending=0;controls.set_enabled(ready_ok);return
	var old:=robot
	var candidate:=_create_robot(spawn)
	if not challenge.accept_practice_restart(token,room,candidate):
		remove_child(candidate);candidate.queue_free()
		challenge.cancel_practice_retry(token);_pending=0;controls.set_enabled(ready_ok);return
	remove_child(old);old.queue_free()
	robot=candidate
	ready_ok=_bind_view()
	_pending=0
	controls.set_enabled(ready_ok)
