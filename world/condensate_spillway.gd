extends RefCounted
## Connected optional architectural extension. Original oversized drainage
## machinery, no route steering, force, score or actor state.
const ENTRY:=Vector3(0,.66,-43.1)
func build(room:Node3D)->void:
	# Existing service exit is preserved: the entire shared width opens into
	# a descending transfer bridge with a visible fork.
	room._deck("SpillApron",Vector3(0,0,-45),Vector3(0,-.8,-52),15.0,"concrete")
	var centres:Array[Vector3]=[Vector3(-3.1,-.8,-52),Vector3(-4.3,-1.55,-57),Vector3(-5.4,-2.6,-63),Vector3(-5.0,-3.55,-69),Vector3(-3.1,-4.6,-75)]
	var banks:Array[float]=[0.,12.,7.,-9.,0.]
	room._curved_deck("SpillBank",centres,banks,6.5)
	room._deck("SpillRailRunup",Vector3(3.4,-.8,-52),Vector3(3.4,-1.2,-55),7.2,"copper")
	# Raised continuous narrow physical top and a broad, lower parallel catch.
	# Both ends have connected native surfaces; no air wall or magnet.
	var beam:StaticBody3D=room._deck("SpillRail",Vector3(3.4,-1.2,-55),Vector3(3.4,-3.2,-69),.90,"copper")
	beam.add_to_group("roborolly_grind_surface")
	beam.set_meta("surface_id","condensate_spillway_rail")
	room._deck("SpillUndertray",Vector3(3.4,-1.55,-55),Vector3(3.4,-3.55,-69),7.2,"dark")
	room._deck("SpillRailExit",Vector3(3.4,-3.55,-69),Vector3(3.4,-4.6,-75),7.2,"teal")
	room._deck("SpillBasin",Vector3(0,-4.6,-75),Vector3(0,-4.6,-86),15.0,"concrete")
	room._marker("spill_entry",Vector3(0,.40,-48),Vector3(14,2.1,1.1),"SPILLWAY / PICK A LINE")
	room._marker("spill_bank",Vector3(-5.3,-1.8,-63),Vector3(5.9,2.4,1.0),"SWEPT BANK")
	room._marker("spill_rail",Vector3(3.4,-1.5,-61.8),Vector3(1.15,2.0,1.0),"HOLD SLIDE / GRIND")
	room._marker("spill_undertray",Vector3(5.5,-2.0,-62),Vector3(2.2,2.0,1.1),"LOW TRAY / KEEP ROLLING")
	room._marker("spill_rejoin",Vector3(0,-3.76,-78),Vector3(14.0,2.0,1.1),"CONDENSATE BASIN")
	room._marker("spill_exit",Vector3(0,-3.75,-83.3),Vector3(14.0,2.1,1.5),"SPILLWAY END")
	# Giant segmented collector rings and bright rims outside the usable
	# envelopes; visual only. Geometry and collision remain separately authored.
	for z in [-49.,-57.,-66.,-74.,-83.]:
		var y:float=lerpf(0.,-4.6,clampf((-z-45.)/30.,0.,1.))
		for x in [-9.5,9.5]:
			room._visual_box(room,Vector3(x,y+2.5,z),Vector3(.32,7,.48),room.palette.dark)
			room._visual_box(room,Vector3(x,y+5.8,z),Vector3(.8,.24,.75),room.palette.amber)
		room._visual_box(room,Vector3(0,y+6.,z),Vector3(19.3,.36,.34),room.palette.dark)
	# Lower tray has a deliberately separate visual thread from the copper rail.
	for z in [-57.,-60.,-63.,-66.]:
		var y:float=lerpf(-1.55,-3.55,(-z-55.)/14.)+.023
		room._visual_box(room,Vector3(5.6,y,z),Vector3(.75,.024,.30),room.palette.green)
