extends SceneTree
## Actual authored-wave runtime emission census against priced reference
## clocks. The reference boundary never stops an intact held source.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for route in Dynamic.NormalRecipes:
		var parent:=Density.compile(route,"000000000003a981",false,false,false,false,5,2)
		if not parent.ok:failures+=1;printerr(route,": ",parent.reason);continue
		var cat:=Catalog.new(parent.encounter)
		for wave_id in parent.authored_rate:
			var wave:WaveDefinition=parent.encounter.waves.filter(func(w):return w.id==wave_id)[0]
			var enc:=parent.encounter.duplicate(false) as CombatEncounter
			enc.waves=[wave,parent.encounter.waves.back()]
			var director:=Director.new(enc);var emitter:=Threat.new()
			if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
			var rows:Array=parent.authored_rate[wave_id].rows.filter(func(r):return not r.get("linked",false))
			if rows.is_empty():continue
			var due:Dictionary={};var got:Dictionary={};var start:Dictionary={}
			var duration:float=0
			for row in rows:
				var actor:SpawnEvent=wave.spawns.filter(func(a):return a.id==row.id)[0]
				var path:FlightRoute=cat.routes[actor.route_id]
				var shift:=0.0
				for mark in wave.ambushes:
					if mark.spawn_id==actor.id:shift=mark.reveal_start
				var horizon:=actor.at_seconds+path.travel_seconds+shift+(Reference.HOLD_REFERENCE_SECONDS if row.held else 0.0)
				due[row.id]=horizon;start[row.id]=actor.at_seconds;got[row.id]=[]
				duration=maxf(duration,horizon)
			var record:=func(at:Vector2):
				var source=emitter.emitting_source
				if source==null or not due.has(source.authored_id):return
				if source.committed_at>=due[source.authored_id]-.000001:return
				if source.launch_anchor!=at:failures+=1
				got[source.authored_id].append(source.committed_at-start[source.authored_id])
			emitter.lane_fired.connect(record);emitter.heavy_fired.connect(record)
			director.reset()
			for tick in range(1,ceili(duration*60)+1):
				var time:=tick/60.0;director.advance(time)
				emitter.advance(director.live_enemies,time,Vector2(360,864),Vector2(360,864))
			for row in rows:
				var actual:Array=got[row.id];var expected:Array=row.faster
				var ok:=actual.size()==expected.size()
				if ok:
					for i in expected.size():
						if absf(actual[i]-expected[i])>.0001:ok=false
				if not ok:failures+=1
				checked+=1
				print("L26 original actual "+JSON.stringify({"route":route,"wave":wave_id,"id":row.id,"held":row.held,"stock":row.stock,"expected":expected,"actual":actual,"ok":ok}))
			emitter.lane_fired.disconnect(record);emitter.heavy_fired.disconnect(record)
	print("L26 original actual checked=",checked," failures=",failures);quit(int(failures!=0))
