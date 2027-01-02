extends Node3D
## Original fictional rolling creature. Game-only assistance on native
## chassis and wheel; no kinematic player motion or route/scoring API.
const Profile = preload("res://physics/rolly_profile.gd")
const INTENT_VERSION := 1
var chassis: RigidBody3D
var wheel: RigidBody3D
var axle: HingeJoint3D
var visual_anchor: Node3D
var expression: Node3D
var heading:=Vector3.FORWARD
var grounded:=false
var support_normal:=Vector3.UP
var lean:=0.0
var charge:=0.0
var _hop_support_loss:=0.0
var hop_count:=0
var last_motor:=0.0
var _grade_brake_memory:=0.0
var last_hop:=Vector3.ZERO
var drive_intent:=0.0
var steer_intent:=0.0
var jump_intent:=false
var brake_intent:=false
var jump_previous:=false
var landed:=false
var slide_intent:=false
var sliding:=false
var grinding:=false
var grind_surface:=""
var slide_coast:=false
var _regripping:=false
var air_trim:=Vector3.ZERO
var air_trim_along:=0.0
var tyre_material:PhysicsMaterial
var _was_grounded:=false
# The normal cross-product error is singular at the antipodal upright
# target. A small bounded error floor there is equivalent to an ordinary
# 11.5-degree tilt correction and uses the existing balance torque cap.
const INVERTED_UP_DOT:=-.995
const INVERTED_ERROR_FLOOR:=.20
var inverted_recovery:=false

## v1: signed normalized drive (+forward/-reverse), steer (+right/-left),
## held jump (release commits) and held brake. Consumers own key/gaze mapping.
func set_intent(drive:float,steer:float,jump_held:bool,braking:bool)->void:
	drive_intent=clampf(drive,-1,1) if is_finite(drive) else 0.0
	steer_intent=clampf(steer,-1,1) if is_finite(steer) else 0.0
	jump_intent=jump_held
	brake_intent=braking

## Optional held input, independent of stable v1 set_intent signature.
## The consumer calls this alongside its ordinary four-argument intent.
func set_slide_intent(held:bool)->void:
	slide_intent=held

func clear_intent()->void:
	set_intent(0,0,false,false)
	slide_intent=false
	air_trim=Vector3.ZERO
	air_trim_along=0.0
	# Focus loss cancels rather than releasing a charged hop.
	jump_previous=false
	charge=0.0
	_hop_support_loss=0.0

func _ready()->void:
	_build()
	heading=-global_basis.z

func _mat(color:Color,metal:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=.72
	return m

func _mesh(parent:Node3D,shape:Mesh,pos:Vector3,mat:Material,rot:=Vector3.ZERO)->MeshInstance3D:
	var inst:=MeshInstance3D.new()
	inst.mesh=shape
	inst.position=pos
	inst.rotation=rot
	inst.material_override=mat
	parent.add_child(inst)
	return inst

func _sphere(parent:Node3D,pos:Vector3,r:float,scale_factor:Vector3,mat:Material)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=r
	m.height=r*2
	m.radial_segments=20
	m.rings=10
	var inst:=_mesh(parent,m,pos,mat)
	inst.scale=scale_factor
	return inst

func _disc(parent:Node3D,r:float,h:float,mat:Material)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=32
	return _mesh(parent,m,Vector3.ZERO,mat,Vector3(0,0,PI/2))

func _build()->void:
	chassis=RigidBody3D.new()
	chassis.name="Chassis"
	chassis.mass=Profile.CHASSIS_MASS
	chassis.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	chassis.center_of_mass=Vector3(0,.13,0)
	chassis.can_sleep=false
	chassis.contact_monitor=true
	chassis.max_contacts_reported=12
	chassis.angular_damp=.65
	chassis.linear_damp=.025
	chassis.collision_layer=2;chassis.collision_mask=1
	add_child(chassis)
	var shell_collision:=CollisionShape3D.new()
	var shell:=SphereShape3D.new()
	shell.radius=.39
	shell_collision.shape=shell
	shell_collision.position=Vector3(0,.60,0)
	chassis.add_child(shell_collision)
	# Original prototype toy silhouette. Cosmetic children only; future artist
	# may replace this smooth shell under the stable VisualAnchor.
	visual_anchor=Node3D.new()
	visual_anchor.name="VisualAnchor"
	chassis.add_child(visual_anchor)
	var shell_mat:=_mat(Color("#b1bf85"))
	var dark:=_mat(Color("#27363a"),.35)
	var copper:=_mat(Color("#c58a54"),.5)
	_sphere(visual_anchor,Vector3(0,.66,0),.43,Vector3(1,.92,1.08),shell_mat)
	_sphere(visual_anchor,Vector3(0,.35,0),.24,Vector3(.84,1.0,.8),dark)
	expression=Node3D.new()
	expression.name="ExpressionAnchor"
	expression.position=Vector3(0,.77,-.28)
	visual_anchor.add_child(expression)
	for x in [-.14,.14]:
		_sphere(expression,Vector3(x,.02,-.13),.088,Vector3(.75,1,.5),dark)
		var ear:=_sphere(visual_anchor,Vector3(x*1.85,1.0,-.01),.14,Vector3(.65,1.5,.65),copper)
		ear.rotation.z=-x*2.4
	wheel=RigidBody3D.new()
	wheel.name="Wheel"
	wheel.mass=Profile.WHEEL_MASS
	wheel.can_sleep=false
	wheel.continuous_cd=true
	wheel.contact_monitor=true
	wheel.max_contacts_reported=12
	wheel.angular_damp=.035
	wheel.linear_damp=.025
	wheel.collision_layer=4;wheel.collision_mask=1
	tyre_material=PhysicsMaterial.new()
	tyre_material.friction=Profile.ROLL_GRIP
	tyre_material.bounce=.015
	wheel.physics_material_override=tyre_material
	add_child(wheel)
	var shape:=CollisionShape3D.new()
	var disc:=CylinderShape3D.new()
	disc.radius=Profile.RADIUS;disc.height=.38
	shape.shape=disc;shape.rotation.z=PI/2
	wheel.add_child(shape)
	_disc(wheel,Profile.RADIUS,.38,_mat(Color("#2a3434")))
	_disc(wheel,.43,.41,copper)
	_disc(wheel,.16,.44,dark)
	axle=HingeJoint3D.new()
	axle.name="Axle"
	axle.rotation.y=PI/2
	add_child(axle)
	axle.node_a=axle.get_path_to(chassis)
	axle.node_b=axle.get_path_to(wheel)
	axle.exclude_nodes_from_collision=true
	axle.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR,false)

func _update_slide(hit:Dictionary,planar:Vector3,dt:float)->void:
	var was_sliding:=sliding
	var threshold:=Profile.SLIDE_EXIT_SPEED if sliding else Profile.SLIDE_ENTER_SPEED
	sliding=slide_intent and grounded and not brake_intent and planar.length()>=threshold
	grinding=false
	grind_surface=""
	slide_coast=false
	# The support ray has already been paired with the actual native wheel
	# contact. Only a tagged narrow beam's top face and aligned motion can
	# enter grind. No guide force, attachment, scoring or transform write.
	if sliding:
		var surface:=hit.collider as Node3D
		if is_instance_valid(surface) and surface.is_in_group("roborolly_grind_surface"):
			var rail_up:=surface.global_basis.y.normalized()
			var tangent:Vector3=wheel.linear_velocity
			tangent-=rail_up*tangent.dot(rail_up)
			var rail_axis:=surface.global_basis.z.normalized()
			var surface_id:=str(surface.get_meta("surface_id",""))
			if not surface_id.is_empty() and support_normal.dot(rail_up)>.92 and tangent.length()>.85 and absf(tangent.normalized().dot(rail_axis))>=Profile.GRIND_ALIGNMENT:
				grinding=true
				grind_surface=surface_id
	var friction:=Profile.GRIND_GRIP if grinding else Profile.SLIDE_GRIP if sliding else Profile.ROLL_GRIP
	# A broad fast slide can leave the tyre almost sideways to its actual
	# travel. Abrupt full grip then catches the native wheel and tips the
	# chassis. Ramp back only on real support and meaningful lateral motion;
	# ordinary straight/slow release, air and renewed slide remain exact.
	var side:=absf(planar.dot(chassis.global_basis.x.normalized()))
	if sliding or not grounded:
		_regripping=false
	elif was_sliding:
		_regripping=planar.length()>4.0 and side>2.5
	if _regripping:
		var blend:=smoothstep(1.0,5.0,side)
		var target:=lerpf(Profile.ROLL_GRIP,.25,blend)
		friction=move_toward(tyre_material.friction,target,dt*1.7)
		if is_equal_approx(friction,Profile.ROLL_GRIP):_regripping=false
	if not is_equal_approx(tyre_material.friction,friction):
		tyre_material.friction=friction

func _physics_process(dt:float)->void:
	if not is_instance_valid(chassis):return
	var space:=get_world_3d().direct_space_state
	var probe:=PhysicsRayQueryParameters3D.create(wheel.global_position,wheel.global_position+Vector3.DOWN*(Profile.RADIUS+.15),1)
	var hit:=space.intersect_ray(probe)
	# Separation is measured along the actual paired support normal, not
	# world vertical: a fast climbing tyre can have positive vertical speed
	# while still rolling tangentially on a real static slope.
	grounded=not hit.is_empty() and wheel.get_contact_count()>0 and hit.collider in wheel.get_colliding_bodies() and hit.normal.y>.36 and wheel.linear_velocity.dot(hit.normal)<1.5
	support_normal=hit.normal if grounded else Vector3.UP
	landed=grounded and not _was_grounded
	_was_grounded=grounded
	var planar:=Vector3(chassis.linear_velocity.x,0,chassis.linear_velocity.z)
	var speed:=planar.length()
	_update_slide(hit,planar,dt)
	# In flight the ordinary steering input may trim the fictional creature's
	# arc sideways. Contact, braking and neutral steering cancel trim. The
	# force is horizontal and perpendicular to actual planar motion, with no
	# lift or forward thrust; both existing rigid bodies share acceleration.
	air_trim=Vector3.ZERO
	air_trim_along=0.0
	if not grounded and wheel.get_contact_count()==0 and chassis.get_contact_count()==0 and not brake_intent and speed>=Profile.AIR_TRIM_MIN_SPEED and absf(steer_intent)>.01:
		var travel:=planar/speed
		var right:=heading.cross(Vector3.UP).normalized()
		air_trim=(right-travel*right.dot(travel))*steer_intent*Profile.AIR_TRIM_ACCEL
		air_trim_along=air_trim.dot(travel)
		chassis.apply_central_force(air_trim*chassis.mass)
		wheel.apply_central_force(air_trim*wheel.mass)
	# Look-ahead heading is game intent; the actual physical body follows
	# only through bounded torques, preserving momentum through turns.
	var turn_rate:=lerpf(2.6,1.05,clampf(speed/8,0,1))
	# A full yaw-rate demand on the normal tyre at sprint speed can create
	# a near-sideways chassis even without losing support. Broaden only
	# supported ordinary rolling arcs; no velocity or force override, and
	# existing air trim, low-speed pivot, slide/grind and braking stay intact.
	if grounded and not sliding and not brake_intent and speed>Profile.ROLL_TURN_BLEND_START:
		var blend:=smoothstep(Profile.ROLL_TURN_BLEND_START,Profile.ROLL_TURN_BLEND_FULL,speed)
		turn_rate=lerpf(turn_rate,minf(turn_rate,Profile.ROLL_FAST_CURVE_LIMIT/speed),blend)
	heading=heading.rotated(Vector3.UP,-steer_intent*turn_rate*dt).normalized()
	var axis:=chassis.global_basis.x.normalized()
	var relative_rate:float=(wheel.angular_velocity-chassis.angular_velocity).dot(axis)
	var desired:=-(Profile.DRIVE_RATE if drive_intent>=0 else Profile.REVERSE_RATE)*drive_intent
	last_motor=0.0
	# Fictional game brake: supported slope creep keeps accumulating the
	# same axle braking effort, while flat, flight and released brake use
	# the original response. No new force or frozen body transform.
	if brake_intent and grounded and support_normal.y<.985:
		_grade_brake_memory=clampf(_grade_brake_memory-relative_rate*8.0*dt,-45.0,45.0)
	else:
		_grade_brake_memory=0.0
	if brake_intent or absf(drive_intent)>.01:
		var motor_cap:=Profile.BRAKE_LIMIT if brake_intent else Profile.MOTOR_LIMIT
		# Fictional game-feel: an unmistakable opposite drive at rolling
		# speed uses some of the existing braking effort before driving
		# the other way. Remain ordinary at low speed and in slide/flight.
		if grounded and not sliding and not slide_intent and not _regripping and not brake_intent and absf(steer_intent)<.1 and absf(drive_intent)>.8:
			var opposed:float=-planar.dot(heading)*signf(drive_intent)
			var commitment:=smoothstep(1.5,5.0,opposed)
			motor_cap=lerpf(motor_cap,Profile.BRAKE_LIMIT,commitment)
		last_motor=clampf(((0.0 if brake_intent else desired)-relative_rate)*(10.5 if brake_intent else 5.5)+_grade_brake_memory,-motor_cap,motor_cap)
	# In a held real slide, matching overspeed freewheels. Braking and
	# intentional reversal still use the existing bounded axle torque.
	if sliding and absf(drive_intent)>.01 and last_motor*drive_intent>0.0:
		last_motor=0.0
		slide_coast=true
	wheel.apply_torque(axis*last_motor)
	chassis.apply_torque(-axis*last_motor)
	lean=clampf(steer_intent*speed*.035,-.25,.25)
	var upright_target:=Vector3.UP.rotated(heading,lean).rotated(axis,-drive_intent*.035)
	var body_up:=chassis.global_basis.y
	var error:=body_up.cross(upright_target)
	# When resting on the shell exactly upside down, cross() approaches
	# zero even though the desired attitude is a half turn away. Do not
	# wait for rounding noise to tip the toy. Preserve the actual error
	# direction where meaningful; its exact antipodal tie is a roll about
	# the current heading. Native contact, gravity and the same capped
	# tilt torque perform the recovery. Never add lift or use it in flight
	# or on a supported wheel, including ordinary slide/grind.
	inverted_recovery=not grounded and wheel.get_contact_count()==0 and chassis.get_contact_count()>0 and body_up.dot(upright_target)<INVERTED_UP_DOT
	if inverted_recovery:
		var correction:=error.normalized() if error.length_squared()>.0001 else (heading-body_up*heading.dot(body_up)).normalized()
		error=correction*INVERTED_ERROR_FLOOR
	var angular:=chassis.angular_velocity
	var tilt_torque:Vector3=((error*185.0)-(angular-Vector3.UP*angular.y)*20.0).limit_length(Profile.BALANCE_LIMIT)
	var facing:Vector3=-chassis.global_basis.z
	facing.y=0
	facing=facing.normalized()
	var yaw_error:=facing.signed_angle_to(heading,Vector3.UP)
	var yaw_torque:=clampf(yaw_error*185.0-angular.y*10.0,-Profile.TURN_LIMIT,Profile.TURN_LIMIT)
	chassis.apply_torque(tilt_torque+Vector3.UP*yaw_torque)
	# Small authored transitions can briefly lose native contact. Carry only
	# charge already earned while held; flight cannot charge or launch.
	# A long gap, brake, release or explicit focus-clear consumes that hold.
	if brake_intent:
		charge=0.0
		_hop_support_loss=0.0
	elif jump_intent:
		if grounded:
			_hop_support_loss=0.0
			charge=minf(1.0,charge+dt/Profile.HOP_CHARGE_SECONDS)
		else:
			_hop_support_loss+=dt
			if _hop_support_loss>Profile.HOP_CONTACT_GRACE:
				charge=0.0
	elif jump_previous:
		if grounded and charge>.015:
			# Deliberate game hop: a single finite physical impulse on each
			# connected body, no position/velocity assignment or midair hop.
			var rise:=lerpf(Profile.SHORT_HOP,Profile.HOP_VERTICAL,charge)
			var launch:Vector3=Vector3.UP*rise+heading*(Profile.HOP_FORWARD*charge*signf(drive_intent))
			chassis.apply_central_impulse(launch*chassis.mass)
			wheel.apply_central_impulse(launch*wheel.mass)
			last_hop=launch
			hop_count+=1
		charge=0.0
		_hop_support_loss=0.0
	else:
		charge=0.0
		_hop_support_loss=0.0
	jump_previous=jump_intent

## Fresh dictionary, read-only values. Route ownership remains external.
func motion_snapshot()->Dictionary:
	if not is_instance_valid(chassis):return {}
	return {"version":INTENT_VERSION,"position":chassis.global_position,"velocity":chassis.linear_velocity,
		"speed":chassis.linear_velocity.length(),"heading":heading,"grounded":grounded,
		"support_normal":support_normal,"contact_count":wheel.get_contact_count(),"lean":lean,
		"upright":chassis.global_basis.y.dot(Vector3.UP),"inverted_recovery":inverted_recovery,"charge":charge,"hop_count":hop_count,
		"last_hop":last_hop,"landed":landed,"motor":last_motor,"brake":brake_intent,
		"airborne":not grounded,"air_trim":air_trim,"air_trim_along":air_trim_along,"slide":sliding,"grind":grinding,"grind_surface":grind_surface,"slide_coast":slide_coast,"tyre_friction":tyre_material.friction}
