extends RefCounted
## Condensate Turnback: optional continuous physical practice loop beyond
## GardenEnd, returning to the very same deck. Separate broad bank and
## lower inside recovery apron share vertices. No timed stage or robot API.
const SEGMENTS:=12
const CENTRE:=Vector2(10.,-140.)
func _ring(i:int)->Array[Vector3]:
	var theta:=PI*float(i)/float(SEGMENTS)
	var radial:=Vector2(-cos(theta),-sin(theta))
	var ease:=sin(theta)
	var y:=lerpf(-8.4,-8.6,float(i)/float(SEGMENTS))-1.1*ease
	var bank:=tan(deg_to_rad(18.0*ease))*3.
	var outer:=CENTRE+radial*13.
	var seam:=CENTRE+radial*7.
	var inner:=CENTRE+radial*3.8
	return [Vector3(inner.x,y-bank-.4*ease,inner.y),Vector3(seam.x,y-bank,seam.y),Vector3(outer.x,y+bank,outer.y)]
# An outer shoulder climbs gently off the original rim. Taper it
# near the entry and return junctions; inner point is the exact original
# rim vertex, not a second overlapping floor or invisible bumper.
func _runoff(i:int)->Array[Vector3]:
	var edge:=_ring(i)[2]
	var radial:=Vector3(edge.x-CENTRE.x,0,edge.z-CENTRE.y).normalized()
	var ease:=sin(PI*float(i)/float(SEGMENTS))
	var width:=.35+3.40*ease
	return [edge,edge+radial*width+Vector3.UP*(.22*width)]
func _strip(room:Node3D,id:String,a:Array[Vector3],b:Array[Vector3],left:int,right:int,material:String)->void:
	var body:=StaticBody3D.new();body.name=id;body.collision_layer=1;body.collision_mask=0;room.add_child(body)
	room._prism(body,a[left],a[right],b[left]);room._prism(body,a[right],b[right],b[left])
	var vertices:Array[Vector3]=[a[left],a[right],b[left],a[right],b[right],b[left]]
	room._mesh(body,vertices,room.palette[material])
	if right==2:
		var up:=Vector3.UP*.025
		var l:=a[left].lerp(a[right],.94)+up;var r:=a[left].lerp(a[right],.98)+up
		var q:=b[left].lerp(b[right],.94)+up;var s:=b[left].lerp(b[right],.98)+up
		var stripe:Array[Vector3]=[l,r,q,r,s,q]
		room._mesh(body,stripe,room.palette.green)
	room.surfaces[id]=body
func build(room:Node3D)->void:
	room._deck("TurnbackEntry",Vector3(1.5,-7.4,-128),Vector3(1.5,-8.4,-140),12.0,"concrete")
	# A connected optional rhythm line beside the ordinary entry. Two
	# broad low rollers let the player practice crest timing/coast before
	# merging back onto the main entry at matching grade. Shared vertices
	# use the same native mesh/collider prism helper as the bowl.
	# At the merge, the inner edge meets the existing entry's actual
	# left edge at x=-4.5 and the same grade, without overlapping floors.
	var roller_points:Array[Vector2]=[
		Vector2(-128,-7.4),Vector2(-129.2,-7.25),Vector2(-130.4,-7.19),
		Vector2(-131.7,-7.50),Vector2(-132.7,-7.70),Vector2(-133.65,-7.58),
		Vector2(-134.5,-7.50),Vector2(-135.8,-7.82),Vector2(-136.9,-7.4-(136.9-128.)/12.),
		Vector2(-138.2,-8.25),Vector2(-139.5,-7.4-(139.5-128.)/12.)]
	for i in roller_points.size()-1:
		var a:Array[Vector3]=[Vector3(-7.475,roller_points[i].y,roller_points[i].x),Vector3(-4.5 if i>=8 else -4.725,roller_points[i].y,roller_points[i].x)]
		var b:Array[Vector3]=[Vector3(-7.475,roller_points[i+1].y,roller_points[i+1].x),Vector3(-4.5 if i+1>=8 else -4.725,roller_points[i+1].y,roller_points[i+1].x)]
		var id:="TurnbackEntryRoller%02d"%i
		_strip(room,id,a,b,0,1,"copper")
		var lift:=Vector3.UP*.025
		var aa:=a[0].lerp(a[1],.06)+lift;var ab:=a[0].lerp(a[1],.11)+lift
		var ba:=b[0].lerp(b[1],.06)+lift;var bb:=b[0].lerp(b[1],.11)+lift
		var stripe:Array[Vector3]=[aa,ab,ba,ab,bb,ba]
		room._mesh(room.surfaces[id],stripe,room.palette.green)

	for i in SEGMENTS:
		var a:=_ring(i);var b:=_ring(i+1)
		_strip(room,"TurnbackApron%02d"%i,a,b,0,1,"dark")
		_strip(room,"TurnbackRim%02d"%i,a,b,1,2,"teal")
		_strip(room,"TurnbackRimRunoff%02d"%i,_runoff(i),_runoff(i+1),0,1,"dark")
	room._deck("TurnbackExitMerge",Vector3(18.5,-8.6,-140),Vector3(18.5,-8.2,-133),10.3,"concrete")
	var centres:Array[Vector3]=[];var banks:Array[float]=[]
	for i in range(7):
		var a:=PI*.5*float(i)/6.
		centres.append(Vector3(13.5+6.5*cos(a),lerpf(-8.2,-7.4,float(i)/6.),-133.+6.5*sin(a)))
		banks.append(8.*sin(2.*a))
	room._curved_deck("TurnbackExitCurve",centres,banks,7.5)
	room._deck("TurnbackExitLink",Vector3(13.5,-7.4,-126.5),Vector3(7.4,-7.4,-126.5),4.5,"concrete")
	room._marker("turnback_entry",Vector3(1.5,-7.05,-132),Vector3(11,2.0,1.2),"TURNBACK BOWL / KEEP ROLLING")
	room._marker("turnback_rim",Vector3(10,-8.9,-150),Vector3(1.55,2.8,5.4),"HIGH SWEEP")
	room._marker("turnback_apron",Vector3(10,-9.7,-145.5),Vector3(1.55,2.6,2.4),"LOW INSIDE RECOVERY")
	room._marker("turnback_return",Vector3(18.5,-7.9,-136),Vector3(9,2.0,1.2),"RETURN TO GARDEN")
	room._marker("turnback_rejoin",Vector3(9,-6.65,-126.5),Vector3(1.1,2.0,4.2),"GARDEN DECK")
	# Decorative water channels and supports are entirely outside the
	# actual swept surface. The banking and apron stay exposed.
	for i in range(0,SEGMENTS+1,2):
		var edge:=_runoff(i)[1]
		var radial:=Vector3(edge.x-CENTRE.x,0,edge.z-CENTRE.y).normalized()
		var p:=edge+radial*.8
		room._visual_box(room,p+Vector3.DOWN*1.6,Vector3(.48,3.3,.48),room.palette.dark)
		room._visual_box(room,p+Vector3.UP*.3,Vector3(.68,.3,.68),room.palette.copper)
