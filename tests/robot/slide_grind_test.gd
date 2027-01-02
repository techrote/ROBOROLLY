extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
const Greenhouse=preload("res://world/greenhouse_room.tscn")
const Profile=preload("res://physics/rolly_profile.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func make_ramp(room:Node3D)->StaticBody3D:
	var ramp:=StaticBody3D.new()
	ramp.name="Downslope";ramp.rotation.x=-deg_to_rad(22.0)
	room.add_child(ramp)
	var box:=BoxShape3D.new();box.size=Vector3(24,1,180)
	var col:=CollisionShape3D.new();col.shape=box;ramp.add_child(col)
	var mat:=PhysicsMaterial.new();mat.friction=1.0;ramp.physics_material_override=mat
	return ramp
func make_robot(room:Node3D,at:Vector3,reverse:=false)->Node3D:
	var r=Rolly.instantiate()
	r.position=at
	if reverse:r.rotation.y=PI
	room.add_child(r)
	return r
func run_slope(reverse:bool,slide:bool)->Dictionary:
	var room:=Node3D.new();root.add_child(room)
	var ramp:=make_ramp(room)
	var r:=make_robot(room,ramp.global_transform*Vector3(0,1.18,70),reverse)
	await ticks(12)
	var start:Vector3=r.chassis.global_position
	r.set_intent(-1 if reverse else 1,0,false,false)
	r.set_slide_intent(slide)
	var coast:=0;var invalid:=0;var count:=0;var powered:=0;var peak:=0.0;var up:=1.0;var grind:=0
	for i in 300:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		count+=int(s.slide);grind+=int(s.grind)
		if s.slide:invalid+=int(not s.grounded or not is_equal_approx(s.tyre_friction,Profile.SLIDE_GRIP))
		if s.slide_coast:
			coast+=1;invalid+=int(not s.slide or not s.grounded or s.brake or absf(s.motor)>.00001)
		if s.slide and s.motor*(-1 if reverse else 1)<-.01:powered+=1
		peak=maxf(peak,s.speed);up=minf(up,s.upright)
	var dist:float=r.chassis.global_position.distance_to(start)
	var result={"coast":coast,"invalid":invalid,"slide":count,"grind":grind,"powered":powered,"peak":peak,"up":up,"distance":dist}
	if slide:
		r.set_intent(-1 if reverse else 1,0,false,true)
		await ticks(3)
		var s:Dictionary=r.motion_snapshot()
		result["brake_wins"]=s.brake and not s.slide and not s.slide_coast and not s.grind and absf(s.motor)>.01 and is_equal_approx(s.tyre_friction,Profile.ROLL_GRIP)
		r.clear_intent()
		await ticks(3)
		result["clear_wins"]=not r.slide_intent and not r.sliding and not r.grinding and is_equal_approx(r.tyre_material.friction,Profile.ROLL_GRIP)
	room.queue_free();await ticks(5)
	return result
func run_beam(on_beam:bool)->Dictionary:
	var world=Greenhouse.instantiate()
	root.add_child(world)
	var r:=make_robot(world,Vector3(-5 if on_beam else -4.1,2.25 if on_beam else 2.0,-9.35))
	await ticks(90)
	r.set_slide_intent(true)
	await ticks(3)
	var idle:bool=not r.sliding and not r.grinding
	var start:Vector3=r.chassis.global_position
	r.set_intent(.44,0,false,false)
	var grind:=0;var invalid:=0;var slide:=0;var exit:=false;var air:=0;var last_grind:=false
	for i in 220:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		slide+=int(s.slide)
		if s.grind:
			grind+=1
			invalid+=int(not s.grounded or not s.slide or s.grind_surface!="greenhouse_crest_beam" or not is_equal_approx(s.tyre_friction,Profile.GRIND_GRIP))
		if not s.grounded:
			air+=1
			invalid+=int(s.slide or s.grind)
		if last_grind and not s.grind:exit=true
		last_grind=s.grind
	var result={"idle":idle,"grind":grind,"slide":slide,"invalid":invalid,"exit":exit,"air":air,"distance":r.chassis.global_position.distance_to(start),"position":str(r.chassis.global_position)}
	r.set_intent(.44,0,true,false);await ticks(30)
	r.set_intent(.44,0,false,false)
	var hop_air:=0;var false_air:=0
	for i in 90:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		if s.airborne:
			hop_air+=1;false_air+=int(s.slide or s.grind or s.slide_coast or not is_equal_approx(s.tyre_friction,Profile.ROLL_GRIP))
	result["hop_air"]=hop_air
	result["false_air"]=false_air
	world.queue_free();await ticks(5)
	return result
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned native backend")
	var a:=await run_slope(false,true)
	var b:=await run_slope(true,true)
	var c:=await run_slope(false,false)
	var d:=await run_beam(true)
	var e:=await run_beam(false)
	for result in [a,b]:
		check(result.coast>40 and result.invalid==0 and result.powered>30,"native supported slide coasts at overspeed and still propels")
		check(result.up>.90 and result.distance>30 and result.grind==0,"real upright downhill traversal, not beam")
		check(result.brake_wins and result.clear_wins,"brake and focus-clear restore native rolling friction")
	check(c.coast==0 and c.slide==0 and c.grind==0 and c.distance>30,"ordinary intent never opts in")
	check(d.idle and e.idle,"stationary held slide never engages")
	check(d.grind>50 and d.invalid==0 and d.distance>3,"actual authored crest beam gives native aligned grind")
	check(d.exit,"native beam exit clears grind while held")
	check(e.grind==0 and e.slide>40 and e.invalid==0,"adjacent ordinary deck not mistaken for beam")
	check(e.hop_air>5 and e.false_air==0,"held slide/grind cannot persist in actual jump air")
	print("SLIDE_RECEIPT ",JSON.stringify({"forward":a,"reverse":b,"ordinary":c,"beam":d,"beside":e,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
