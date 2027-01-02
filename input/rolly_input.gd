extends Node
## Physical input events, no global InputMap mutation.
var _robot:Node
var _camera:Camera3D
var _challenge:Node
var _keys:Dictionary={}
var _buttons:Dictionary={}
var _axes:Dictionary={}
var _orbiting:=false
var _pad:=-1
var _enabled:=true
func bind(robot:Node,camera:Camera3D,challenge:Node=null)->bool:
	if not is_instance_valid(robot) or not robot.has_method("set_intent") or not is_instance_valid(camera) or not camera.has_method("forward_flat"):return false
	clear_actions()
	_robot=robot;_camera=camera;_challenge=challenge
	return true
func clear_actions()->void:
	_keys.clear();_buttons.clear();_axes.clear();_orbiting=false;_pad=-1
	if is_instance_valid(_robot):_robot.clear_intent()
func set_enabled(value:bool)->void:
	_enabled=value
	if not value:clear_actions()
func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_PAUSED]:clear_actions()
func _ready()->void:
	process_physics_priority=-20
	Input.joy_connection_changed.connect(_on_pad_connection)
func _on_pad_connection(device:int,connected:bool)->void:
	if not connected and device==_pad:clear_actions()
func _retry()->void:
	clear_actions()
	if is_instance_valid(_challenge):_challenge.request_retry()
func _input(event:InputEvent)->void:
	if not _enabled or not is_instance_valid(_camera):return
	if event is InputEventKey:
		var key:int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_SHIFT,KEY_C]:
			if not event.echo:_keys[key]=event.pressed
		elif event.pressed and not event.echo:
			if key==KEY_F:_camera.recenter()
			if key==KEY_R:_retry()
			if key==KEY_P and is_instance_valid(_challenge) and _challenge.has_method("request_practice_retry"):_challenge.request_practice_retry()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:_orbiting=event.pressed
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:_camera.zoom(-.45)
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_camera.zoom(.45)
	elif event is InputEventMouseMotion and _orbiting:_camera.orbit(event.relative)
	elif event is InputEventJoypadMotion:
		if _pad==-1 and absf(event.axis_value)>.18:_pad=event.device
		if event.device==_pad:_axes[event.axis]=event.axis_value
	elif event is InputEventJoypadButton:
		if _pad==-1 and event.pressed:_pad=event.device
		if event.device!=_pad:return
		var was:bool=_buttons.get(event.button_index,false)
		_buttons[event.button_index]=event.pressed
		if event.pressed and not was:
			if event.button_index==JOY_BUTTON_Y:_camera.recenter()
			if event.button_index==JOY_BUTTON_START:_retry()
			if event.button_index==JOY_BUTTON_BACK and is_instance_valid(_challenge) and _challenge.has_method("request_practice_retry"):_challenge.request_practice_retry()
func _key(a:int,b:int=0)->float:
	return 1.0 if _keys.get(a,false) or (b!=0 and _keys.get(b,false)) else 0.0
func _axis(a:int)->float:
	var x:float=_axes.get(a,0.0)
	return signf(x)*maxf(0.0,(absf(x)-.18)/.82) if is_finite(x) else 0.0
func _physics_process(dt:float)->void:
	if not _enabled or not is_instance_valid(_robot) or not is_instance_valid(_camera):return
	_camera.orbit(Vector2(_axis(JOY_AXIS_RIGHT_X),_axis(JOY_AXIS_RIGHT_Y))*dt*150.0)
	var stick:=Vector2(_key(KEY_D,KEY_RIGHT)-_key(KEY_A,KEY_LEFT)+_axis(JOY_AXIS_LEFT_X),_key(KEY_W,KEY_UP)-_key(KEY_S,KEY_DOWN)-_axis(JOY_AXIS_LEFT_Y)).limit_length()
	var drive:=0.0
	var steer:=0.0
	var s:Dictionary=_robot.motion_snapshot()
	var heading:Vector3=s.get("heading",Vector3.FORWARD)
	heading.y=0
	if stick.length()>.01 and heading.is_finite() and heading.length()>.001:
		var target:Vector3=(_camera.forward_flat()*stick.y+_camera.right_flat()*stick.x).normalized()
		var angle:=heading.normalized().signed_angle_to(target,Vector3.UP)
		# Reverse on a directly backward demand; otherwise steer through the
		# shortest arc and ease drive until the rolling wheel is facing it.
		var direction:=1.0
		if absf(angle)>2.36:
			direction=-1.0
			angle=heading.normalized().signed_angle_to(-target,Vector3.UP)
		steer=clampf(-angle*2.0,-1.0,1.0)
		drive=direction*stick.length()*lerpf(.24,1.0,maxf(0.0,cos(angle)))
	if _robot.has_method("set_slide_intent"):
		_robot.set_slide_intent(bool(_key(KEY_C)) or _buttons.get(JOY_BUTTON_X,false))
	_robot.set_intent(drive,steer,bool(_key(KEY_SPACE)) or _buttons.get(JOY_BUTTON_A,false),bool(_key(KEY_SHIFT)) or _buttons.get(JOY_BUTTON_B,false))

