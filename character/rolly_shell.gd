extends Node3D
## Original synthetic-felt character costume. Attaches only to the physical
## actor's VisualAnchor. No collision/mass, scoring, body transform or damage.
const Felt=preload("res://art/felt_panels.gd")
const VERSION:=1
var _robot:Node3D
var _old_visibility:Dictionary={}
var _shell:Node3D
var _under:Node3D
var _regions:Dictionary={}
var _eyes:Array[Node3D]=[]
var _pupils:Array[MeshInstance3D]=[]
var _ears:Array[Node3D]=[]
var _built:=false
var _preview:=false
var _clock:=0.0
var _blink:=1.0
var _slide_brace:=0.0
var _fur_count:=0
var _stitch_count:=0
func _ready()->void:_build()
func region_ids()->PackedStringArray:return PackedStringArray(Felt.IDS)
func _mat(c:Color,metal:=0.0,emission:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=.88 if metal==0 else .34
	if emission>0:
		m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=emission
	return m
func _mesh(parent:Node3D,m:Mesh,pos:Vector3,mat:Material)->MeshInstance3D:
	var a:=MeshInstance3D.new();a.mesh=m;a.position=pos;a.material_override=mat;parent.add_child(a);return a
func _oval(parent:Node3D,pos:Vector3,r:float,scale_:Vector3,mat:Material)->MeshInstance3D:
	var m:=SphereMesh.new();m.radius=r;m.height=2*r;m.radial_segments=20;m.rings=10
	var a:=_mesh(parent,m,pos,mat);a.scale=scale_;return a
func _box(parent:Node3D,pos:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=size;return _mesh(parent,m,pos,mat)
func _build()->void:
	if _built:return
	_built=true
	_shell=Node3D.new();_shell.name="FeltShell";add_child(_shell)
	_under=Node3D.new();_under.name="UnderShellPreview";_under.visible=false;add_child(_under)
	var colors:Dictionary={"crown":Color("#8d9c58"),"face":Color("#534d3d"),"left":Color("#a6a35e"),"right":Color("#929b62"),"back":Color("#69816b"),"bib":Color("#ddbd80")}
	var panels:Dictionary=Felt.make_panels()
	var groups:Dictionary=Felt.fur_transforms()
	var seams:Dictionary=Felt.seam_stitches()
	var thread_mesh:=Felt.stitch_mesh()
	for id in Felt.IDS:
		var region:=Node3D.new();region.name="ShellRegion_"+id;region.set_meta("region_id",id)
		_shell.add_child(region);_regions[id]=region
		_mesh(region,panels[id],Vector3.ZERO,_mat(colors[id]))
		var entries:Array=groups[id]
		if not entries.is_empty():
			var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true
			mm.mesh=Felt.tuft_mesh();mm.instance_count=entries.size()
			for i in entries.size():
				mm.set_instance_transform(i,entries[i].transform)
				mm.set_instance_color(i,Color(entries[i].shade,entries[i].shade,entries[i].shade))
			var tuft:=MultiMeshInstance3D.new();tuft.name="FeltTufts";tuft.multimesh=mm
			var fur_mat:=_mat(colors[id]);fur_mat.vertex_color_use_as_albedo=true;tuft.material_override=fur_mat
			region.add_child(tuft);_fur_count+=entries.size()
		var stitches:Array=seams[id]
		if not stitches.is_empty():
			var thread:=MultiMesh.new();thread.transform_format=MultiMesh.TRANSFORM_3D;thread.mesh=thread_mesh;thread.instance_count=stitches.size()
			for i in stitches.size():thread.set_instance_transform(i,stitches[i].transform)
			var seam:=MultiMeshInstance3D.new();seam.name="FeltStitches";seam.multimesh=thread
			# Original warm thread accents on the dark mask; muted umber
			# elsewhere. No noise texture, protected art or expensive hair.
			seam.material_override=_mat(Color("#cbb794") if id=="face" else Color("#635c42"))
			region.add_child(seam);_stitch_count+=stitches.size()
	var eye_base:=_mat(Color("#222e2e"),.28)
	var iris:=_mat(Color("#ffcd77"),.05,1.1)
	var pupil_mat:=_mat(Color("#293233"),.05)
	var copper:=_mat(Color("#bc8052"),.52)
	var pale:=_mat(Color("#dbb978"))
	var face:Node3D=_regions.face
	_oval(face,Vector3(0,.70,-.414),.235,Vector3(1.29,.73,.21),eye_base)
	for s in [-1.,1.]:
		var eye:=Node3D.new();eye.name="EyeLeft" if s<0 else "EyeRight"
		eye.position=Vector3(s*.106,.724,-.467);face.add_child(eye);_eyes.append(eye)
		_oval(eye,Vector3.ZERO,.085,Vector3(.78,1,.30),iris)
		_pupils.append(_oval(eye,Vector3(0,.004,-.024),.034,Vector3(.82,1,.32),pupil_mat))
		_oval(eye,Vector3(-.011,.026,-.028),.018,Vector3(1,1,.4),_mat(Color("#fff3d2"),0,.3))
		_oval(face,Vector3(s*.115,.835,-.450),.063,Vector3(1,.22,.3),copper)
	# Small copper chin seam and asymmetric plush tabs make the silhouette
	# distinctive without recreating a protected character.
	_oval(face,Vector3(0,.565,-.444),.060,Vector3(1.35,.24,.45),pale)
	var crown:Node3D=_regions.crown
	for s in [-1.,1.]:
		var ear:=Node3D.new();ear.name="FeltTabLeft" if s<0 else "FeltTabRight"
		ear.position=Vector3(.25*s,.93,.015 if s<0 else .045)
		crown.add_child(ear);_ears.append(ear)
		_oval(ear,Vector3(0,.088,0),.125,Vector3(.68,1.48 if s<0 else 1.16,.48),_mat(colors.crown))
		_oval(ear,Vector3(0,.088,-.042),.074,Vector3(.64,1.28,.35),pale)
		ear.rotation.z=-s*.25
	# Cosmetic-only interior chassis mock assembly. The actual game chassis
	# and axle remain intact underneath; this is a reveal preview, not damage.
	var metal:=_mat(Color("#485c5a"),.8)
	var brass:=_mat(Color("#ce965b"),.72)
	_oval(_under,Vector3(0,.61,0),.31,Vector3(.90,1,.95),metal)
	for s in [-1.,1.]:
		_box(_under,Vector3(s*.21,.56,0),Vector3(.10,.53,.36),brass)
		for i in 3:
			_oval(_under,Vector3(s*.285,.44+float(i)*.16,-.04),.07,Vector3(.48,1,1),eye_base)
	_box(_under,Vector3(0,.36,0),Vector3(.33,.22,.34),metal)
	_oval(_under,Vector3(0,.73,-.295),.18,Vector3(1.27,.70,.44),eye_base)
	for s in [-1.,1.]:_oval(_under,Vector3(s*.085,.73,-.373),.052,Vector3(1,1,.4),iris)
	_oval(_under,Vector3(0,.95,.03),.09,Vector3(.8,1,.8),brass)
func attach_to(robot:Node3D)->bool:
	if is_instance_valid(_robot) or not is_instance_valid(robot) or not is_instance_valid(robot.visual_anchor):return false
	_robot=robot
	# Only the original immediate cosmetic pieces; never hide the Chassis,
	# Wheel, collision, or arbitrary new art owned by another lane.
	for child in robot.visual_anchor.get_children():
		if child!=self and (child is MeshInstance3D or child.name=="ExpressionAnchor"):
			_old_visibility[child]=child.visible;child.visible=false
	if get_parent()!=robot.visual_anchor:
		if get_parent()!=null:reparent(robot.visual_anchor,false)
		else:robot.visual_anchor.add_child(self)
	position=Vector3.ZERO;rotation=Vector3.ZERO;scale=Vector3.ONE
	return true
func _exit_tree()->void:
	for node in _old_visibility.keys():
		if is_instance_valid(node):node.visible=_old_visibility[node]
	_old_visibility.clear()
func set_under_shell_preview(enabled:bool)->void:
	_build()
	_preview=enabled;_shell.visible=not enabled;_under.visible=enabled
func cosmetic_snapshot()->Dictionary:
	return {"version":VERSION,"regions":region_ids(),"fur_instances":_fur_count,"stitch_instances":_stitch_count,"under_shell_preview":_preview,"blink":_blink,"slide_brace":_slide_brace}
func _process(dt:float)->void:
	if not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	if s.is_empty():return
	_clock+=dt
	# Supported sliding tucks the plush tabs back, following the
	# character rather than an input key. A brief soft relaxation avoids
	# twitching across contact seams; no change to the physical slide.
	var target_brace:=1.0 if s.get("grounded",false) and s.get("slide",false) and not s.get("brake",false) else 0.0
	_slide_brace=move_toward(_slide_brace,target_brace,maxf(0.0,dt)*(7.0 if target_brace>_slide_brace else 4.0))
	# Read-only expressive squint on charge, blink and slightly banking tabs.
	var blink_phase:=fmod(_clock,4.7)
	var blink:=maxf(.12,absf(blink_phase-4.48)/.15) if blink_phase>4.33 and blink_phase<4.63 else 1.0
	_blink=clampf(blink*(1.0-.30*float(s.charge))*(1.0-.13*_slide_brace),.10,1.0)
	for i in _eyes.size():
		_eyes[i].scale.y=_blink
		_pupils[i].position.x=clampf(float(s.lean)*.07,-.018,.018)
	for i in _ears.size():
		var sign_:float=-1.0 if i==0 else 1.0
		_ears[i].rotation.z=-sign_*.25+float(s.lean)*.60
		_ears[i].rotation.x=clampf(float(s.speed)*.028,0,.22)+.32*_slide_brace
