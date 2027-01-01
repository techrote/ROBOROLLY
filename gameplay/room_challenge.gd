extends Node
## First native room challenge. Observes the actual bound actor and native
## world marker signals; never changes body pose, velocity, force or score
## elsewhere. Session-only route results; persistence is not yet enabled.
signal changed
signal finished(receipt:Dictionary)
signal restart_requested(token:int)
const VERSION:=1
const MIN_ROUTE_DISTANCE:=35.0
const MAX_SAMPLE_STEP:=2.0
var _room:Node
var _robot:Node
var _phase:="UNBOUND"
var _run_id:=0
var _token:=0
var _start_tick:=0
var _elapsed:=0
var _distance:=0.0
var _previous:=Vector3.ZERO
var _have_previous:=false
var _start_hops:=0
var _markers:Array[String]=[]
var _crest:=false
var _launch:=false
var _received:=false
var _catch:=false
var _escape:=false
var _gutter:=false
var _gutter_contact:=false
var _receiver_contact:=false
var _catch_contact:=false
var _result:Dictionary={}
var _best:Dictionary={}
var _next:="Bind to room"

func _valid_pair(room:Node,robot:Node)->bool:
	return is_instance_valid(room) and is_instance_valid(robot) and room.has_signal("marker_crossed") and room.has_method("bind_actor") and room.has_method("spawn_transform") and robot.has_method("motion_snapshot") and is_instance_valid(robot.chassis) and is_instance_valid(robot.wheel)

func _disconnect()->void:
	if is_instance_valid(_room) and _room.marker_crossed.is_connected(_on_marker):
		_room.marker_crossed.disconnect(_on_marker)

func _reset_for_actor(room:Node,robot:Node)->void:
	_disconnect()
	_room=room;_robot=robot
	_room.bind_actor(_robot.chassis)
	_room.marker_crossed.connect(_on_marker)
	_run_id+=1;_phase="ARMED";_next="Roll through arrival"
	_elapsed=0;_distance=0;_start_tick=0
	_markers.clear();_result.clear()
	_crest=false;_launch=false;_received=false;_catch=false;_escape=false;_gutter=false
	_gutter_contact=false;_receiver_contact=false;_catch_contact=false
	_previous=_robot.chassis.global_position;_have_previous=true
	changed.emit()

## Bind only once; normal restart uses explicit token and a genuinely fresh
## actor at the room's world-owned spawn. The integration lane owns creation.
func bind(room:Node,robot:Node)->bool:
	if _phase!="UNBOUND" or not _valid_pair(room,robot):return false
	_reset_for_actor(room,robot)
	return true
func request_retry()->int:
	if _phase in ["UNBOUND","RESTART_PENDING"]:return 0
	_token+=1;_phase="RESTART_PENDING";_next="Restart requested"
	restart_requested.emit(_token);changed.emit()
	return _token
func accept_restart(token:int,room:Node,robot:Node)->bool:
	if _phase!="RESTART_PENDING" or token!=_token or not _valid_pair(room,robot) or robot==_robot:return false
	var expected:Transform3D=room.spawn_transform()
	if robot.chassis.global_position.distance_to(expected.origin)>.7:return false
	_reset_for_actor(room,robot)
	return true

func _valid_snapshot(s:Dictionary)->bool:
	return s.has("position") and s.position is Vector3 and s.position.is_finite() and s.has("velocity") and s.velocity is Vector3 and s.velocity.is_finite()
func _invalidate(reason:String)->void:
	_phase="INVALID";_next=reason;changed.emit()
func _sample()->void:
	if not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	if not _valid_snapshot(s):
		if _phase=="RUNNING":_invalidate("Invalid actor sample / retry")
		return
	var p:Vector3=s.position
	if _have_previous and _phase=="RUNNING":
		var step:=p.distance_to(_previous)
		if step>MAX_SAMPLE_STEP:
			_invalidate("Discontinuous movement / retry")
		else:_distance+=step
	_previous=p;_have_previous=true
	if _phase!="RUNNING":return
	_elapsed=maxi(0,Engine.get_physics_frames()-_start_tick)
	# Read actual contacting native bodies, not a declared visual tag or
	# route coordinate alone. Matching marker and physical support required.
	for body in _robot.wheel.get_colliding_bodies():
		if not is_instance_valid(body):continue
		var id:=str(body.name)
		if _crest and id.begins_with("Gutter"):_gutter_contact=true
		if _launch and int(s.hop_count)>_start_hops and id.begins_with("Receiver"):_receiver_contact=true
		if _launch and id.begins_with("Catch"):_catch_contact=true
func _physics_process(_dt:float)->void:
	_sample()

func _on_marker(id:String,p:Vector3)->void:
	if _phase not in ["ARMED","RUNNING"] or not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	if not _valid_snapshot(s) or not p.is_finite() or p.distance_to(s.position)>.4:return
	# Sample before marker processing to catch a same-frame large relocation.
	_sample()
	if _phase=="ARMED":
		if id!="arrival" or not s.grounded or s.velocity.z>=-.15:return
		_phase="RUNNING";_start_tick=Engine.get_physics_frames()
		_elapsed=0;_distance=0;_start_hops=int(s.hop_count)
		_markers.append("arrival");_next="Climb to crest";changed.emit()
		return
	if _phase!="RUNNING" or id in _markers:return
	match id:
		"crest":
			if not _crest:
				_crest=true;_markers.append(id);_next="Choose gutter or launch"
		"gutter":
			if _crest and not _received and not _catch:
				_gutter=true;_markers.append(id);_next="Follow gutter to finish"
		"launch":
			if _crest and not _gutter:
				_launch=true;_markers.append(id);_next="Jump or use lower catch"
		"receive":
			if _launch and not _catch and int(s.hop_count)>_start_hops:
				_received=true;_markers.append(id);_next="Land and reach finish"
		"catch":
			if _launch and not _received:
				_catch=true;_markers.append(id);_next="Turn right to return ramp"
		"catch_escape":
			if _catch:
				_escape=true;_markers.append(id);_next="Climb out to shared finish"
		"finish":
			if not _crest or _distance<MIN_ROUTE_DISTANCE or not s.grounded or s.speed<.15:
				_next="Finish not qualified / follow route";changed.emit();return
			var route:="GUTTER" if _gutter and _gutter_contact else ("JUMP" if _received and _receiver_contact else ("CATCH_RECOVERY" if _catch and _escape and _catch_contact else ""))
			if route.is_empty():
				_next="Finish not qualified / missing physical branch";changed.emit();return
			_markers.append(id);_phase="FINISHED";_next="Route complete / retry anytime"
			_result={"run_id":_run_id,"route":route,"ticks":_elapsed,"distance":_distance,"markers":_markers.duplicate()}
			if not _best.has(route) or _elapsed<int(_best[route]):_best[route]=_elapsed
			finished.emit(_result.duplicate(true))
	changed.emit()

func status_snapshot()->Dictionary:
	return {"version":VERSION,"phase":_phase,"run_id":_run_id,"ticks":_elapsed,"distance":_distance,
		"markers":_markers.duplicate(),"hint":_next,"result":_result.duplicate(true),"best_ticks":_best.duplicate(true)}
