extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Cadence:=preload("res://combat/strategy/rook_cadence.gd")
const Cat:=preload("res://combat/encounters/encounter_catalog.gd")
var failures:=0
func _initialize()->void:
	for template in ["nebula_reentry","ghost_cross"]:
		for right in [false,true]:
			for rate in [1,2]:
				var enc:=CombatEncounter.new();enc.id=&"ambush_rate"
				var wave:=Dynamic.add_packet(enc,"ambush_rate",template,"base",right);enc.waves.append(wave)
				Dynamic.apply_pressure_revision(enc,wave,"crimson_nebula",5,right)
				if rate==2:Density.apply_double_rate(enc,wave)
				var mark:AmbushEvent=wave.ambushes[0]
				var actor:SpawnEvent=wave.spawns.filter(func(a):return a.id==mark.spawn_id)[0]
				var catalog:=Cat.new(enc)
				var path:FlightRoute=catalog.routes[actor.route_id]
				var expected:=Cadence.visible_clocks(mark.first_attack,path,actor.rook_cadence_multiplier,rate,mark.reveal_start)
				var director:=Director.new(enc);var emitter:=Threat.new()
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				var commits:Array[float]=[]
				var record:=func(at:Vector2):
					var source=emitter.emitting_source
					if source==null or source.authored_id!=mark.spawn_id:return
					var live=director._member(mark.spawn_id,source.committed_at)
					if live==null or live.visibility<1.0 or source.launch_anchor!=at or source.committed_at-live.first_visible_at<Cadence.WARNING-.000001:failures+=1
					commits.append(source.committed_at-actor.at_seconds)
				emitter.lane_fired.connect(record)
				director.reset()
				for tick in range(1,ceili((actor.at_seconds+path.travel_seconds+mark.reveal_start+.1)*60)):
					var time:=tick/60.0;director.advance(time)
					emitter.advance(director.live_enemies,time,Vector2(360,864),Vector2(360,864))
				if commits.size()!=expected.size():failures+=1
				else:
					for i in expected.size():
						if absf(commits[i]-expected[i])>.0001:failures+=1
				print("L26 ambush actual "+JSON.stringify({"template":template,"right":right,"rate":rate,"expected":expected,"actual":commits}))
				emitter.lane_fired.disconnect(record)
	print("L26 actual ambush failures=",failures);quit(int(failures!=0))
