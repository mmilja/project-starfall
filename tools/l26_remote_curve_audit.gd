extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const GravityCurve:=preload("res://combat/encounters/gravity_curve.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for route in ["event_horizon","final_armada"]:
		var parent:=Density.compile(route,"000000000003a981",false,false,false,false,5,2)
		if not parent.ok:failures+=1;printerr(parent.reason);continue
		for wave_id in parent.authored_rate:
			var projections:Array=parent.authored_rate[wave_id].get("projection_rows",[])
			if projections.is_empty():continue
			var wave:WaveDefinition=parent.encounter.waves.filter(func(w):return w.id==wave_id)[0]
			for cancel in [false,true]:
				var enc:=parent.encounter.duplicate(false) as CombatEncounter
				enc.waves=[wave,parent.encounter.waves.back()]
				var director:=Director.new(enc)
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				var kill_ticks:Dictionary={};var expected:Array[float]=[];var actual:Array[float]=[];var ids:Dictionary={};var warnings:Dictionary={}
				for row in projections:kill_ticks[StringName(row.emitter)]=roundi((row.warning_at+.15)*60)
				for event in wave.curves:
					if cancel and event.cadence_repeat:continue
					expected.append(event.warning_at+event.lead)
				var fire:=func(curve:GravityCurve):
					var source=curve.threat_source
					if source==null or source.launch_anchor!=curve.position_at(0.0) or not warnings.has(curve) or source.committed_at-warnings[curve]<1.25-.0001:failures+=1
					actual.append(source.committed_at)
					if not curve.visual_source_owner.is_empty():
						if ids.has(curve.visual_source_owner) and ids[curve.visual_source_owner]!=source.authored_id:failures+=1
						ids[curve.visual_source_owner]=source.authored_id
				director.curve_launched.connect(fire);director.reset()
				for tick in range(1,721):
					var time:=tick/60.0;director.advance(time)
					for cue in director.visible_curve_warnings():
						if not warnings.has(cue):warnings[cue]=time
					if cancel:
						for id in kill_ticks:
							if tick==kill_ticks[id]:
								var owner:=director._member(id,time)
								if owner!=null:
									var relay:=director.protecting_relay(owner)
									if relay!=null:director.damage(relay,relay.health)
									director.damage(owner,owner.health)
				var ok:=actual.size()==expected.size()
				if ok:
					for i in expected.size():
						if absf(actual[i]-expected[i])>.0001:ok=false
				if not ok:failures+=1
				checked+=1
				print("L26 remote Lens "+JSON.stringify({"route":route,"wave":wave_id,"cancel":cancel,"actual":actual,"expected":expected,"controller_projectors":ids,"ok":ok}))
				director.curve_launched.disconnect(fire)
	print("L26 remote Lens checked=",checked," failures=",failures);quit(int(failures!=0))
