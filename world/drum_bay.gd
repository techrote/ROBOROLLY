extends RefCounted
## Optional toy machinery in the arrival side bay. Native constraints and
## contact are the only influences on the drum; no scoring or actor control.
const DRUM_START:=Vector3(10,.51,5.1)
func _wall(room:Node3D,id:String,pos:Vector3,size:Vector3,material:String)->StaticBody3D:
	var body:=StaticBody3D.new();body.name=id;body.position=pos
	body.collision_layer=1;body.collision_mask=0;room.add_child(body)
	var sh:=BoxShape3D.new();sh.size=size
	var col:=CollisionShape3D.new();col.shape=sh;body.add_child(col)
	room._visual_box(body,Vector3.ZERO,size,room.palette[material])
	room.surfaces[id]=body
	return body
func _disc(parent:Node3D,r:float,l:float,pos:Vector3,mat:Material)->void:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=l;m.radial_segments=32
	var mesh:=MeshInstance3D.new();mesh.mesh=m;mesh.rotation.z=PI/2;mesh.position=pos;mesh.material_override=mat;parent.add_child(mesh)
func build(room:Node3D)->void:
	# Connect flush to Arrival's east edge (x6), with a separate lane
	# x~7.6 along the open side for entry/exit. No ranked markers or shortcuts.
	room._deck("DrumBayFloor",Vector3(10,0,10),Vector3(10,0,0),8,"concrete")
	_wall(room,"DrumBayEastGuard",Vector3(13.8,.35,5),Vector3(.4,.7,10),"dark")
	_wall(room,"DrumBayNorthGuard",Vector3(10,.35,.2),Vector3(8,.7,.4),"dark")
	_wall(room,"DrumBaySouthGuard",Vector3(10,.35,9.8),Vector3(8,.7,.4),"dark")
	# Low physical guide beams against the retained axle ends, leaving a
	# full-size walking lane outside the track and generous push clearance.
	_wall(room,"DrumBayGuideWest",Vector3(8.85,.13,3.65),Vector3(.20,.26,5.7),"teal")
	_wall(room,"DrumBayGuideEast",Vector3(11.15,.13,3.65),Vector3(.20,.26,5.7),"teal")
	_wall(room,"DrumBayCatchStop",Vector3(10,.65,.86),Vector3(2.1,1.3,.40),"copper")
	_wall(room,"DrumBayRearStop",Vector3(10,.65,8.9),Vector3(2.1,1.3,.35),"copper")
	var drum:=RigidBody3D.new();drum.name="DrumBayRoller";drum.position=DRUM_START
	drum.mass=3.2;drum.collision_layer=1;drum.collision_mask=7
	drum.contact_monitor=true;drum.max_contacts_reported=8;drum.continuous_cd=true
	drum.linear_damp=.16;drum.angular_damp=.08
	# Retained horizontal axle: the visible guides capture lateral movement
	# while the native dynamic body rolls in Z and may lift under contact.
	drum.axis_lock_linear_x=true;drum.axis_lock_angular_y=true;drum.axis_lock_angular_z=true
	var pm:=PhysicsMaterial.new();pm.friction=.65;pm.bounce=.02;drum.physics_material_override=pm
	room.add_child(drum)
	var cylinder:=CylinderShape3D.new();cylinder.radius=.48;cylinder.height=1.65
	var col:=CollisionShape3D.new();col.shape=cylinder;col.rotation.z=PI/2;drum.add_child(col)
	_disc(drum,.48,1.65,Vector3.ZERO,room.palette.copper)
	for x in [-.68,.68]:
		_disc(drum,.482,.16,Vector3(x,0,0),room.palette.dark)
	_disc(drum,.485,.20,Vector3.ZERO,room.palette.green)
	# Paint index on the rotating barrel, not an animated texture.
	room._visual_box(drum,Vector3(0,.465,0),Vector3(1.52,.034,.09),room.palette.amber)
	for z in [2.,3.,4.,5.,6.,7.]:
		room._visual_box(room,Vector3(7.25,.015,z),Vector3(.18,.022,.48),room.palette.green)
	var sign:=Label3D.new();sign.text="ROLL THE DRUM / PUSH & RETURN"
	sign.font_size=55;sign.pixel_size=.011;sign.outline_size=9
	sign.modulate=Color("#c5e3a2");sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.position=Vector3(10,2.8,6.4);room.add_child(sign)
