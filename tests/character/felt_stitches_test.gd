extends SceneTree
const Robot=preload("res://robot/rolly.tscn")
const Shell=preload("res://character/rolly_shell.tscn")
const Felt=preload("res://art/felt_panels.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func vkey(v:Vector3)->String:
	return "%d,%d,%d"%[roundi(v.x*100000),roundi(v.y*100000),roundi(v.z*100000)]
func ekey(a:Vector3,b:Vector3)->String:
	var keys: Array[String]=[vkey(a),vkey(b)];keys.sort();return "|".join(keys)
func actual_edges()->Dictionary:
	var out:Dictionary={}
	for id in Felt.IDS:
		var mesh:Mesh=Felt.make_panels()[id]
		var vs:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,vs.size(),3):
			for k in 3:
				var a:=vs[i+k];var b:=vs[i+(k+1)%3]
				if a.distance_squared_to(b)<1e-8:continue
				var key:=ekey(a,b)
				if not out.has(key):out[key]=[]
				if not id in out[key]:out[key].append(id)
	return out
func run()->void:
	check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
	var seams:Dictionary=Felt.seam_stitches();var again:Dictionary=Felt.seam_stitches()
	check(seams==again,"deterministic exact stitch descriptors")
	var edges:=actual_edges();var seen:Dictionary={};var count:=0;var invalid:=0;var pair_count:Dictionary={};var max_error:=0.0
	for id in seams:
		for entry in seams[id]:
			var parts:PackedStringArray=entry.edge.split(":");var lat:=int(parts[1]);var lon:=int(parts[2])
			var a:=Felt.point(Felt.direction(lat+1,lon) if parts[0]=="lat" else Felt.direction(lat,lon+1))
			var b:=Felt.point(Felt.direction(lat+1,lon+1))
			var edge:=ekey(a,b)
			var t:Transform3D=entry.transform;var n:Vector3=entry.normal;var v:Vector3=entry.surface
			var y:=t.basis.y.normalized();var delta:=t.origin-v
			var members:Array=edges.get(edge,[])
			invalid+=int(seen.has(edge) or members.size()!=2 or not id in members or not entry.other in members or id==entry.other)
			invalid+=int(not t.is_finite() or not n.is_finite() or absf(y.dot(n))>.0001 or t.basis.determinant()<=0 or absf(delta.length()-.008)>.00001 or delta.normalized().dot(n)<.999)
			max_error=maxf(max_error,absf(y.dot(n)))
			seen[edge]=true;count+=1
			var pair:Array[String]=[id,entry.other];pair.sort();var pk:="/".join(pair);pair_count[pk]=int(pair_count.get(pk,0))+1
	var shared:=0
	for edge in edges:
		if edges[edge].size()==2:shared+=1
	check(count==shared and count>30 and count<350 and invalid==0,"every stitch maps one-to-one to actual two-panel edge with valid outward basis")
	var r=Robot.instantiate();root.add_child(r);r.position=Vector3(0,.66,0)
	await ticks(2)
	var cm:float=r.chassis.mass;var wm:float=r.wheel.mass;var cr:RID=r.chassis.get_rid();var wr:RID=r.wheel.get_rid();var axle:Node=r.axle
	var costume=Shell.instantiate();check(costume.attach_to(r),"real native costume attach")
	var stats:Dictionary=costume.cosmetic_snapshot();var rendered:=0;var groups:=0;var resources_ok:=true
	for id in Felt.IDS:
		var region:Node3D=costume.get_node("FeltShell/ShellRegion_"+id)
		var node:MultiMeshInstance3D=region.get_node_or_null("FeltStitches")
		if seams[id].is_empty():resources_ok=resources_ok and node==null;continue
		resources_ok=resources_ok and is_instance_valid(node) and node.get_parent()==region
		var mm:MultiMesh=node.multimesh
		resources_ok=resources_ok and mm.mesh is CapsuleMesh and mm.instance_count==seams[id].size() and node.material_override is StandardMaterial3D
		rendered+=mm.instance_count;groups+=1
	check(resources_ok and rendered==count and stats.stitch_instances==count and groups<=6 and stats.fur_instances==465,"bounded native MultiMesh resources attached to correct regions; prior fur unchanged")
	var mask:Node3D=costume.get_node("FeltShell")
	costume.set_under_shell_preview(true);check(not mask.visible and costume.get_node("UnderShellPreview").visible,"existing hidden interior preview hides all stitches with shell")
	costume.set_under_shell_preview(false);check(mask.visible and not costume.get_node("UnderShellPreview").visible,"restored intact shell includes stitches")
	check(r.chassis.mass==cm and r.wheel.mass==wm and r.chassis.get_rid()==cr and r.wheel.get_rid()==wr and r.axle==axle and costume.find_children("*","CollisionShape3D",true,false).is_empty(),"no collision, mass, native actor or joint change")
	print("STITCHES ",JSON.stringify({"count":count,"shared_edges":shared,"pairs":pair_count,"groups":groups,"invalid":invalid,"max_basis_error":max_error,"fur":stats.fur_instances,"checks":checks,"failures":failures}))
	quit(1 if failures else 0)
