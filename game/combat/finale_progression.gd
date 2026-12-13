extends RefCounted

## GF06 authored internal comparison only. The original encounter and
## wave director retain their exact actors, timings and clear predicates.
const WAVE_IDS := [&"picket_line",&"relay_wall",&"fleet_gate"]
const FLOORS := [2,4,6]
# Place beside readable movement choices; early enough for valid fast clears.
const OFFER_AT := [1.0,2.0,4.4]
const OFFER_X := [430.0,570.0,504.0]
const OFFER_Y := 864.0
const COLLECT_RADIUS := 30.0

var events: Array[Dictionary] = []
var offered: Dictionary[int,bool] = {}
var collected: Dictionary[int,bool] = {}
var beat: Dictionary[int,bool] = {}
var cleared: Dictionary[int,bool] = {}
var active_offer := -1
var floors_enabled := true
var notice := ""
var notice_until := 0.0

func reset(use_floors: bool) -> void:
	events.clear()
	offered.clear()
	collected.clear()
	beat.clear()
	cleared.clear()
	active_offer = -1
	floors_enabled = use_floors
	notice = ""
	notice_until = 0.0

func offer_position(index: int) -> Vector2:
	return Vector2(OFFER_X[index],OFFER_Y)

func _log(run,kind: String,index: int,details := {}) -> void:
	var event := {"time":run.elapsed_time,"kind":kind,"wave":index,"tier":run.primary_tier,"floor":run.protected_floor,"lives":run.lives}
	event.merge(details,true)
	events.append(event)

func _beat(run,index: int, reason: String) -> void:
	if beat.has(index):
		return
	beat[index] = true
	run.queue_tier_credit(StringName(String(WAVE_IDS[index]) + "_beat"))
	_log(run,"beat",index,{"reason":reason})

func tick(run,waves,from: Vector2,to: Vector2) -> void:
	var index: int = waves.wave_index
	if index >= WAVE_IDS.size() or run.lives == 0:
		return
	var age: float = run.elapsed_time - waves._wave_started_at
	if not offered.has(index) and age + .000001 >= OFFER_AT[index]:
		offered[index] = true
		active_offer = index
		_log(run,"offer",index,{"position":offer_position(index)})
	if active_offer == index and not collected.has(index):
		var pos := offer_position(index)
		var nearest := Geometry2D.get_closest_point_to_segment(pos,from,to)
		if nearest.distance_to(pos) <= COLLECT_RADIUS:
			collected[index] = true
			active_offer = -1
			run.queue_tier_credit(StringName(String(WAVE_IDS[index]) + "_optional"),true)
			_log(run,"collect",index)
	match index:
		0:
			# The marked Rook is resolved by real kill or ordinary exit.
			if age >= 1.0 and waves._member(&"signal_rook",run.elapsed_time) == null:
				_beat(run,index,"marked threat resolved")
		1:
			# Interruption (including early coordinator kill) or first
			# pressure commitment boundary, no demand to wait for a shot.
			if age > 0.0 and (waves._member(&"outer_signal",run.elapsed_time) == null or age + .000001 >= 2.5):
				_beat(run,index,"formation beat")
		2:
			if age + .000001 >= 4.4:
				_beat(run,index,"rail crossing resolved")

func on_clear(run,index: int) -> void:
	if index >= WAVE_IDS.size() or cleared.has(index):
		return
	cleared[index] = true
	_beat(run,index,"clear fallback")
	if not collected.has(index):
		_log(run,"miss" if offered.has(index) else "unoffered",index)
	active_offer = -1
	run.queue_tier_credit(StringName(String(WAVE_IDS[index]) + "_clear"))
	if floors_enabled:
		run.queue_protected_floor(index,FLOORS[index])
	_log(run,"clear",index)

func on_settlement(run,summary: Dictionary, index: int) -> void:
	if summary.is_empty():
		return
	# A real clear advances the director before end-of-step settlement.
	# Attribute the settled credit to its authored old wave.
	var credit_ids: Array = summary.get("credits",[])
	if not credit_ids.is_empty():
		for candidate in WAVE_IDS.size():
			if String(credit_ids[0].id).begins_with(String(WAVE_IDS[candidate])+"_"):
				index = candidate
				break
	_log(run,"settled",index,summary)
	if not summary.get("discarded",false):
		notice = "Tier %d · %d protected" % [run.primary_tier,run.protected_floor]
		if summary.before == summary.after:
			notice = "Tier %d unchanged · %d protected" % [run.primary_tier,run.protected_floor]
		notice_until = run.elapsed_time + 1.0

func draw(canvas: CanvasItem,visual: Dictionary) -> void:
	if active_offer < 0:
		return
	var at := offer_position(active_offer)
	var ink := Color.WHITE if visual.get("High contrast",false) else Color("8ee3ec")
	canvas.draw_circle(at,15,Color("223141"))
	canvas.draw_arc(at,15,0,TAU,32,ink,3.0,true)
	canvas.draw_string(ThemeDB.fallback_font,at+Vector2(-13,6),"+1",HORIZONTAL_ALIGNMENT_CENTER,26,16,ink)
	canvas.draw_string(ThemeDB.fallback_font,at+Vector2(-42,-22),"TIER",HORIZONTAL_ALIGNMENT_CENTER,84,17,ink)
