extends SceneTree
const Calibration:=preload("res://combat/terminal_calibration.gd")
const Terminal:=preload("res://combat/terminal_encounter.gd")
const Ship:=preload("res://prototype/vanguard.tscn")
var failures:=0
var checked:=0
func _initialize()->void:verify.call_deferred()
func make_boss(index:int,rate:int,stage:Node2D)->Terminal:
	var ship:=Ship.instantiate();stage.add_child(ship);ship.set_physics_process(false);ship.position=Vector2(650,864)
	var boss:=load(Calibration.NORMAL_SCENES[index]).instantiate() as Terminal
	boss.ship=ship;boss.rc2_redesign=true
	var source:={"ok":true,"route":Calibration.ROUTES[index],"mode":"bullet","base":{"rate_profile":2 if rate==2 else 1,"pressure_revision":18}}
	for method in ["configure_core_campaign_hull","configure_core_campaign_timing","configure_core_campaign_shutter","configure_core_campaign_organ_window","configure_core_campaign_mounts"]:
		if boss.has_method(method):boss.call(method,source)
	if not Calibration.apply(boss,source) or boss.firing_rate_multiplier!=rate or boss.firing_interval_scale!=(.6561 if index==0 else (.43046721 if index==1 else .387420489)) or boss.hp!=Calibration.NORMAL_HP[index].map(func(h):return roundi(h*1.551328215978515625)):failures+=1
	stage.add_child(boss);boss.set_physics_process(false)
	boss.run.reset(3)
	return boss
func verify()->void:
	for bus in AudioServer.bus_count:AudioServer.set_bus_mute(bus,true)
	var spans:=[600,300,330,330,330,1010]
	var wanted:=[0,2,1,2,1,4]
	for index in Calibration.ROUTES.size():
		var stock_phases:Array=[]
		for rate in [1,2]:
			var stage:=Node2D.new();root.add_child(stage)
			var boss:=make_boss(index,rate,stage)
			var receipts:Array[Dictionary]=[];var phases:Array=[];var previous:=-99;var pulse_live:=false;var pulses:=0
			var bolt:=func(at,direction):
				var s=boss.emitting_bolt_source
				if s==null or s.launch_anchor!=at:failures+=1
				else:receipts.append({"id":s.authored_id,"t":s.committed_at,"kind":"bolt"})
			var curve:=func(c):
				if c.threat_source==null or c.threat_source.launch_anchor!=c.position_at(0.0):failures+=1
				else:receipts.append({"id":c.threat_source.authored_id,"t":c.threat_source.committed_at,"kind":"curve"})
			boss.bolt_launched.connect(bolt);boss.curve_launched.connect(curve)
			for tick in range(spans[index]):
				boss.run.advance(1.0/60);boss.advance_pattern(1.0/60)
				var phase:int=boss.beat if index in [0,3] else (boss.phase if index in [1,2] else boss.cycle)
				if phase!=previous:phases.append([tick,phase]);previous=phase
				if index==0:
					var active:bool=boss.beat==boss.Beat.VOLLEY and boss.volley_firing()
					if active and not pulse_live:pulses+=1
					pulse_live=active
			if rate==1:stock_phases=phases
			var ok:bool=receipts.size()==wanted[index]*rate and phases==stock_phases
			if index==0:ok=ok and pulses>=3*rate
			if not ok:failures+=1
			checked+=1
			print("L38 boss "+JSON.stringify({"route":Calibration.ROUTES[index],"rate":rate,"emissions":receipts,"phase_changes":phases,"missile_pulses":pulses,"ok":ok}))
			boss.bolt_launched.disconnect(bolt);boss.curve_launched.disconnect(curve)
			stage.free()
			await process_frame
	# Destroy an actual source after its first real commit and before the
	# extra opportunity: future same-source shots must be canceled.
	var cancellation_checks:=0
	for i in [1,3,4,5]:
		var stage:=Node2D.new();root.add_child(stage);var boss:=make_boss(i,2,stage)
		var matches:Array[float]=[]
		var hardpoint:String=["","foundry_sentinel/coil","","brood_regent/assembly","gravity_custodian/regulator","command_bastion/gravity_mount"][i]
		var record_bolt:=func(_a,_d):
			if String(boss.emitting_bolt_source.authored_id)==hardpoint:matches.append(boss.run.elapsed_time)
		var record_curve:=func(c):
			if String(c.threat_source.authored_id)==hardpoint:matches.append(boss.run.elapsed_time)
		boss.bolt_launched.connect(record_bolt);boss.curve_launched.connect(record_curve)
		var kill_tick:int=[0,122,0,112,84,755][i]
		var part:int=[0,2,0,1,1,3][i]
		for tick in range(1,kill_tick+50):
			boss.run.advance(1.0/60);boss.advance_pattern(1.0/60)
			if tick==kill_tick:boss.damage_part(part,boss.hp[part])
		var ok:bool=boss.hp[part]==0 and matches.size()==1
		if not ok:failures+=1
		cancellation_checks+=1
		print("L38 boss cancellation "+JSON.stringify({"route":Calibration.ROUTES[i],"hardpoint":hardpoint,"actual":matches,"ok":ok}))
		boss.bolt_launched.disconnect(record_bolt);boss.curve_launched.disconnect(record_curve);stage.free();await process_frame
	print("L38 boss cancellation checked=",cancellation_checks)
	print("L38 boss checked=",checked," failures=",failures);quit(int(failures!=0))
