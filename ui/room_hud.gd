extends CanvasLayer
## Read-only status and native retry request; no scoring or body mutation.
var _robot:Node
var _challenge:Node
var _main:Label
var _detail:Label
var _controls:Label
var _charge:ProgressBar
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
	_controls=Label.new()
	_controls.text="WASD move  |  Space hold/release hop  |  Shift brake\nRMB orbit  |  Wheel zoom  |  F recenter  |  R retry"
	_controls.add_theme_font_size_override("font_size",14)
	stack.add_child(_controls)
	refresh()
func bind(robot:Node,challenge:Node)->void:
	_robot=robot;_challenge=challenge
	if is_instance_valid(_main):refresh()
func refresh()->void:
	var s:Dictionary=_robot.motion_snapshot() if is_instance_valid(_robot) else {}
	var c:Dictionary=_challenge.status_snapshot() if is_instance_valid(_challenge) else {}
	var hz:=float(Engine.physics_ticks_per_second)
	_main.text="%s  •  %.2fs" % [str(c.get("phase","WAITING")),float(c.get("ticks",0))/hz]
	var result:Dictionary=c.get("result",{})
	var suffix:=""
	if not result.is_empty():
		var route:String=result.get("route","")
		var best:Dictionary=c.get("best_ticks",{})
		suffix="  |  "+route.capitalize()+" · best %.2fs" % (float(best.get(route,result.get("ticks",0)))/hz)
	_detail.text="%s  |  %.1f m/s%s" % [str(c.get("hint","Ready")),float(s.get("speed",0.0)),suffix]
	_charge.value=clampf(float(s.get("charge",0.0)),0.0,1.0)
func _process(_dt:float)->void:refresh()
func display_snapshot()->Dictionary:
	return {"headline":_main.text,"detail":_detail.text,"charge":_charge.value,"controls":_controls.text}

