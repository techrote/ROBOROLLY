extends Camera3D
## Upright orbit camera; only observes the physical chassis.
var _robot:Node
var yaw:=0.0
var elevation:=.42
var distance:=5.8
var _focus:=Vector3.ZERO
var _have_focus:=false
func bind(robot:Node)->bool:
	if not is_instance_valid(robot) or not robot.has_method("motion_snapshot"):return false
	_robot=robot
	recenter()
	_have_focus=false
	update_view(0.0)
	return true
func recenter()->void:
	if not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	var h:Vector3=s.get("heading",Vector3.FORWARD)
	if h.is_finite() and Vector2(h.x,h.z).length()>.001:
		yaw=atan2(-h.x,-h.z)
func orbit(delta:Vector2)->void:
	if not delta.is_finite():return
	yaw=wrapf(yaw-delta.x*.006,-PI,PI)
	elevation=clampf(elevation+delta.y*.004,.16,1.13)
func zoom(delta:float)->void:
	if is_finite(delta):distance=clampf(distance+delta,3.0,10.0)
func forward_flat()->Vector3:return Vector3.FORWARD.rotated(Vector3.UP,yaw)
func right_flat()->Vector3:return Vector3.RIGHT.rotated(Vector3.UP,yaw)
func update_view(dt:float)->void:
	if not is_instance_valid(_robot):return
	var s:Dictionary=_robot.motion_snapshot()
	var p:Vector3=s.get("position",Vector3.ZERO)
	var v:Vector3=s.get("velocity",Vector3.ZERO)
	if not p.is_finite() or not v.is_finite():return
	v.y=0.0
	var wanted:=p+Vector3.UP*.58+(v*.24).limit_length(1.65)
	_focus=wanted if not _have_focus else _focus.lerp(wanted,1.0-exp(-8.0*maxf(0.0,dt)))
	_have_focus=true
	var stretch:=clampf(v.length()*.095,0.0,.85)
	var back:Vector3=-forward_flat()
	var offset:Vector3=back*cos(elevation)+Vector3.UP*sin(elevation)
	var eye:=_focus+offset*(distance+stretch)
	# A ray against actual world geometry keeps the view on the near side;
	# native actor layers 2/4 are deliberately excluded.
	if is_inside_tree():
		var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_focus,eye,1))
		if not hit.is_empty():
			eye=_focus+offset*maxf(.25,_focus.distance_to(hit.position)-.12)
	global_position=eye
	look_at(_focus,Vector3.UP)
	fov=lerpf(61.0,69.0,clampf(v.length()/9.0,0.0,1.0))
func _physics_process(dt:float)->void:update_view(dt)

