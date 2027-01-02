extends SceneTree
const Entry=preload("res://core/play_room.gd")
const Fixture=preload("res://tests/ux/canopy_native_receipts_2040.json")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func key(k:int,pressed:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()
func pad(k:int,pressed:bool)->void:
	var e:=InputEventJoypadButton.new();e.device=0;e.button_index=k;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()
func earned_only(s:Dictionary)->Dictionary:
	var q:=s.duplicate(true);q.erase("practice");return q
func seed_terminal(c:Node,s:Dictionary)->void:
	# Test-only restore of the exact retained terminal native receipt (2040).
	# No production save/restore seam; this does NOT replay/claim those routes.
	c._phase=s.phase;c._run_id=int(s.run_id);c._elapsed=int(s.ticks);c._distance=s.distance;c._next=s.hint
	c._markers.assign(s.markers);c._result=s.result.duplicate(true);c._best=s.best_ticks.duplicate(true)
	c._spill_phase=s.spillway.phase;c._spill_ticks=int(s.spillway.ticks);c._spill_distance=s.spillway.distance
	c._spill_markers.assign(s.spillway.markers);c._spill_result=s.spillway.result.duplicate(true);c._spill_best=s.spillway.best_ticks.duplicate(true)
	c._canopy_phase=s.canopy.phase;c._canopy_ticks=int(s.canopy.ticks);c._canopy_distance=s.canopy.distance
	c._canopy_markers.assign(s.canopy.markers);c._canopy_result=s.canopy.result.duplicate(true);c._canopy_best=s.canopy.best_ticks.duplicate(true)
func support(r:Node,name_:String)->bool:
	for b in r.wheel.get_colliding_bodies():
		if is_instance_valid(b) and str(b.name).begins_with(name_):return true
	return false
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual pinned native Rapier")
	var entry=Entry.new();root.add_child(entry);await ticks(40)
	var c:Node=entry.challenge
	var initial_id:int=entry.robot.get_instance_id()
	key(KEY_P,true);await ticks(4);key(KEY_P,false);await ticks(3)
	check(entry.ready_ok and entry.robot.get_instance_id()==initial_id and not c.status_snapshot().practice.available and not entry.hud.display_snapshot().practice_visible,"locked ordinary P leaves actor and HUD untouched")
	var saved:Dictionary=Fixture.data.earned.duplicate(true)
	c._canopy_best=saved.canopy.best_ticks.duplicate(true)
	check(c.request_practice_retry()==0 and not c.status_snapshot().practice.available,"PB alone cannot unlock practice")
	seed_terminal(c,saved)
	# JSON parses all numbers as floats; native snapshot's schema has integer
	# outer run/tick/version fields. Compare exact canonical bytes after only
	# that explicit schema adaptation, then preserve the real banked bytes.
	var expected:=saved.duplicate(true)
	for k in ["version","run_id","ticks"]:expected[k]=int(expected[k])
	expected.spillway.ticks=int(expected.spillway.ticks);expected.canopy.ticks=int(expected.canopy.ticks)
	var banked:=JSON.stringify(earned_only(c.status_snapshot()))
	check(banked==JSON.stringify(expected) and c.status_snapshot().practice.available,"exact prior earned terminal fixture independently unlocks current run")
	c._canopy_result.run_id=-1
	check(c.request_practice_retry()==0 and not c.status_snapshot().practice.available,"mismatched terminal receipt cannot unlock")
	c._canopy_result=saved.canopy.result.duplicate(true)
	var signals:Array[int]=[0,0,0]
	c.finished.connect(func(_r:Dictionary):signals[0]+=1)
	c.spillway_finished.connect(func(_r:Dictionary):signals[1]+=1)
	c.canopy_finished.connect(func(_r:Dictionary):signals[2]+=1)
	var refused:Array[bool]=[]
	c.practice_restart_requested.connect(func(token:int):refused.append(c.request_practice_retry()==0 and c.practice_spawn_transform(token+1)==null and not c.accept_practice_restart(token,entry.room,entry.robot)))
	key(KEY_P,true);await ticks(4);key(KEY_P,false);await ticks(65)
	var practiced:Dictionary=c.status_snapshot();var pos:Vector3=entry.robot.chassis.global_position
	var first_id:int=entry.robot.get_instance_id();entry.hud.refresh()
	check(entry.ready_ok and first_id!=initial_id and practiced.practice.active and not practiced.practice.pending and support(entry.robot,"CanopyEnd") and pos.distance_to(entry.room.marker_positions().canopy_exit)<.8,"ordinary P creates fresh physical GardenEnd practice actor")
	check(JSON.stringify(earned_only(practiced))==banked and refused==[true] and entry.hud.display_snapshot().practice.contains("UNRANKED GARDEN PRACTICE"),"tokens refuse duplicate/wrong/same actor, all three result and PB bytes retained with clear unranked HUD")
	key(KEY_W,true);var entry_contacts:=0
	for i in 110:
		await physics_frame
		entry_contacts+=int(support(entry.robot,"TurnbackEntry"))
	key(KEY_W,false);await ticks(2)
	var end:Vector3=entry.robot.chassis.global_position
	check(entry_contacts>5 and end.z<pos.z-3.5 and JSON.stringify(earned_only(c.status_snapshot()))==banked and signals==[0,0,0],"real ordinary practice drive into turnback, no new receipt or scoring event")
	pad(JOY_BUTTON_BACK,true);await ticks(4);pad(JOY_BUTTON_BACK,false);await ticks(65)
	var second_id:int=entry.robot.get_instance_id()
	check(second_id!=first_id and support(entry.robot,"CanopyEnd") and c.status_snapshot().practice.active and JSON.stringify(earned_only(c.status_snapshot()))==banked and refused==[true,true],"pad Back fresh safe practice retry, no score farm")
	key(KEY_R,true);await ticks(4);key(KEY_R,false);await ticks(65)
	var final:Dictionary=c.status_snapshot()
	check(entry.robot.get_instance_id()!=second_id and not final.practice.active and not final.practice.available and final.phase=="ARMED" and final.spillway.phase=="LOCKED" and final.canopy.phase=="LOCKED" and final.run_id==int(saved.run_id)+1 and entry.robot.chassis.global_position.distance_to(entry.room.spawn_transform().origin)<.8,"ordinary R exits practice, fresh original arrival actor")
	check(final.result.is_empty() and final.spillway.result.is_empty() and final.canopy.result.is_empty() and final.best_ticks==saved.best_ticks and final.spillway.best_ticks==saved.spillway.best_ticks and final.canopy.best_ticks==saved.canopy.best_ticks and signals==[0,0,0] and not entry.hud.display_snapshot().practice_visible,"ordinary full retry resets current scores and retains prior session PBs as before")
	print("PRACTICE ",JSON.stringify({"fixture_sha":Fixture.data.source_log_sha256,"spawn":str(pos),"drive_end":str(end),"entry_contacts":entry_contacts,"score_signals":signals,"locked":final.phase,"run_id":final.run_id,"tokens_refused":refused,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
