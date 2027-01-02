extends SceneTree
const Entry=preload("res://core/play_room.gd")
const Hud=preload("res://ui/room_hud.gd")
const Fixture=preload("res://tests/ux/canopy_native_receipts_2040.json")
var good:=0
var bad:=0
class Sample:
 extends Node
 var state:Dictionary={}
 func status_snapshot()->Dictionary:return state.duplicate(true)
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 print("CANOPY_HUD ","PASS " if ok else "FAIL ",label)
 good+=int(ok);bad+=int(not ok)
func ticks(n:int)->void:
 for i in n:await physics_frame
func key(k:int,pressed:bool)->void:
 var e:=InputEventKey.new()
 e.physical_keycode=k;e.keycode=k;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events()
func run()->void:
 check(PhysicsServer3D.get_class()=="RapierPhysicsServer3D","actual native backend")
 var entry=Entry.new();root.add_child(entry);await ticks(30)
 var zero:Dictionary=entry.hud.display_snapshot()
 check(entry.ready_ok and entry.challenge.status_snapshot().canopy.phase=="LOCKED" and not zero.canopy_visible and zero.canopy.is_empty(),"actual normal composition unearned garden hidden")
 var old:Node=entry.robot
 key(KEY_R,true);await ticks(6);key(KEY_R,false);await ticks(3)
 var fresh:Dictionary=entry.hud.display_snapshot()
 check(entry.ready_ok and entry.robot!=old and entry.challenge.status_snapshot().canopy.phase=="LOCKED" and not fresh.canopy_visible and fresh.canopy.is_empty(),"ordinary native R actor rebind no false stage")
 check(fresh.controls==zero.controls and not fresh.spillway_visible,"ordinary controls and unearned spillway unchanged")
 # The earned and unearned snapshots below are exact retained actual 2040
 # native terminal/direct-bank receipts, not replayed or synthesised scoring.
 var saved:Dictionary=Fixture.data
 var sample=Sample.new();root.add_child(sample)
 var hud=Hud.new();root.add_child(hud);hud.bind(entry.robot,sample)
 sample.state=saved.earned.duplicate(true);hud.refresh()
 var a:Dictionary=hud.display_snapshot()
 print("CANOPY_HUD_REAL_RECEIPT ",JSON.stringify(a))
 check(a.canopy_visible and a.canopy=="GARDEN COMPLETE  6.25s  |  Offset Hop\nBest 6.25s  |  R retry","actual native prior completed result independently presented")
 check(a.headline.contains("8.00s") and a.detail.contains("Greenhouse complete") and a.spillway.contains("6.87s") and a.spillway.contains("Rail Grind"),"original and spillway actual retained clocks/routes independent")
 sample.state=saved.unearned.duplicate(true);hud.refresh()
 check(not hud.display_snapshot().canopy_visible and hud.display_snapshot().canopy.is_empty(),"actual unearned native bank terminal fixture cannot display earned garden")
 # Pure presenter state transitions only. Start from the actual completed
 # receipt; these change returned dictionary fields for formatting tests,
 # never modify the real challenge, actors, route or scores.
 sample.state=saved.earned.duplicate(true)
 sample.state.canopy={"phase":"AVAILABLE","ticks":0,"distance":0.0,"result":{},"best_ticks":{}}
 hud.refresh();var av:Dictionary=hud.display_snapshot()
 check(av.canopy_visible and av.canopy=="HANGING GARDEN AVAILABLE | Roll ahead or R retry","earned available concise next action")
 check(av.headline==a.headline and av.detail==a.detail and av.spillway==a.spillway,"other two panels exact across stage state")
 sample.state.canopy={"phase":"RUNNING","ticks":123,"distance":9.4,"result":{},"best_ticks":{}}
 sample.state.hint="Garden: follow the broad bank to the shared deck"
 hud.refresh();var b:Dictionary=hud.display_snapshot()
 check(b.canopy=="HANGING GARDEN  2.05s  |  9.4 m\nGarden: follow the broad bank to the shared deck" and b.headline==a.headline and b.spillway==a.spillway,"running clock, distance and live hint independent")
 sample.state.canopy={"phase":"INVALID","ticks":111,"best_ticks":{}}
 sample.state.hint="Garden: discontinuous movement / retry";hud.refresh()
 check(hud.display_snapshot().canopy=="GARDEN INVALID | 1.85s\nGarden: discontinuous movement / retry","invalid state explicitly shown")
 sample.state=saved.unearned.duplicate(true)
 sample.state.canopy.best_ticks=saved.earned.canopy.best_ticks.duplicate(true)
 hud.refresh();var past:Dictionary=hud.display_snapshot()
 check(past.canopy_visible and past.canopy=="Garden PBs: Offset Hop 6.25s\nEarn greenhouse and spillway again" and not past.canopy.contains("COMPLETE"),"retry presenter prior PB without false awarded/available state")
 sample.state.canopy.phase="FINISHED";sample.state.canopy.result=saved.earned.canopy.result.duplicate(true);hud.refresh()
 check(not hud.display_snapshot().canopy.contains("COMPLETE") and hud.display_snapshot().canopy==past.canopy,"inconsistent unearned result cannot claim completion")
 sample.state=saved.earned.duplicate(true);sample.state.canopy.result={};hud.refresh()
 check(not hud.display_snapshot().canopy_visible and hud.display_snapshot().canopy.is_empty(),"missing result no fake zero-second completion")
 sample.state={};hud.refresh()
 check(not hud.display_snapshot().canopy_visible and hud.display_snapshot().canopy.is_empty(),"legacy or unbound source clears stale canopy text")
 sample.state=saved.earned.duplicate(true);hud.refresh()
 check(hud.display_snapshot().canopy==a.canopy and hud.display_snapshot().spillway==a.spillway,"actual native receipt restored without previous fixture mutation")
 print("CANOPY_HUD_RESULT ",good,"/",good+bad)
 quit(1 if bad else 0)

