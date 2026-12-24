extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for route in ["the_hive","final_armada"]:
		var parent:=Density.compile(route,"000000000003a981",false,false,false,false,5,2)
		if not parent.ok:failures+=1;printerr(parent.reason);continue
		for wave_id in parent.authored_rate:
			var rows:Array=parent.authored_rate[wave_id].rows.filter(func(r):return r.get("linked",false))
			if rows.is_empty():continue
			var wave:WaveDefinition=parent.encounter.waves.filter(func(w):return w.id==wave_id)[0]
			for cancel in [false,true]:
				var enc:=parent.encounter.duplicate(false) as CombatEncounter
				enc.waves=[wave,parent.encounter.waves.back()]
				var director:=Director.new(enc)
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				var kill_ticks:Dictionary={};var expected:Dictionary={};var actual:Dictionary={};var lead:Dictionary={};var cues:Dictionary={}
				var end_at:=0.0
				for row in rows:
					var group:ConductorGroup=wave.groups.filter(func(g):return g.coordinator==row.leader)[0]
					# Kill after the first actual shot but before subsequent turns.
					kill_ticks[group.coordinator]=ceili((group.first_cue+group.lead+.15)*60)
					actual[row.id]=[];lead[row.id]=group.lead
					end_at=maxf(end_at,float(row.horizon)+4.0)
				for row in rows:
					var group:ConductorGroup=wave.groups.filter(func(g):return g.coordinator==row.leader)[0]
					var finish:float=end_at
					if cancel:finish=minf(finish,float(kill_ticks[group.coordinator])/60.0)
					expected[row.id]=group.held_clocks(group.escorts.find(row.id),finish,2)
				var announce:=func(id:StringName,time:float):
					if not cues.has(id):cues[id]=[]
					cues[id].append(time)
				var fire:=func(id:StringName,at:Vector2,time:float):
					if not actual.has(id):return
					var source=director.emitting_linked_source
					if source==null or source.authored_id!=id or source.launch_anchor!=at or not cues.has(id) or absf(time-cues[id].back()-lead[id])>.0001:failures+=1
					actual[id].append(time)
				director.linked_announced.connect(announce);director.linked_fired.connect(fire)
				director.reset()
				for tick in range(1,ceili(end_at*60)):
					var time:=tick/60.0
					director.advance(time)
					if cancel:
						for id in kill_ticks:
							if tick==kill_ticks[id]:
								var actor:=director._member(id,time)
								if actor!=null:
									var relay:=director.protecting_relay(actor)
									if relay!=null:director.damage(relay,relay.health)
									director.damage(actor,actor.health)
									if director._member(id,time)!=null:failures+=1
					director.resolve_groups()
				for row in rows:
					var got:Array=actual[row.id];var planned:Array=expected[row.id]
					var ok:=got.size()==planned.size()
					if ok:
						for i in planned.size():
							if absf(got[i]-planned[i])>.0001:ok=false
					checked+=1;if not ok:failures+=1
					print("L26 original linked "+JSON.stringify({"route":route,"wave":wave_id,"id":row.id,"cancel":cancel,"stock_reference":row.stock,"fast_reference":row.faster,"actual":got,"expected":planned,"ok":ok}))
				director.linked_announced.disconnect(announce);director.linked_fired.disconnect(fire)
	print("L26 original linked checked=",checked," failures=",failures);quit(int(failures!=0))
