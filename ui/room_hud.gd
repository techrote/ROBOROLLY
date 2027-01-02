extends CanvasLayer
## Read-only status and native retry request; no scoring or body mutation.
var _robot:Node
var _challenge:Node
var _main:Label
var _detail:Label
var _controls:Label
var _charge:ProgressBar
var _motion:Label
var _spillway:Label
var _canopy:Label
var _turnback:Label
var _practice:Label
var _turnback_kind:=""
var _turnback_bearing:=""
var _room:Node3D
var _camera:Camera3D
const Turnback=preload("res://ui/turnback_guide.gd")
func _ready()->void:
	var box:=VBoxContainer.new()
	box.position=Vector2(21,20)
	box.add_theme_constant_override("separation",6)
	add_child(box)
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.055,.09,.085,.87)
	style.corner_radius_top_left=12;style.corner_radius_bottom_right=12
	style.content_margin_left=14;style.content_margin_right=14;style.content_margin_top=9;style.content_margin_bottom=9
	panel.add_theme_stylebox_override("panel",style)
	box.add_child(panel)
	var stack:=VBoxContainer.new()
	panel.add_child(stack)
	_main=Label.new();_main.add_theme_font_size_override("font_size",20);stack.add_child(_main)
	_detail=Label.new();stack.add_child(_detail)
	_charge=ProgressBar.new();_charge.max_value=1.0;_charge.step=.01;_charge.show_percentage=false;_charge.custom_minimum_size=Vector2(180,9);stack.add_child(_charge)
	_motion=Label.new();stack.add_child(_motion)
	_spillway=Label.new();_spillway.add_theme_color_override("font_color",Color("#b9e6d0"));stack.add_child(_spillway)
	_canopy=Label.new();_canopy.add_theme_color_override("font_color",Color("#f0d7a2"));stack.add_child(_canopy)
	_turnback=Label.new();_turnback.add_theme_color_override("font_color",Color("#b9e3d1"));stack.add_child(_turnback)
	_practice=Label.new();_practice.add_theme_color_override("font_color",Color("#f0d7a2"));stack.add_child(_practice)
	_controls=Label.new()
	_controls.text="WASD move  |  Space hold/release hop  |  Shift brake\nHold C / pad X slide & grind  |  RMB orbit  |  Wheel zoom  |  F recenter  |  R retry"
	_controls.add_theme_font_size_override("font_size",14)
	stack.add_child(_controls)
	refresh()
func bind(robot:Node,challenge:Node,room:Node3D=null,camera:Camera3D=null)->void:
	_robot=robot;_challenge=challenge;_room=room;_camera=camera
	if is_instance_valid(_main):refresh()
func refresh()->void:
	var s:Dictionary=_robot.motion_snapshot() if is_instance_valid(_robot) else {}
	var c:Dictionary=_challenge.status_snapshot() if is_instance_valid(_challenge) else {}
	var hz:=float(Engine.physics_ticks_per_second)
	_main.text="%s  â€¢  %.2fs" % [str(c.get("phase","WAITING")),float(c.get("ticks",0))/hz]
	var result:Dictionary=c.get("result",{})
	var suffix:=""
	if not result.is_empty():
		var route:String=result.get("route","")
		var best:Dictionary=c.get("best_ticks",{})
		suffix="  |  "+route.capitalize()+" Â· best %.2fs" % (float(best.get(route,result.get("ticks",0)))/hz)
	var spill:Dictionary=c.get("spillway",{})
	var spill_phase:String=str(spill.get("phase","LOCKED"))
	var hint:String=str(c.get("hint","Ready"))
	var arrival_hint:=_precourse_hint(s,c)
	if not arrival_hint.is_empty():hint=arrival_hint
	# The first earned receipt remains visible and timed independently.
	_detail.text="%s  |  %.1f m/s%s" % ["Greenhouse complete" if c.get("phase")=="FINISHED" and spill_phase!="LOCKED" else hint,float(s.get("speed",0.0)),suffix]
	_motion.text="GRIND" if s.get("grind",false) else "SLIDE" if s.get("slide",false) else "AIRBORNE" if s.get("airborne",false) else "ROLL"
	if s.get("grind",false):_motion.text+="  |  "+str(s.get("grind_surface","")).replace("_"," ").capitalize()
	if s.get("slide_coast",false):_motion.text+="  |  Coasting"
	_spillway.visible=spill_phase!="LOCKED"
	_spillway.text=""
	if spill_phase=="AVAILABLE":
		_spillway.text="SPILLWAY AVAILABLE | Roll ahead or R retry"
	elif spill_phase=="RUNNING":
		_spillway.text="SPILLWAY  %.2fs  |  %.1f m\n%s" % [float(spill.get("ticks",0))/hz,float(spill.get("distance",0.0)),hint]
	elif spill_phase=="FINISHED":
		var sr:Dictionary=spill.get("result",{})
		var route:String=str(sr.get("route",""))
		var sb:Dictionary=spill.get("best_ticks",{})
		_spillway.text="SPILLWAY COMPLETE  %.2fs  |  %s\nBest %.2fs  |  R retry" % [float(sr.get("ticks",0))/hz,route.replace("_"," ").capitalize(),float(sb.get(route,sr.get("ticks",0)))/hz]
	elif spill_phase=="INVALID":
		_spillway.text="SPILLWAY INVALID  |  %.2fs\n%s" % [float(spill.get("ticks",0))/hz,hint]
	_refresh_canopy(c,spill_phase,hint,hz)
	_refresh_turnback(s)
	var practice:Dictionary=c.get("practice",{})
	_practice.text="UNRANKED GARDEN PRACTICE | P / pad Back restart | R / Start full retry" if practice.get("active",false) else ("GARDEN PRACTICE AVAILABLE | P / pad Back" if practice.get("available",false) else "")
	_practice.visible=not _practice.text.is_empty()
	_charge.value=clampf(float(s.get("charge",0.0)),0.0,1.0)
# Untimed rear slope discovery only before the real arrival event. Actual
# room-owned support and camera direction, not a new practice state/receipt.
func _precourse_hint(s:Dictionary,c:Dictionary)->String:
	if c.get("phase")!="ARMED" or not s.get("grounded",false):return ""
	if not is_instance_valid(_room) or not is_instance_valid(_camera) or not is_instance_valid(_robot) or not is_instance_valid(_robot.wheel):return ""
	if not _room.has_method("marker_positions") or not _camera.has_method("forward_flat") or not _camera.has_method("right_flat"):return ""
	if not _room.surfaces.has("ArrivalPracticeToe"):return ""
	var practice:=false;var entry:=false;var drum:=false
	for body:Node3D in _robot.wheel.get_colliding_bodies():
		if not is_instance_valid(body):continue
		var id:=str(body.name)
		if not _room.surfaces.has(id) or _room.surfaces[id]!=body:continue
		practice=practice or id.begins_with("ArrivalPractice")
		entry=entry or id=="Arrival"
		drum=drum or id=="DrumBayFloor"
	if not practice and not entry and not drum:return ""
	var markers:Dictionary=_room.marker_positions()
	var target:Variant=markers.get("arrival")
	var position:Variant=s.get("position")
	if not target is Vector3 or not position is Vector3 or not target.is_finite() or not position.is_finite():return ""
	var local:=_room.to_local(position)
	var basis:=_room.global_basis.inverse()
	var forward:Vector3=basis*_camera.forward_flat()
	var right:Vector3=basis*_camera.right_flat()
	# The toy bay is not a scored branch. Only the clear open painted
	# side lane gives a direct west exit cue; the retained guide beams
	# and drum track should not receive a misleading through-wall arrow.
	if drum:
		if local.x<8.1:
			var exit:=Turnback.direction_text(Vector3.LEFT,forward,right)
			if not exit.is_empty():return "UNTIMED DRUM | Exit lane: "+exit.capitalize()
		return "UNTIMED DRUM | Return via open side lane"
	var start:=Turnback.direction_text(target-local,forward,right)
	if start.is_empty():return ""
	if practice:return "UNTIMED SLOPE | Return to start: "+start.capitalize()
	var toe:Node3D=_room.surfaces["ArrivalPracticeToe"]
	if not is_instance_valid(toe):return ""
	var rear:=Turnback.direction_text(_room.to_local(toe.global_position)-local,forward,right)
	if rear.is_empty():return ""
	return "Practice slope: "+rear.capitalize()+" | Start: "+start.capitalize()
func _refresh_canopy(c:Dictionary,spill_phase:String,hint:String,hz:float)->void:
	# Read the independent earned stage. A previously set PB is not a new
	# award, and a locked/unearned fresh actor cannot show a stale result.
	var garden:Dictionary=c.get("canopy",{})
	var phase:String=str(garden.get("phase","LOCKED"))
	var earned:bool=c.get("phase")=="FINISHED" and spill_phase=="FINISHED"
	var records:Dictionary=garden.get("best_ticks",{})
	var pbs:Array[String]=[]
	for route:String in ["GARDEN_BANK","OFFSET_HOP","GARDEN_RECOVERY"]:
		var t:=int(records.get(route,0))
		if t>0:pbs.append("%s %.2fs"%[route.replace("_"," ").capitalize(),float(t)/hz])
	var previous:="Garden PBs: "+" | ".join(pbs)
	_canopy.text=""
	if phase=="LOCKED" or not earned:
		if not pbs.is_empty():_canopy.text=previous+"\nEarn greenhouse and spillway again"
	elif phase=="AVAILABLE":
		_canopy.text="HANGING GARDEN AVAILABLE | Roll ahead or R retry"+("\n"+previous if not pbs.is_empty() else "")
	elif phase=="RUNNING":
		_canopy.text="HANGING GARDEN  %.2fs  |  %.1f m\n%s" % [float(garden.get("ticks",0))/hz,float(garden.get("distance",0.0)),hint]
	elif phase=="FINISHED":
		var gr:Dictionary=garden.get("result",{})
		var route:String=str(gr.get("route",""))
		if route in ["GARDEN_BANK","OFFSET_HOP","GARDEN_RECOVERY"] and int(gr.get("ticks",0))>0:
			_canopy.text="GARDEN COMPLETE  %.2fs  |  %s\nBest %.2fs  |  R retry"%[float(gr.ticks)/hz,route.replace("_"," ").capitalize(),float(records.get(route,gr.ticks))/hz]
	elif phase=="INVALID":
		_canopy.text="GARDEN INVALID | %.2fs\n%s"%[float(garden.get("ticks",0))/hz,hint]
	_canopy.visible=not _canopy.text.is_empty()
func _refresh_turnback(s:Dictionary)->void:
	var guide:Dictionary={}
	if is_instance_valid(_room) and is_instance_valid(_camera) and is_instance_valid(_robot) and is_instance_valid(_robot.wheel) and bool(s.get("grounded",false)):
		if _room.has_method("marker_positions") and _camera.has_method("forward_flat") and _camera.has_method("right_flat"):
			var supports:Array[String]=[]
			var relevant:=false
			for b:Node3D in _robot.wheel.get_colliding_bodies():
				if is_instance_valid(b):
					var name_:String=str(b.name)
					supports.append(name_)
					relevant=relevant or name_=="CanopyEnd" or name_.begins_with("Turnback")
			var position:Vector3=s.get("position",Vector3.INF)
			if relevant and position.is_finite():
				var basis:=_room.global_basis.inverse()
				guide=Turnback.suggest(_room.to_local(position),true,supports,_room.marker_positions(),basis*_camera.forward_flat(),basis*_camera.right_flat())
	var text:String=str(guide.get("text",""))
	if _turnback.text!=text:_turnback.text=text
	_turnback.visible=not text.is_empty()
	_turnback_kind=str(guide.get("kind",""));_turnback_bearing=str(guide.get("bearing",""))
func _process(_dt:float)->void:refresh()
func display_snapshot()->Dictionary:
	return {"headline":_main.text,"detail":_detail.text,"charge":_charge.value,"controls":_controls.text,"motion":_motion.text,"spillway":_spillway.text,"spillway_visible":_spillway.visible,"canopy":_canopy.text,"canopy_visible":_canopy.visible,"turnback":_turnback.text,"turnback_visible":_turnback.visible,"turnback_kind":_turnback_kind,"turnback_bearing":_turnback_bearing,"practice":_practice.text,"practice_visible":_practice.visible}

