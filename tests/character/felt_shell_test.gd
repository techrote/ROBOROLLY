extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
const Shell=preload("res://character/rolly_shell.tscn")
const Panels=preload("res://art/felt_panels.gd")
var checks:=0
var fails:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func shapes(body:RigidBody3D)->Array:
	var out:Array=[]
	for c in body.get_children():
		if c is CollisionShape3D:out.append([c.get_instance_id(),c.shape.get_instance_id(),c.transform])
	return out
func run()->void:
	check(PhysicsServer3D.get_class().to_lower().contains("rapier"),"actual pinned native Rapier")
	var floor:=StaticBody3D.new();floor.position=Vector3(0,-.2,0);floor.collision_layer=1
	var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(40,.4,40);col.shape=box;floor.add_child(col);root.add_child(floor)
	var r=Robot.instantiate();r.position=Vector3(-5,.66,5);root.add_child(r)
	var control=Robot.instantiate();control.position=Vector3(5,.66,5);root.add_child(control)
	await ticks(100)
	var cmass:float=r.chassis.mass;var wmass:float=r.wheel.mass
	var cshape:=shapes(r.chassis);var wshape:=shapes(r.wheel);var axle=r.axle
	var original:Array=[]
	for v in r.visual_anchor.get_children():
		if v is MeshInstance3D or v.name=="ExpressionAnchor":original.append(v)
	var shell=Shell.instantiate()
	check(shell.attach_to(r) and shell.get_parent()==r.visual_anchor,"costume attaches actual native anchor")
	var hidden:=true
	for v in original:hidden=hidden and not v.visible
	check(hidden,"only original cosmetic children hidden")
	var ids:PackedStringArray=shell.region_ids()
	check(ids==PackedStringArray(["crown","face","left","right","back","bib"]),"stable six shell region identifiers")
	var stats:Dictionary=shell.cosmetic_snapshot()
	var tris:=0
	var mesh_ok:=true
	var aabb:=AABB()
	var first:=true
	for id in ids:
		var region:Node=shell.get_node("FeltShell/ShellRegion_"+id)
		mesh_ok=mesh_ok and region.get_meta("region_id")==id
		var mesh:Mesh=region.get_child(0).mesh
		var arrays:=mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		mesh_ok=mesh_ok and vertices.size()>0 and vertices.size()==normals.size() and vertices.size()%3==0
		for i in range(0,vertices.size(),3):
			mesh_ok=mesh_ok and vertices[i].is_finite() and normals[i].is_finite() and (vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i]).dot(normals[i])>0.0
		tris+=vertices.size()/3
		aabb=mesh.get_aabb() if first else aabb.merge(mesh.get_aabb());first=false
	check(mesh_ok and tris>1800 and aabb.size.x<.85 and aabb.size.y<.81 and aabb.size.z<.89,"nondegenerate outward original shell panels and coherent bounds")
	var fur1:Dictionary=Panels.fur_transforms()
	var fur2:Dictionary=Panels.fur_transforms()
	check(fur1==fur2 and stats.fur_instances>350 and stats.fur_instances<540,"deterministic batched faux fur, bounded count")
	check(not shell.get_node("UnderShellPreview").visible and shell.get_node("FeltShell").visible,"default intact shell, interior hidden")
	shell.set_under_shell_preview(true)
	check(shell.get_node("UnderShellPreview").visible and not shell.get_node("FeltShell").visible,"explicit entire interior preview switches visuals only")
	check(r.chassis.mass==cmass and r.wheel.mass==wmass and shapes(r.chassis)==cshape and shapes(r.wheel)==wshape and r.axle==axle,"exact physical masses/collision transforms/shape IDs/joint unchanged")
	shell.set_under_shell_preview(false)
	var a:Vector3=r.chassis.global_position;var b:Vector3=control.chassis.global_position
	r.set_intent(.7,.1,false,false);control.set_intent(.7,.1,false,false)
	await ticks(120)
	var da:Vector3=r.chassis.global_position-a;var db:Vector3=control.chassis.global_position-b
	check(da.length()>2.0 and (da-db).length()<.10 and r.grounded and control.grounded,"native matched movement with costume/control, no physical effect")
	r.set_intent(0,0,false,true);control.set_intent(0,0,false,true)
	await ticks(95)
	r.set_intent(0,0,true,false);control.set_intent(0,0,true,false)
	await ticks(30)
	await process_frame
	var expression:Dictionary=shell.cosmetic_snapshot()
	print("EXPRESSION ",r.charge," ",expression.blink," ",shell.get_node("FeltShell/ShellRegion_face/EyeLeft").scale.y)
	check(r.charge>.5 and expression.blink<.86 and is_equal_approx(shell.get_node("FeltShell/ShellRegion_face/EyeLeft").scale.y,expression.blink),"actual native charge drives cosmetic squint")
	r.clear_intent();control.clear_intent()
	var original_ids:=ids.duplicate()
	shell.queue_free();await process_frame
	var restored:=true
	for v in original:restored=restored and v.visible
	check(restored and r.chassis.mass==cmass and shapes(r.chassis)==cshape,"costume removal restores prototype visuals without changing physical identity")
	print("COSTUME ",JSON.stringify({"regions":Array(original_ids),"triangles":tris,"fur_instances":stats.fur_instances,"bounds":str(aabb),"costume_delta":str(da),"control_delta":str(db),"checks":checks,"failures":fails}))
	quit(1 if fails else 0)
