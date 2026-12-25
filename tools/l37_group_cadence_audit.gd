extends SceneTree
## Actual WaveDirector tick path and source receipts, conditional on
## intact visible escorts. Full cue timing and cancellation are verified.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
var failures:=0
func _initialize()->void:
	for template in ["hive_assembly","hive_cross"]:
		for rate in [1,2]:
			for cancel in [false,true]:
				var encounter:=CombatEncounter.new();encounter.id=&"group_rate_fixture"
				var wave:=Dynamic.add_packet(encounter,"group_rate",template,"base",false);encounter.waves.append(wave)
				Dynamic.apply_pressure_revision(encounter,wave,"the_hive",17,false)
				if rate==2:Density.apply_double_rate(encounter,wave)
				var catalog:=Catalog.new(encounter)
				var group:ConductorGroup=wave.groups[0]
				var director:=Director.new(encounter)
				if not director.validation_errors.is_empty():
					printerr(director.validation_errors);failures+=1;continue
				var commits:Dictionary={};var cues:Dictionary={}
				var record_cue:=func(id:StringName,time:float):
					if not cues.has(id):cues[id]=[]
					cues[id].append(time)
				var record_fire:=func(id:StringName,at:Vector2,time:float):
					var source=director.emitting_linked_source
					if source==null or source.authored_id!=id or source.launch_anchor!=at or not is_equal_approx(source.committed_at,time):failures+=1
					if not commits.has(id):commits[id]=[]
					commits[id].append(time)
					if not cues.has(id) or absf(time-cues[id].back()-group.lead)>.0001:failures+=1
				director.linked_announced.connect(record_cue);director.linked_fired.connect(record_fire)
				director.reset()
				for tick in range(1,541):
					var time:=tick/60.0;director.advance(time)
					if cancel and tick==300:
						var leader:=director._member(group.coordinator,time)
						if leader!=null:director.damage(leader,leader.health)
					director.resolve_groups()
				for i in group.escorts.size():
					var id:StringName=group.escorts[i]
					var leader:SpawnEvent=wave.spawns.filter(func(a):return a.id==group.coordinator)[0]
					var actor:SpawnEvent=wave.spawns.filter(func(a):return a.id==id)[0]
					var end_at:=minf(leader.at_seconds+catalog.routes[leader.route_id].travel_seconds,actor.at_seconds+catalog.routes[actor.route_id].travel_seconds)
					var stock_clocks:=group.clocks(i,end_at,rate)
					var expected:Array[float]=[]
					for fire in stock_clocks:
						if not cancel or fire<5.0:expected.append(fire)
					var got:Array=commits.get(id,[])
					if got.size()!=expected.size():failures+=1
					else:
						for j in expected.size():
							if absf(got[j]-expected[j])>.0001:failures+=1
					print("L37 group actual "+JSON.stringify({"template":template,"rate":rate,"cancel":cancel,"escort":id,"expected":expected,"actual":got,"cue_count":cues.get(id,[]).size()}))
				director.linked_announced.disconnect(record_cue);director.linked_fired.disconnect(record_fire)
	print("L37 actual group failures=",failures);quit(int(failures!=0))
