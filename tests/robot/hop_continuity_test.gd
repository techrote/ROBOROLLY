extends SceneTree
const Rolly=preload("res://robot/rolly.tscn")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func slab(room:Node3D,z:float,y:float,length:float)->void:
	var b:=StaticBody3D.new();room.add_child(b);b.position=Vector3(0,y-.25,z)
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(10,.5,length);c.shape=shape;b.add_child(c)
func trial(drop:float,release_air:bool,brake_air:bool)->Dictionary:
	var room:=Node3D.new();root.add_child(room)
	slab(room,7.5,0,15)
	slab(room,-20,-drop,40)
	var r=Rolly.instantiate();room.add_child(r);r.position=Vector3(0,.64,8)
	await ticks(90)
	r.set_intent(.65,0,true,false)
	var airborne:=false;var air_ticks:=0;var first_charge:=0.0;var minimum:=1.0
	var last_before:=0.0;var first_ground:=0.0;var rises:=0;var airborne_hops:=0;var expired:=false
	for i in 300:
		await physics_frame
		var s:Dictionary=r.motion_snapshot()
		if not airborne and s.grounded:
			last_before=s.charge
		if not s.grounded:
			if not airborne:
				airborne=true;first_charge=last_before
				if release_air:r.set_intent(.65,0,false,false)
				if brake_air:r.set_intent(.65,0,true,true)
			air_ticks+=1
			if s.charge>last_before+.00001:rises+=1
			minimum=minf(minimum,s.charge)
			expired=expired or s.charge==0.0
			airborne_hops+=int(s.hop_count>0)
			last_before=s.charge
		elif airborne:
			first_ground=s.charge
			break
	if airborne and not release_air and not brake_air:
		r.set_intent(.65,0,false,false);await ticks(2)
	var result={"first_charge":first_charge,"air_ticks":air_ticks,"minimum":minimum,"first_ground":first_ground,"rises":rises,"airborne_hops":airborne_hops,"expired":expired,"hops":r.hop_count,"last_hop":str(r.last_hop),"charge":r.charge,"end_z":r.chassis.global_position.z}
	room.queue_free();await ticks(5)
	return result
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual native Rapier")
	var short:=await trial(.08,false,false)
	var long:=await trial(.80,false,false)
	var release:=await trial(.08,true,false)
	var brake:=await trial(.08,false,true)
	check(short.air_ticks>0 and short.air_ticks<=9 and short.first_charge>.9,"real short seam with earned charge")
	check(short.minimum>.9 and short.rises==0 and short.airborne_hops==0 and short.hops==1,"held charge survives brief real contact loss without air accrual or launch")
	check(long.air_ticks>9 and long.expired and long.airborne_hops==0 and long.first_ground<.1,"long loss expires charge; no full air hop")
	check(release.air_ticks>1 and release.expired and release.hops==0 and release.charge==0.0,"unsupported release cancels, no late launch")
	check(brake.air_ticks>1 and brake.expired and brake.hops==0 and brake.charge==0.0,"brake cancels even while held")
	print("HOP_CONTINUITY ",JSON.stringify({"short":short,"long":long,"release":release,"brake":brake,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
