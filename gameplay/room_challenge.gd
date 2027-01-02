extends Node
## First native room challenge. Observes the actual bound actor and native
## world marker signals; never changes body pose, velocity, force or score
## elsewhere. Session-only route results; persistence is not yet enabled.
signal changed
signal finished(receipt:Dictionary)
signal restart_requested(token:int)
signal spillway_finished(receipt:Dictionary)
signal canopy_finished(receipt:Dictionary)
signal practice_restart_requested(token:int)
const VERSION:=1
const MIN_ROUTE_DISTANCE:=35.0
const MAX_SAMPLE_STEP:=2.0
const SPILL_MIN_DISTANCE:=30.0
const SPILL_MIN_CONTACT_TICKS:=8
const CANOPY_MIN_DISTANCE:=32.0
const CANOPY_MIN_CONTACT_TICKS:=8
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
# The optional second result is deliberately separate. Original phase,
# receipt, records and finished signal remain unchanged after banking.
var _spill_phase:="LOCKED"
var _spill_start:=0
var _spill_ticks:=0
var _spill_distance:=0.0
var _spill_last_sample:=-1
var _spill_markers:Array[String]=[]
var _spill_bank_ticks:=0
var _spill_rail_ticks:=0
var _spill_tray_ticks:=0
var _spill_basin_ticks:=0
var _spill_result:Dictionary={}
var _spill_best:Dictionary={}
var _spill_route:=""
# Third earned stage is session-only and never changes previously banked receipts.
var _canopy_phase:="LOCKED"
var _canopy_start:=0
var _canopy_ticks:=0
var _canopy_distance:=0.0
var _canopy_last_sample:=-1
var _canopy_start_hops:=0
var _canopy_markers:Array[String]=[]
var _canopy_bank_ticks:=0
var _canopy_receiver_ticks:=0
var _canopy_catch_ticks:=0
var _canopy_end_ticks:=0
var _canopy_route:=""
var _canopy_result:Dictionary={}
var _canopy_best:Dictionary={}
# Practice is explicitly not another timed or ranked stage.
var _practice_active:=false
var _practice_token:=0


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
	_practice_active=false;_practice_token=0
	_elapsed=0;_distance=0;_start_tick=0
	_markers.clear();_result.clear()
	_crest=false;_launch=false;_received=false;_catch=false;_escape=false;_gutter=false
	_gutter_contact=false;_receiver_contact=false;_catch_contact=false
	_spill_phase="LOCKED";_spill_start=0;_spill_ticks=0;_spill_distance=0.0;_spill_last_sample=-1
	_spill_markers.clear();_spill_result.clear();_spill_route=""
	_spill_bank_ticks=0;_spill_rail_ticks=0;_spill_tray_ticks=0;_spill_basin_ticks=0
	_canopy_phase="LOCKED";_canopy_start=0;_canopy_ticks=0;_canopy_distance=0.0;_canopy_last_sample=-1;_canopy_start_hops=0
	_canopy_markers.clear();_canopy_result.clear();_canopy_route=""
	_canopy_bank_ticks=0;_canopy_receiver_ticks=0;_canopy_catch_ticks=0;_canopy_end_ticks=0
	_previous=_robot.chassis.global_position;_have_previous=true
	changed.emit()

## Bind only once; normal restart uses explicit token and a genuinely fresh
## actor at the room's world-owned spawn. The integration lane owns creation.
func bind(room:Node,robot:Node)->bool:
	if _phase!="UNBOUND" or not _valid_pair(room,robot):return false
	_reset_for_actor(room,robot)
	return true
func request_retry()->int:
	if _phase in ["UNBOUND","RESTART_PENDING"] or _practice_token!=0:return 0
	_token+=1;_phase="RESTART_PENDING";_next="Restart requested"
	restart_requested.emit(_token);changed.emit()
	return _token
func accept_restart(token:int,room:Node,robot:Node)->bool:
	if _phase!="RESTART_PENDING" or token!=_token or not _valid_pair(room,robot) or robot==_robot:return false
	var expected:Transform3D=room.spawn_transform()
	if robot.chassis.global_position.distance_to(expected.origin)>.7:return false
	_reset_for_actor(room,robot)
	return true

# Only the complete three genuine results of the current earned run can
# unlock the optional practice checkpoint. PBs alone never unlock it.
func _practice_eligible()->bool:
	return _phase=="FINISHED" and _spill_phase=="FINISHED" and _canopy_phase=="FINISHED" and int(_result.get("run_id",-1))==_run_id and int(_spill_result.get("run_id",-1))==_run_id and int(_canopy_result.get("run_id",-1))==_run_id and int(_result.get("ticks",0))>0 and int(_spill_result.get("ticks",0))>0 and int(_canopy_result.get("ticks",0))>0
func _practice_spawn()->Variant:
	if not _practice_eligible() or not is_instance_valid(_room) or not _room is Node3D or not _room.has_method("marker_positions"):return null
	var markers:Dictionary=_room.marker_positions()
	var point:Variant=markers.get("canopy_exit")
	if not point is Vector3 or not point.is_finite() or not markers.has("turnback_entry") or not _room.surfaces.has("CanopyEnd") or not is_instance_valid(_room.surfaces["CanopyEnd"]):return null
	return Transform3D(_room.global_basis.orthonormalized(),_room.to_global(point))
func request_practice_retry()->int:
	if _practice_token!=0 or _practice_spawn()==null:return 0
	_token+=1;_practice_token=_token
	practice_restart_requested.emit(_practice_token);changed.emit()
	return _practice_token
func practice_spawn_transform(token:int)->Variant:
	return _practice_spawn() if token!=0 and token==_practice_token else null
func cancel_practice_retry(token:int)->bool:
	if token==0 or token!=_practice_token:return false
	_practice_token=0;changed.emit();return true
func accept_practice_restart(token:int,room:Node,robot:Node)->bool:
	var expected:Variant=practice_spawn_transform(token)
	if expected==null or room!=_room or not _valid_pair(room,robot) or robot==_robot:return false
	if robot.chassis.global_position.distance_to(expected.origin)>.7 or robot.wheel.global_position.distance_to(expected.origin)>.7:return false
	_robot=robot;_room.bind_actor(_robot.chassis)
	_previous=_robot.chassis.global_position;_have_previous=true
	_practice_active=true;_practice_token=0
	changed.emit();return true

func _valid_snapshot(s:Dictionary)->bool:
	return s.has("position") and s.position is Vector3 and s.position.is_finite() and s.has("velocity") and s.velocity is Vector3 and s.velocity.is_finite()
func _invalidate(reason:String)->void:
	_phase="INVALID";_next=reason;changed.emit()
func _sample()->void:
	if _practice_active or _practice_token!=0 or not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	if not _valid_snapshot(s):
		if _phase=="RUNNING":_invalidate("Invalid actor sample / retry")
		elif _phase=="FINISHED" and _spill_phase in ["AVAILABLE","RUNNING"]:_spill_invalidate("Spillway: invalid actor sample / retry")
		elif _phase=="FINISHED" and _canopy_phase in ["AVAILABLE","RUNNING"]:_canopy_invalidate("Garden: invalid actor sample / retry")
		return
	var p:Vector3=s.position
	if _have_previous and _phase=="RUNNING":
		var step:=p.distance_to(_previous)
		if step>MAX_SAMPLE_STEP:
			_invalidate("Discontinuous movement / retry")
		else:_distance+=step
	elif _have_previous and _phase=="FINISHED" and _spill_phase in ["AVAILABLE","RUNNING"]:
		var step:=p.distance_to(_previous)
		if step>MAX_SAMPLE_STEP:_spill_invalidate("Spillway: discontinuous movement / retry")
		elif _spill_phase=="RUNNING":_spill_distance+=step
	elif _have_previous and _phase=="FINISHED" and _canopy_phase in ["AVAILABLE","RUNNING"]:
		var step:=p.distance_to(_previous)
		if step>MAX_SAMPLE_STEP:_canopy_invalidate("Garden: discontinuous movement / retry")
		elif _canopy_phase=="RUNNING":_canopy_distance+=step
	_previous=p;_have_previous=true
	if _phase=="FINISHED" and _spill_phase=="RUNNING":_sample_spill(s)
	if _phase=="FINISHED" and _canopy_phase=="RUNNING":_sample_canopy(s)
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
	if _practice_active or _practice_token!=0 or _phase not in ["ARMED","RUNNING","FINISHED"] or not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	if not _valid_snapshot(s) or not p.is_finite() or p.distance_to(s.position)>.4:return
	# Sample before marker processing to catch a same-frame large relocation.
	_sample()
	if _phase=="FINISHED":
		if id.begins_with("canopy_"):_canopy_marker(id,s)
		else:_spill_marker(id,s)
		return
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
			if _room.has_method("marker_positions") and _room.marker_positions().has("spill_entry"):
				_spill_phase="AVAILABLE";_next="Route complete / roll ahead into optional spillway or retry"
			_result={"run_id":_run_id,"route":route,"ticks":_elapsed,"distance":_distance,"markers":_markers.duplicate()}
			if not _best.has(route) or _elapsed<int(_best[route]):_best[route]=_elapsed
			finished.emit(_result.duplicate(true))
	changed.emit()

func _spill_invalidate(hint:String)->void:
	_spill_phase="INVALID";_next=hint;changed.emit()

func _sample_spill(s:Dictionary)->void:
	var frame:=Engine.get_physics_frames()
	_spill_ticks=maxi(0,frame-_spill_start)
	if frame==_spill_last_sample:return
	_spill_last_sample=frame
	if not s.get("grounded",false):return
	var bank:=false
	var rail:=false
	var tray:=false
	var basin:=false
	for body in _robot.wheel.get_colliding_bodies():
		if not is_instance_valid(body):continue
		var id:=str(body.name)
		bank=bank or id.begins_with("SpillBank")
		tray=tray or id=="SpillUndertray"
		basin=basin or id=="SpillBasin"
		rail=rail or (id=="SpillRail" and s.get("grind",false) and s.get("grind_surface","")=="condensate_spillway_rail")
	_spill_bank_ticks+=int(bank);_spill_rail_ticks+=int(rail)
	_spill_tray_ticks+=int(tray);_spill_basin_ticks+=int(basin)

func _spill_marker(id:String,s:Dictionary)->void:
	if not id.begins_with("spill_"):return
	if _spill_phase=="AVAILABLE":
		if id!="spill_entry" or not s.grounded or s.velocity.z>=-.15:return
		_spill_phase="RUNNING";_spill_start=Engine.get_physics_frames()
		_spill_ticks=0;_spill_distance=0.0;_spill_markers.append(id)
		_next="Spillway: choose swept bank, hold slide on rail, or lower tray"
		changed.emit();return
	if _spill_phase!="RUNNING" or id in _spill_markers:return
	match id:
		"spill_bank","spill_rail","spill_undertray":
			if _spill_route.is_empty():
				_spill_markers.append(id);_next="Spillway: follow line to basin"
		"spill_rejoin":
			if "spill_rail" in _spill_markers and _spill_rail_ticks>=SPILL_MIN_CONTACT_TICKS:_spill_route="RAIL_GRIND"
			elif "spill_bank" in _spill_markers and _spill_bank_ticks>=SPILL_MIN_CONTACT_TICKS:_spill_route="SWEPT_BANK"
			elif "spill_undertray" in _spill_markers and _spill_tray_ticks>=SPILL_MIN_CONTACT_TICKS:_spill_route="LOWER_TRAY"
			if _spill_route.is_empty():
				_next="Spillway: missing physical branch / retry";changed.emit();return
			_spill_markers.append(id);_next="Spillway: roll through basin exit"
		"spill_exit":
			if _spill_route.is_empty() or not "spill_rejoin" in _spill_markers or _spill_distance<SPILL_MIN_DISTANCE or _spill_basin_ticks<SPILL_MIN_CONTACT_TICKS or not s.grounded or s.velocity.z>=-.15:
				_next="Spillway exit not qualified / retry";changed.emit();return
			_spill_markers.append(id);_spill_phase="FINISHED"
			_spill_result={"run_id":_run_id,"route":_spill_route,"ticks":_spill_ticks,"distance":_spill_distance,"markers":_spill_markers.duplicate(),"contact_ticks":{"bank":_spill_bank_ticks,"rail_grind":_spill_rail_ticks,"tray":_spill_tray_ticks,"basin":_spill_basin_ticks}}
			if not _spill_best.has(_spill_route) or _spill_ticks<int(_spill_best[_spill_route]):_spill_best[_spill_route]=_spill_ticks
			_next="Spillway complete: "+_spill_route.capitalize()+" Â· %.2fs / retry" % (float(_spill_ticks)/Engine.physics_ticks_per_second)
			if _room.has_method("marker_positions") and _room.marker_positions().has("canopy_entry"):
				_canopy_phase="AVAILABLE";_next="Spillway complete / roll ahead into hanging garden or retry"
			spillway_finished.emit(_spill_result.duplicate(true))
	changed.emit()

func _canopy_invalidate(hint:String)->void:
	_canopy_phase="INVALID";_next=hint;changed.emit()

func _sample_canopy(s:Dictionary)->void:
	var frame:=Engine.get_physics_frames()
	_canopy_ticks=maxi(0,frame-_canopy_start)
	if frame==_canopy_last_sample:return
	_canopy_last_sample=frame
	if not s.get("grounded",false) or s.velocity.z>=-.15:return
	var bank:=false;var receiver:=false;var catch_:=false;var end:=false
	for body in _robot.wheel.get_colliding_bodies():
		if not is_instance_valid(body):continue
		var id:=str(body.name)
		# Exact room-owned native collider, not a visual name, tag or unrelated actor.
		if not _room.surfaces.has(id) or _room.surfaces[id]!=body:continue
		bank=bank or id.begins_with("CanopyBank")
		receiver=receiver or (id in ["CanopyReceiver","CanopyReceiverRunout"] and "canopy_takeoff" in _canopy_markers and int(s.hop_count)>_canopy_start_hops)
		catch_=catch_ or (id in ["CanopyCatch","CanopyCatchExit"] and "canopy_takeoff" in _canopy_markers)
		end=end or (id=="CanopyEnd" and "canopy_rejoin" in _canopy_markers)
	_canopy_bank_ticks+=int(bank);_canopy_receiver_ticks+=int(receiver);_canopy_catch_ticks+=int(catch_);_canopy_end_ticks+=int(end)

func _canopy_marker(id:String,s:Dictionary)->void:
	if _spill_phase!="FINISHED" or not id.begins_with("canopy_"):return
	if _canopy_phase=="AVAILABLE":
		if id!="canopy_entry" or not s.grounded or s.velocity.z>=-.15:return
		_canopy_phase="RUNNING";_canopy_start=Engine.get_physics_frames();_canopy_start_hops=int(s.hop_count)
		_canopy_ticks=0;_canopy_distance=0.0;_canopy_markers.append(id)
		_next="Hanging garden: wide bank or charge hop; lower terrace catches a miss"
		changed.emit();return
	if _canopy_phase!="RUNNING" or id in _canopy_markers or s.velocity.z>=-.15:return
	match id:
		"canopy_bank":
			if not "canopy_takeoff" in _canopy_markers and _canopy_route.is_empty():
				_canopy_markers.append(id);_next="Garden: follow the broad bank to the shared deck"
		"canopy_takeoff":
			if not "canopy_bank" in _canopy_markers and _canopy_route.is_empty():
				_canopy_markers.append(id);_next="Garden: hop to receiver or recover on lower terrace"
		"canopy_receiver":
			if "canopy_takeoff" in _canopy_markers and not "canopy_catch" in _canopy_markers and int(s.hop_count)>_canopy_start_hops and _canopy_route.is_empty():
				_canopy_markers.append(id);_next="Garden: land on receiver and follow it down"
		"canopy_catch":
			if "canopy_takeoff" in _canopy_markers and _canopy_route.is_empty():
				_canopy_markers.append(id);_next="Garden: recover outside and join the final deck"
		"canopy_rejoin":
			if "canopy_bank" in _canopy_markers and _canopy_bank_ticks>=CANOPY_MIN_CONTACT_TICKS:_canopy_route="GARDEN_BANK"
			elif "canopy_receiver" in _canopy_markers and _canopy_receiver_ticks>=CANOPY_MIN_CONTACT_TICKS and not "canopy_catch" in _canopy_markers:_canopy_route="OFFSET_HOP"
			elif "canopy_catch" in _canopy_markers and _canopy_catch_ticks>=CANOPY_MIN_CONTACT_TICKS:_canopy_route="GARDEN_RECOVERY"
			if _canopy_route.is_empty():_next="Garden: missing physical branch / retry";changed.emit();return
			_canopy_markers.append(id);_next="Garden: roll through the final deck"
		"canopy_exit":
			if _canopy_route.is_empty() or not "canopy_rejoin" in _canopy_markers or not s.grounded or _canopy_distance<CANOPY_MIN_DISTANCE or _canopy_end_ticks<CANOPY_MIN_CONTACT_TICKS:
				_next="Garden exit not qualified / retry";changed.emit();return
			_canopy_markers.append(id);_canopy_phase="FINISHED"
			_canopy_result={"run_id":_run_id,"route":_canopy_route,"ticks":_canopy_ticks,"distance":_canopy_distance,"markers":_canopy_markers.duplicate(),"hops":int(s.hop_count)-_canopy_start_hops,"contact_ticks":{"bank":_canopy_bank_ticks,"receiver":_canopy_receiver_ticks,"catch":_canopy_catch_ticks,"end":_canopy_end_ticks}}
			if not _canopy_best.has(_canopy_route) or _canopy_ticks<int(_canopy_best[_canopy_route]):_canopy_best[_canopy_route]=_canopy_ticks
			_next="Garden complete: "+_canopy_route.capitalize()+" / retry"
			canopy_finished.emit(_canopy_result.duplicate(true))
	changed.emit()

func status_snapshot()->Dictionary:
	return {"version":VERSION,"phase":_phase,"run_id":_run_id,"ticks":_elapsed,"distance":_distance,
		"practice":{"available":_practice_eligible(),"active":_practice_active,"pending":_practice_token!=0},"markers":_markers.duplicate(),"hint":_next,"result":_result.duplicate(true),"best_ticks":_best.duplicate(true),"spillway":{"phase":_spill_phase,"ticks":_spill_ticks,"distance":_spill_distance,
		"markers":_spill_markers.duplicate(),"result":_spill_result.duplicate(true),"best_ticks":_spill_best.duplicate(true)},
		"canopy":{"phase":_canopy_phase,"ticks":_canopy_ticks,"distance":_canopy_distance,"markers":_canopy_markers.duplicate(),"result":_canopy_result.duplicate(true),"best_ticks":_canopy_best.duplicate(true)}}
