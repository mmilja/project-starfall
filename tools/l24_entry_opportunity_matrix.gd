extends "l22_sector_entry_matrix.gd"
## Observation-only extension of the exact L22 reference pilot. Records
## actual physical bolts sampled near the flight line and actual Picket
## commits; it does not change aim, input, recovery, time or outcomes.
var near_ticks:=0
var first_near:=-1
var last_near:=-1
var spaced_windows:=0
var last_window:=-10000
var simulation_tick:=0
var serials:Dictionary={}
var picket_commits:=0
var widened_commits:=0
var max_abs_slope:=0.0
var bad_picket:=0
var accepted:Array[Dictionary]=[]

func steer(scene:Sortie,target:float,mouse:bool)->void:
	var seen:=false
	for b in scene._bolts:
		var margin:float=b.radius+12.0+maxf(16.0,absf(b.velocity.y)*STEP)
		if absf(b.position.y-scene._ship.position.y)<=margin and b.position.x>=0.0 and b.position.x<=720.0:
			serials[b.serial]=true;seen=true
	if seen:
		near_ticks+=1
		if first_near<0:first_near=simulation_tick
		last_near=simulation_tick
		if simulation_tick-last_window>=33:spaced_windows+=1;last_window=simulation_tick
	simulation_tick+=1
	super.steer(scene,target,mouse)

func flight(scene:Sortie,policy:String,observation_hold_ticks:=0)->Dictionary:
	near_ticks=0;first_near=-1;last_near=-1;spaced_windows=0;last_window=-10000;simulation_tick=0;serials.clear()
	picket_commits=0;widened_commits=0;max_abs_slope=0.0;bad_picket=0;accepted.clear()
	var on_bolt:=func(b):
		if b.threat_source==null:return
		for e in scene._waves.live_enemies:
			if e.serial!=b.threat_source.instance_serial or e.definition.model_key()!=&"picket":continue
			picket_commits+=1
			var limit:float=e.definition.picket_aim_slope if e.definition.picket_aim_slope>0.0 else 0.1
			widened_commits+=int(limit>0.1)
			if b.velocity.y<=0.0:bad_picket+=1;return
			var slope:=absf(b.velocity.x/b.velocity.y);max_abs_slope=maxf(max_abs_slope,slope)
			if slope>limit+.00001 or not e.lane_locked or b.position.distance_to(e.lane_origin)>.01:bad_picket+=1
			return
	var on_damage:=func(e):accepted.append({"at":scene.run.elapsed_time,"source":e.source,"absorbed":e.absorbed})
	scene.hostile_bolt_committed.connect(on_bolt);scene.run.core_damage_accepted.connect(on_damage)
	var result:=super.flight(scene,policy,observation_hold_ticks)
	scene.hostile_bolt_committed.disconnect(on_bolt);scene.run.core_damage_accepted.disconnect(on_damage)
	result.merge({"observed_bolt_line_ticks":near_ticks,"observed_bolt_line_unique":serials.size(),"observed_bolt_line_first_tick":first_near,"observed_bolt_line_last_tick":last_near,"observed_bolt_line_spaced_windows":spaced_windows,"picket_commits":picket_commits,"wide_picket_commits":widened_commits,"max_observed_picket_slope":snappedf(max_abs_slope,.001),"bad_picket_commits":bad_picket,"accepted_contact_timeline":accepted.duplicate(true)})
	if bad_picket>0:result.error+=" Picket actual source/locked direction mismatch"
	return result
