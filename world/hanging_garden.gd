extends RefCounted
## Original hanging condensate garden: optional connected terrain only.
## No robot, scoring, motion or route automation.
const ENTRY:=Vector3(0,-3.94,-84.5)
func build(room:Node3D)->void:
	room._deck("CanopyApproach",Vector3(0,-4.6,-86),Vector3(0,-5.0,-92),15.0,"concrete")
	var centres:Array[Vector3]=[Vector3(-3.75,-5,-92),Vector3(-4.7,-5.55,-98),Vector3(-5.4,-6.2,-104),Vector3(-4.8,-7.1,-110),Vector3(-3.5,-7.4,-116)]
	var banks:Array[float]=[0.,14.,9.,-10.,0.]
	room._curved_deck("CanopyBank",centres,banks,7.0)
	room._deck("CanopyRunup",Vector3(3.4,-5,-92),Vector3(3.4,-5,-97),6.8,"copper")
	room._deck("CanopyLip",Vector3(3.4,-5,-97),Vector3(3.4,-4.76,-99),6.8,"copper")
	# An open gap and laterally offset receiver encourage an actual charged
	# hop with airborne trim. A broad physical lower terrace catches misses.
	room._deck("CanopyReceiver",Vector3(4.35,-5.15,-102),Vector3(4.35,-5.65,-108),4.7,"teal")
	room._deck("CanopyReceiverRunout",Vector3(4.35,-5.65,-108),Vector3(3.4,-7.4,-116),5.7,"teal")
	room._deck("CanopyCatch",Vector3(5.4,-7.15,-98.5),Vector3(5.4,-7.4,-116),11.5,"dark")
	room._deck("CanopyCatchExit",Vector3(8.8,-7.4,-116),Vector3(6.2,-7.4,-123),4.5,"dark")
	room._deck("CanopyEnd",Vector3(0,-7.4,-116),Vector3(0,-7.4,-128),15.6,"concrete")
	room._marker("canopy_entry",Vector3(0,-4.04,-88.5),Vector3(14.2,2.45,1.2),"HANGING GARDEN / BANK OR LEAP")
	room._marker("canopy_bank",Vector3(-5.2,-5.38,-104),Vector3(6.1,2.9,1.2),"WIDE BANK")
	room._marker("canopy_takeoff",Vector3(3.4,-4.12,-98.35),Vector3(6.2,2.3,.75),"CHARGE HOP / STEER IN AIR")
	room._marker("canopy_receiver",Vector3(4.35,-4.55,-105),Vector3(4.1,1.35,1.2),"OFFSET RECEIVER")
	room._marker("canopy_catch",Vector3(5.6,-6.72,-104),Vector3(10.4,1.4,1.3),"LOW GARDEN / TURN OUTSIDE")
	room._marker("canopy_rejoin",Vector3(1.3,-6.55,-119),Vector3(17.4,2.2,1.3),"SHARED GARDEN DECK")
	room._marker("canopy_exit",Vector3(0,-6.55,-125),Vector3(14.7,2.2,1.3),"GARDEN END")
	# Suspended original irrigation terraces beyond the collision envelope.
	for z in [-90.,-99.,-108.,-117.,-125.]:
		var y:=lerpf(-5.,-7.4,clampf((-z-92.)/24.,0.,1.))
		for x in [-10.,10.0]:
			room._visual_box(room,Vector3(x,y+3.6,z),Vector3(.4,7.8,.45),room.palette.dark)
			room._visual_box(room,Vector3(x,y+6.9,z),Vector3(2.0,.25,.7),room.palette.green)
			room._visual_box(room,Vector3(x,y+1.15,z),Vector3(1.8,.36,1.4),room.palette.copper)
		room._visual_box(room,Vector3(0,y+7.1,z),Vector3(20.5,.35,.45),room.palette.dark)
	# Tall edge rails are cosmetic paint only, with the real receiver edge
	# already visible through its mesh. Nothing conceals the gap.
	for z in [-103.,-105.,-107.]:
		room._visual_box(room,Vector3(4.35,-5.15-(-z-102.)*.5/6.+.02,z),Vector3(.45,.018,.22),room.palette.amber)

