extends SceneTree
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Policy:=preload("res://combat/strategy/commander_policy.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func fixture(kind:StringName)->Dictionary:
	var enc:=CombatEncounter.new()
	enc.id=&"s07_fixture"
	var template:="patrol_pair" if kind in [&"sync",&"alternate"] else ("pincer_dive" if kind==&"pincer" else ("relay_tight" if kind==&"protect" else "fleet_orders"))
	var wave:=Dynamic.add_packet(enc,"s07",template,"base",false)
	enc.waves.append(wave)
	var hive:=load("res://combat/encounters/hive.tres") as CombatEncounter
	var source:EnemyDefinition=hive.enemies.filter(func(e):return e.id==&"signal")[0]
	enc.enemies.append(source)
	var route:=FlightRoute.new()
	route.id=&"commander_route";route.points=PackedVector2Array([Vector2(350,150),Vector2(350,210),Vector2(350,210),Vector2(350,-60)])
	route.travel_seconds=8.0;route.exits_on_completion=true
	enc.routes.append(route)
	var owner:=SpawnEvent.new();owner.id=&"commander";owner.enemy_id=source.id;owner.route_id=route.id
	wave.spawns.append(owner)
	var order:={"id":&"first","kind":kind,"warning":1.65,"commit":1.95,"expiry":4.0,"targets":[]}
	var members:Array[StringName]=[]
	match kind:
		&"sync",&"alternate":
			members=[&"s07_lead",&"s07_flank"]
			order.targets=[{"id":members[0],"at":2.8 if kind==&"sync" else 2.7},{"id":members[1],"at":2.8 if kind==&"sync" else 3.2}]
		&"pincer":
			members=[&"s07_needle"]
			var spawn:SpawnEvent=wave.spawns.filter(func(s):return s.id==members[0])[0]
			var flight:FlightRoute=enc.routes.filter(func(r):return r.id==spawn.route_id)[0]
			var points:=flight.points.duplicate();points[3].x-=30.0
			order.targets=[{"id":members[0],"junction":1,"points":points}]
		&"protect":
			members=[&"s07_relay",&"s07_lead",&"s07_relief"]
			var relief:SpawnEvent=wave.spawns.filter(func(s):return s.id==members[2])[0]
			relief.at_seconds=1.0
			order.targets=[{"id":members[0],"recipients":[members[2]]}]
		&"call":
			members=[&"s07_courier"]
			order.targets=[{"id":members[0],"at":3.8}]
	return {"enc":enc,"wave":wave,"policy":{"owner":owner.id,"members":members,"orders":[order]}}

func run_case(f:Dictionary,installed:bool,kill:StringName,at:float)->Dictionary:
	var d:=Director.new(f.enc)
	check(d.validation_errors.is_empty(),"Fixture catalog "+str(d.validation_errors))
	d.reset()
	if installed:check(d.install_commander_orders({f.wave.id:f.policy}),"Actual admission "+str(f.policy))
	var shots:Array=[]
	var threat:=Threat.new()
	threat.lane_fired.connect(func(_at):shots.append([threat.emitting_source.authored_id,threat.emitting_source.committed_at]))
	var positions:Array=[]
	var children:={}
	var protects:Array=[]
	var killed:=false
	var call_tick:=-1
	var tells:=0
	for tick in range(1,481):
		var time:=tick/60.0
		d.advance(time)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==kill and time>=at and not killed:
				d.damage(a,a.health);killed=not d.live_enemies.has(a)
		for a in d.live_enemies:
			if a.commander_tell:tells+=1
			if a.spawn.id==&"s07_needle":positions.append(a.position)
			if a.spawn.id in [&"s07_port",&"s07_starboard"] and not children.has(a.spawn.id):children[a.spawn.id]=a.started_at
			if a.spawn.id in [&"s07_lead",&"s07_relief"] and d.protecting_relay(a)!=null:protects.append([tick,a.spawn.id])
		var had_call:=d.pending_pairs.has(&"s07_courier")
		d.resolve_specials()
		if had_call and not d.pending_pairs.has(&"s07_courier"):call_tick=tick
		threat.advance(d.live_enemies,time,Vector2(90,864),Vector2(90,864))
	var out:={"events":d.commander_events(),"shots":shots,"positions":positions,"children":children,"call_tick":call_tick,"protects":protects,"killed":killed,"tells":tells}
	for c in threat.lane_fired.get_connections():threat.lane_fired.disconnect(c.callable)
	return out

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	for kind in Policy.KINDS:
		var f:=fixture(kind)
		var base:=run_case(f,false,&"",0)
		var alive:=run_case(f,true,&"",0)
		var early:=run_case(f,true,&"commander",1.0)
		var during:=run_case(f,true,&"commander",1.8)
		var late:=run_case(f,true,&"commander",2.0)
		var direct_target:StringName=f.policy.orders[0].targets[0].id
		var direct_base:=run_case(f,false,direct_target,1.8)
		var direct:=run_case(f,true,direct_target,1.8)
		check(direct.killed and direct.events.back().state==&"cancelled","Direct recipient removal cancels order "+str(kind))
		for field in ["shots","positions","protects","children","call_tick"]:check(direct[field]==direct_base[field],"Direct priority preserves base "+str(kind)+" "+field)
		check(alive.events.size()==2 and alive.events.back().is_read_only() and alive.events.back().recipients.is_read_only() and alive.events.back().owner_serial>=0 and alive.events.back().state==&"committed" and alive.tells>0,"Live order "+str(kind)+" "+str(alive.events))
		for row in [early,during]:
			check(row.killed and row.events.back().state==&"cancelled","Early or warned cancellation "+str(kind))
			for field in ["shots","positions","protects","children","call_tick"]:check(row[field]==base[field],"Uncommitted original "+str(kind)+" "+field)
		check(late.killed and late.events.back().state==&"committed","Postcommit remains "+str(kind))
		for field in ["shots","positions","protects","children","call_tick"]:check(late[field]==alive[field],"Committed effect retained "+str(kind)+" "+field)
		match kind:
			&"sync",&"alternate":check(alive.shots!=base.shots,"Actual retimed muzzle")
			&"pincer":
				check(alive.positions!=base.positions,"Actual continuous alternate route")
				for i in range(1,alive.positions.size()):check(alive.positions[i].distance_to(alive.positions[i-1])<=1.15*maxf(1.0,base.positions[i].distance_to(base.positions[i-1]))+0.01,"No pincer position snap")
			&"protect":check(alive.protects!=base.protects and alive.protects.size()==base.protects.size(),"Actual reassigned protection")
			&"call":check(alive.children==base.children and alive.children.size()==2 and alive.call_tick<base.call_tick,"Actual earlier call; same reserved child entries")
	var f:=fixture(&"sync")
	var d:=Director.new(f.enc)
	d.reset()
	for key in ["foreign","duplicate","owner","late","hidden","extra"]:
		var bad:Dictionary=f.policy.duplicate(true)
		match key:
			"foreign":bad.orders[0].targets[0].id=&"other_wave"
			"duplicate":bad.orders[0].targets[1].id=bad.orders[0].targets[0].id
			"owner":bad.owner=&"s07_lead"
			"late":bad.orders[0].commit=2.2
			"hidden":bad.orders[0].warning=1.3
			"extra":bad.orders[0].damage=100
		check(not d.install_commander_orders({f.wave.id:bad}),"Reject malformed "+key)
	check(d.install_commander_orders({f.wave.id:f.policy}),"Install after refusals")
	check(not d.install_commander_orders({f.wave.id:f.policy}),"Reject double install")
	d.advance(2.0)
	check(d.commander_events().back().state==&"cancelled","Skipped warning cannot commit")
	d.reset()
	check(d.commander_events().is_empty(),"Reset clears old order facts")
	for tick in range(1,121):d.advance(tick/60.0)
	check(d.commander_events().back().state==&"committed","Fresh attempt independent")
	var changed:=fixture(&"sync")
	var changed_director:=Director.new(changed.enc)
	changed_director.reset()
	check(changed_director.install_commander_orders({changed.wave.id:changed.policy}),"Admitted before actual source mutation")
	var changed_actor:SpawnEvent=changed.wave.spawns[0]
	changed_actor.attack_at_seconds+=0.1
	for i in range(1,121):changed_director.advance(i/60.0)
	check(changed_director.commander_events().back().state==&"cancelled","Changed source cannot commit")
	var two:=fixture(&"sync")
	var next:=Dynamic.add_packet(two.enc,"s07_second","patrol_pair","base",true)
	two.enc.waves.append(next)
	var two_director:=Director.new(two.enc);two_director.reset()
	check(two_director.install_commander_orders({two.wave.id:two.policy}),"Two-wave actual install")
	for i in range(1,1501):
		two_director.advance(i/60.0)
		two_director.resolve_clear()
	check(two_director.wave_index==2 and two_director.commander_events().size()==2,"No second wave order bleed")
	var protected:=fixture(&"protect")
	var carrier:SpawnEvent=protected.wave.spawns.filter(func(a):return a.id==&"s07_lead")[0]
	var clear:WaveClear=protected.enc.clear_conditions[0]
	var route:FlightRoute=protected.enc.routes.filter(func(r):return r.id==carrier.route_id)[0]
	route.exits_on_completion=false
	var points:=route.points.duplicate();points[-1]=Vector2(184,250);route.points=points
	clear.required_carriers.append(carrier.id)
	check(Director.new(protected.enc).validation_errors.is_empty(),"Protected cargo fixture itself valid")
	check(Policy.admit(protected.enc,protected.wave,protected.policy).is_empty(),"Required cargo cannot lose authored protection")
	print("S07 actual scoped order kinds=5 pairs=30 malformed=6 failures=%d"%failures)
	quit(0 if failures==0 else 1)
