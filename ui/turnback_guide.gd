extends RefCounted
## Optional untimed turnback guide. Read-only local support and camera-relative
## direction, never markers of earned completion or a movement controller.
const Bowl=preload("res://world/turnback_bowl.gd")
const MARKERS:=["turnback_entry","turnback_rim","turnback_apron","turnback_return","turnback_rejoin"]
const SECTORS:=["ahead","ahead-right","right","back-right","back","back-left","left","ahead-left"]
static func _prefix(surfaces:Array[String],name:String)->bool:
	for surface:String in surfaces:
		if surface.begins_with(name):return true
	return false
static func _flat(v:Vector3)->Vector3:return Vector3(v.x,0.,v.z)
static func direction_text(direction:Vector3,forward:Vector3,right:Vector3)->String:
	var d:=_flat(direction);var f:=_flat(forward);var r:=_flat(right)
	if not d.is_finite() or not f.is_finite() or not r.is_finite() or d.length()<.05 or f.length()<.05 or r.length()<.05:return ""
	var angle:=atan2(d.dot(r.normalized()),d.dot(f.normalized()))
	return SECTORS[posmod(roundi(angle/(PI/4.)),8)]
static func suggest(p:Vector3,grounded:bool,surfaces:Array[String],markers:Dictionary,forward:Vector3,right:Vector3)->Dictionary:
	if not grounded or not p.is_finite():return {}
	for key:String in MARKERS:
		if not markers.has(key) or not markers[key] is Vector3 or not Vector3(markers[key]).is_finite():return {}
	var kind:="";var detail:="";var direction:=Vector3.ZERO
	# Return surfaces are actual contacts. No position-only claim of recovery,
	# and no direct shortcut arrow across the empty interior of the bowl.
	if _prefix(surfaces,"TurnbackExitLink"):
		kind="REJOIN";detail="Garden deck / return link";direction=Vector3.LEFT
	elif _prefix(surfaces,"TurnbackExitCurve"):
		kind="RETURN";detail="Follow the curving return"
		var r:=p-Vector3(13.5,p.y,-133.);direction=Vector3(-r.z,0.,r.x)
	elif _prefix(surfaces,"TurnbackExitMerge"):
		kind="RETURN";detail="Climb the return deck";direction=Vector3.BACK
	# The outer shoulder is a separate native support, despite sharing
	# the rim family prefix. Aim diagonally inward along the camber to
	# rejoin the rim, not farther around the exposed outside edge. Return
	# junctions above retain priority if support overlaps.
	elif _prefix(surfaces,"TurnbackRimRunoff"):
		kind="OUTER RUNOFF";detail="Steer inward / rejoin high rim"
		var radial:=Vector3(p.x-Bowl.CENTRE.x,0.,p.z-Bowl.CENTRE.y).normalized()
		var tangent:=Vector3(-radial.z,0.,radial.x)
		direction=tangent*.65-radial
	elif _prefix(surfaces,"TurnbackApron") or _prefix(surfaces,"TurnbackRim"):
		var inner:=_prefix(surfaces,"TurnbackApron");var outer:=_prefix(surfaces,"TurnbackRim")
		kind="SEAM" if inner and outer else "LOW APRON" if inner else "HIGH RIM"
		detail="Choose high rim or low apron" if inner and outer else "Lower recovery / keep drive uphill" if inner else "Sweep around the bank / inside recovery"
		var r:=p-Vector3(Bowl.CENTRE.x,p.y,Bowl.CENTRE.y)
		direction=Vector3(-r.z,0.,r.x)
	# The optional left roller strip is physically separated from the main
	# deck at its crests. Do not suggest an early diagonal across that
	# height/gap. Only the final matching-grade section meets x=-4.5.
	elif _prefix(surfaces,"TurnbackEntryRoller"):
		if p.z<=-136.9:
			kind="ROLLER MERGE";detail="Steer inward / rejoin wide entry"
			direction=Vector3.RIGHT+Vector3.FORWARD
		else:
			kind="ROLLER LINE";detail="Rhythm over crests / keep rolling"
			direction=Vector3.FORWARD
	elif _prefix(surfaces,"TurnbackEntry"):
		kind="CHOICE";detail="Outer high sweep or lower inside"
		direction=Vector3.FORWARD
	elif "CanopyEnd" in surfaces:
		var entry:Vector3=markers.turnback_entry
		if _flat(entry-p).length()>9.0:return {}
		kind="NEARBY";detail="Roll toward the bowl entry, or retry"
		direction=entry-p
	else:return {}
	var turn:=direction_text(direction,forward,right)
	if turn.is_empty():return {}
	return {"kind":kind,"text":"TURNBACK / UNTIMED PRACTICE  |  "+kind+"\n"+detail+"  |  "+turn.capitalize(),"bearing":turn}
