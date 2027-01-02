extends Node3D
## Original oversized greenhouse drain/service gallery. Surface geometry and
## physical markers only: no actor control, scoring, artificial force or warp.
signal marker_crossed(id:String, position:Vector3)
const ROOM_VERSION:=1
const START:=Vector3(0,.66,6)
var _expected_actor:RigidBody3D
var _markers:Dictionary={}
var surfaces:Dictionary={}
var palette:Dictionary={}
func spawn_transform()->Transform3D:
	return Transform3D(Basis.IDENTITY,START)
func bind_actor(chassis:RigidBody3D)->void:
	_expected_actor=chassis
func marker_positions()->Dictionary:
	return _markers.duplicate(true)
func _mat(c:Color,metal:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.metallic=metal;m.roughness=.72
	return m
func _ready()->void:
	palette={"concrete":_mat(Color("#888e79")),"copper":_mat(Color("#8e6f49"),.55),"teal":_mat(Color("#47766e"),.42),"dark":_mat(Color("#374c4b"),.5),"green":_mat(Color("#b6cb83")),"amber":_mat(Color("#efb55f"))}
	_build()
	preload("res://world/condensate_spillway.gd").new().build(self)
	preload("res://world/hanging_garden.gd").new().build(self)
	preload("res://world/turnback_bowl.gd").new().build(self)
	preload("res://world/drum_bay.gd").new().build(self)
func _visual_box(parent:Node3D,pos:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=size
	var mesh:=MeshInstance3D.new();mesh.mesh=m;mesh.position=pos;mesh.material_override=mat
	parent.add_child(mesh);return mesh
func _deck(id:String,a:Vector3,b:Vector3,width:float,material:String)->StaticBody3D:
	var along:Vector3=(b-a).normalized()
	var cross:Vector3=Vector3.UP.cross(along).normalized()
	var normal:Vector3=along.cross(cross).normalized()
	var length:=a.distance_to(b)
	var body:=StaticBody3D.new()
	body.name=id;body.collision_layer=1;body.collision_mask=0
	add_child(body)
	body.transform=Transform3D(Basis(cross,normal,along),(a+b)*.5-normal*.18)
	var size:=Vector3(width,.36,length+.06)
	var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;col.shape=box;body.add_child(col)
	_visual_box(body,Vector3.ZERO,size,palette[material])
	for sign_ in [-1.,1.]:
		_visual_box(body,Vector3(sign_*(width*.5-.16),.191,0),Vector3(.16,.018,length),palette.green)
	surfaces[id]=body
	return body
func _mesh(parent:Node3D,vertices:Array[Vector3],mat:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,vertices.size(),3):
		var a:=vertices[i];var b:=vertices[i+1];var c:=vertices[i+2]
		var normal:Vector3=(c-a).cross(b-a).normalized()
		if normal.y<0:
			var temp:=b;b=c;c=temp;normal=-normal
		for v in [a,b,c]:st.set_normal(normal);st.add_vertex(v)
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.material_override=mat;parent.add_child(m)
func _prism(body:StaticBody3D,a:Vector3,b:Vector3,c:Vector3)->void:
	var shape:=ConvexPolygonShape3D.new();var d:=Vector3.DOWN*.34
	shape.points=PackedVector3Array([a,b,c,a+d,b+d,c+d])
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
func _bank_ring(centres:Array[Vector3],banks:Array[float],i:int,width:float)->Array[Vector3]:
	var tangent:Vector3=(centres[mini(i+1,centres.size()-1)]-centres[maxi(0,i-1)]).normalized()
	var across:Vector3=Vector3.UP.cross(tangent).normalized().rotated(tangent,deg_to_rad(banks[i]))
	var c:Vector3=centres[i]
	return [c-across*width*.5,c+across*width*.5]
func _curved_deck(id:String,centres:Array[Vector3],banks:Array[float],width:float)->void:
	for i in centres.size()-1:
		var a:=_bank_ring(centres,banks,i,width);var b:=_bank_ring(centres,banks,i+1,width)
		var body:=StaticBody3D.new();body.name=id+"%02d"%i;body.collision_layer=1;body.collision_mask=0;add_child(body)
		_prism(body,a[0],a[1],b[0]);_prism(body,a[1],b[1],b[0])
		_mesh(body,[a[0],a[1],b[0],a[1],b[1],b[0]],palette.teal)
		for edge in [[.04,.075],[.925,.96]]:
			var up:=Vector3.UP*.025
			var l:=a[0].lerp(a[1],edge[0])+up;var r:=a[0].lerp(a[1],edge[1])+up
			var q:=b[0].lerp(b[1],edge[0])+up;var s:=b[0].lerp(b[1],edge[1])+up
			_mesh(body,[l,r,q,r,s,q],palette.green)
		surfaces[body.name]=body
func _marker(id:String,pos:Vector3,size:Vector3,title:String)->void:
	var area:=Area3D.new();area.name=id;area.collision_layer=0;area.collision_mask=2;area.position=pos;add_child(area)
	var shape:=BoxShape3D.new();shape.size=size
	var col:=CollisionShape3D.new();col.shape=shape;area.add_child(col)
	area.body_entered.connect(func(body:Node3D):
		if is_instance_valid(_expected_actor) and body==_expected_actor:
			marker_crossed.emit(id,body.global_position))
	_markers[id]=pos
	var sign:=Label3D.new();sign.text=title;sign.font_size=55;sign.pixel_size=.011
	sign.outline_size=9;sign.modulate=Color("#c5e3a2");sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.position=pos+Vector3.UP*2.0;add_child(sign)
func _frame(x:float,z:float)->void:
	# Oversized original greenhouse structural ribs, decorative and clear of
	# the riding envelope. No environmental scenery pretending to be collision.
	for s in [-1.,1.]:
		_visual_box(self,Vector3(x+s*8,3.1,z),Vector3(.23,8,.28),palette.dark)
	_visual_box(self,Vector3(x,7,z),Vector3(16.4,.3,.27),palette.dark)
	_visual_box(self,Vector3(x,6.72,z),Vector3(2.5,.12,.25),palette.amber)
func _build()->void:
	_deck("Arrival",Vector3(0,0,10),Vector3(0,0,0),12,"concrete")
	# Optional pre-course practice slope behind the normal spawn. The
	# arrival's rear edge connects to an easy, then steeper, graded line
	# with a broad flat turnaround. No marker, timed stage, or shortcut.
	_deck("ArrivalPracticeToe",Vector3(0,0,10),Vector3(0,.32,14),10,"concrete")
	_deck("ArrivalPracticeRise",Vector3(0,.32,14),Vector3(0,1.40,18),10,"teal")
	_deck("ArrivalPracticeCrest",Vector3(0,1.40,18),Vector3(0,1.70,21),10,"copper")
	_deck("ArrivalPracticePad",Vector3(0,1.70,21),Vector3(0,1.70,26),10,"concrete")
	var practice_sign:=Label3D.new();practice_sign.text="PRACTICE SLOPE / RETURN TO ARRIVAL"
	practice_sign.font_size=55;practice_sign.pixel_size=.011;practice_sign.outline_size=9
	practice_sign.modulate=Color("#c5e3a2");practice_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	practice_sign.position=Vector3(-4.3,2.5,14);add_child(practice_sign)
	_deck("Rise",Vector3(0,0,0),Vector3(0,1.4,-8),12,"teal")
	_deck("Crest",Vector3(0,1.4,-8),Vector3(0,1.4,-14),12,"concrete")
	# Lower flowing bypass turns around a condensate tank, and is continuous.
	var centres:Array[Vector3]=[Vector3(-3.2,1.4,-14),Vector3(-3.45,1.0,-18),Vector3(-4.0,.45,-23),Vector3(-3.9,0,-28),Vector3(-3.2,0,-34)]
	var banks:Array[float]=[0.,6.,10.,5.,0.]
	_curved_deck("Gutter",centres,banks,5.65)
	# Raised launch line is separately visible; the actual two metre gap
	# opens over a lower catch rather than a kill plane or invisible bridge.
	_deck("JumpRunup",Vector3(3.2,1.4,-14),Vector3(3.2,1.4,-20),5.5,"copper")
	_deck("JumpLip",Vector3(3.2,1.4,-20),Vector3(3.2,1.7,-22),5.5,"copper")
	_deck("Receiver",Vector3(3.2,1.12,-24.15),Vector3(3.2,.75,-28.5),5.5,"teal")
	_deck("ReceiverExit",Vector3(3.2,.75,-28.5),Vector3(3.2,0,-34),5.5,"teal")
	# Real lower catch under the void and broad outward return. Its top is
	# safely beneath the receiving deck and physically connects around it.
	_deck("CatchFloor",Vector3(5.8,-.9,-20.8),Vector3(5.8,-.9,-35),10.2,"dark")
	_deck("CatchTurn",Vector3(5.8,-.9,-35),Vector3(9.0,-.9,-35),4.7,"dark")
	_deck("CatchReturn",Vector3(9.0,-.9,-35),Vector3(9.0,0,-41),3.4,"teal")
	_deck("Finish",Vector3(0,0,-34),Vector3(0,0,-45),15,"concrete")
	_deck("ReturnTurnPad",Vector3(9.0,0,-41),Vector3(9.0,0,-45),3.8,"teal")
	_deck("FinishReturnLink",Vector3(9.0,0,-42.2),Vector3(6.2,0,-42.2),2.4,"concrete")
	# Physical side beam on the crest, tagged only as potential future grind.
	var beam:=_deck("PracticeBeam",Vector3(-5.0,1.65,-9),Vector3(-5.0,1.65,-13.2),.56,"copper")
	beam.add_to_group("roborolly_grind_surface")
	beam.set_meta("surface_id","greenhouse_crest_beam")
	_marker("arrival",Vector3(0,.8,3),Vector3(10,2.1,1),"CONDENSATE GALLERY")
	_marker("crest",Vector3(0,2.2,-12),Vector3(11,2.1,1),"GUTTER / JUMP")
	_marker("gutter",Vector3(-3.9,1.25,-23),Vector3(5.0,2.0,1.2),"LOW GUTTER")
	_marker("launch",Vector3(3.2,2.5,-21.3),Vector3(5,2.1,.7),"CHARGE / RELEASE")
	_marker("receive",Vector3(3.2,1.6,-28.5),Vector3(5,2.2,1.0),"RECEIVING TRAY")
	_marker("catch",Vector3(5.8,-.23,-24),Vector3(9.5,1.2,1.5),"LOW CATCH / TURN RIGHT")
	_marker("catch_escape",Vector3(8.6,-.23,-31),Vector3(3.5,1.5,1.2),"RETURN RAMP")
	for z in [-24.,-28.,-32.]:
		_visual_box(self,Vector3(8.8,-.887,z),Vector3(1.4,.018,.22),palette.green)
	_marker("finish",Vector3(0,.8,-41.5),Vector3(13.5,2.1,2.4),"SERVICE EXIT")
	for z in [7.,-3.,-13.,-23.,-33.,-42.]:_frame(0,z)
	# Original greenhouse palette and very large ornamental tank/pipe forms.
	for p in [Vector3(-7,1.5,-19),Vector3(7.4,1.8,-14),Vector3(-7,1.2,-30)]:
		var m:=CylinderMesh.new();m.top_radius=.8;m.bottom_radius=1.0;m.height=3.2;m.radial_segments=20
		var tank:=MeshInstance3D.new();tank.mesh=m;tank.position=p;tank.material_override=palette.copper;add_child(tank)
		_visual_box(self,p+Vector3.UP*1.7,Vector3(1.8,.20,1.8),palette.dark)
