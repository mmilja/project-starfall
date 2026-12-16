extends "r32_integrated_candidate_smoke.gd"
const Volatile:=preload("res://combat/strategy/volatile_death.gd")
const Director:=preload("res://combat/wave_director.gd")
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

class VolatileFixture extends "res://combat/sortie.gd":
	var test_primary:="pulse_cannon"
	var test_secondary:="missile_burst"
	func _internal_comparison_gear(gear:Dictionary)->Dictionary:
		return {"primary":test_primary,"secondary":test_secondary,"utility":"standard_shield"}

func make_source(right:bool=false,anchor_route:=false)->CombatEncounter:
	# The existing Scout/escort chassis and existing weapon award, isolated
	# with a finite authored candidate patrol; no campaign source changed.
	var hive:=load("res://combat/encounters/hive.tres") as CombatEncounter
	var opening:=load("res://combat/encounters/opening_waves.tres") as CombatEncounter
	var chassis:EnemyDefinition=hive.enemies.filter(func(e):return e.id==&"escort")[0].duplicate(false)
	chassis.health=1
	var award:Resource=opening.rewards.filter(func(r):return r.id==&"opening_weapon")[0]
	var route:=FlightRoute.new();route.id=&"volatile_patrol";route.travel_seconds=10.0;route.exits_on_completion=true
	var points:=PackedVector2Array([Vector2(185,-45),Vector2(185,180),Vector2(220,350),Vector2(220,350),Vector2(220,350),Vector2(185,-45)])
	if anchor_route:points=PackedVector2Array([Vector2(185,-45),Vector2(185,180),Vector2(220,350),Vector2(220,285),Vector2(220,350),Vector2(185,-45)])
	for p in points:route.points.append(Vector2(720-p.x,p.y) if right else p)
	var spawn:=SpawnEvent.new();spawn.id=&"volatile_scout";spawn.enemy_id=chassis.id;spawn.route_id=route.id;spawn.reward_id=award.id
	var clear:=WaveClear.new();clear.id=&"clear"
	var wave:=WaveDefinition.new();wave.id=&"volatile_test";wave.clear_id=clear.id;wave.spawns=[spawn]
	var enc:=CombatEncounter.new();enc.id=&"orbital_defense";enc.enemies=[chassis];enc.routes=[route];enc.rewards=[award];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func fixture_only()->void:
	var armed_count:=0;var commits:=0
	for right in [false,true]:
		var source:=make_source(right)
		var proof:=Volatile.certify(source.routes[0],source.enemies[0].radius)
		check(not proof.is_empty() and proof.earliest_contact>=proof.crossing_seconds and proof.safe_x==(72.0 if right else 648.0),"Actual route safe edge and reaction bound")
		for tick in [120,240,360]:
			var d:=Director.new(source)
			d.reset()
			check(d.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Actual source slot opt-in")
			var arms:Array[Dictionary]=[];var releases:Array[Dictionary]=[]
			d.volatile_armed.connect(func(row):arms.append(row))
			d.volatile_discharged.connect(func(row):releases.append(row))
			for frame in range(1,tick+1):d.advance(frame/60.0)
			var actor=d.live_enemies[0]
			var at:Vector2=actor.position
			d.damage(actor,actor.health);d.damage(actor,actor.health)
			check(arms.size()==1 and arms[0].origin==at and d.live_enemies.is_empty(),"Accepted lethal owner arms exactly once at actual position")
			armed_count+=arms.size()
			for i in range(1,45):d.advance((tick+i)/60.0)
			check(releases.is_empty() and d._pending_authored_hazard(),"No pre-fuse emission or premature clear")
			d.advance((tick+45)/60.0)
			check(releases.size()==1 and releases[0]==arms[0],"Finite committed source record")
			commits+=releases.size()
			d.advance((tick+46)/60.0)
			check(releases.size()==1,"No duplicate discharge")
		var escape:=Director.new(source);escape.reset()
		check(escape.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Actual escape source")
		var escaped:=[0];var false_arms:=[0]
		escape.authored_enemy_exited.connect(func(_w,_id,_at):escaped[0]+=1)
		escape.volatile_armed.connect(func(_rec):false_arms[0]+=1)
		for frame in range(1,602):escape.advance(frame/60.0)
		check(escaped[0]==1 and false_arms[0]==0 and escape.volatile_fuses().is_empty(),"Actual exit never arms")
		var hidden:=Director.new(source);hidden.reset()
		check(hidden.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Actual hidden source")
		hidden.advance(1.0/60.0)
		var off=hidden.live_enemies[0];hidden.damage(off,off.health)
		check(off.health>0 and hidden.volatile_fuses().is_empty(),"Invisible off-field source cannot arm")
		var canceled:=Director.new(source);canceled.reset()
		check(canceled.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Actual reset source")
		var reset_releases:=[0]
		canceled.volatile_discharged.connect(func(_r):reset_releases[0]+=1)
		for f in range(1,121):canceled.advance(f/60.0)
		var a=canceled.live_enemies[0];canceled.damage(a,a.health)
		check(canceled.volatile_fuses().size()==1,"Actual pending before reset")
		canceled.reset()
		for f in range(1,161):canceled.advance(f/60.0)
		check(reset_releases[0]==0 and canceled.volatile_fuses().is_empty(),"Attempt reset discards uncommitted old source")

	var bad:=make_source()
	bad.routes[0].points[2]=Vector2(350,850)
	check(Volatile.certify(bad.routes[0],bad.enemies[0].radius).is_empty(),"Reject unsafe death position")
	var rejected:=Director.new(bad);rejected.reset()
	check(not rejected.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Unsafe source refused before any actor")
	var stale:=make_source()
	var d:=Director.new(stale);d.reset()
	check(d.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},func():return false),"Start exact candidate")
	stale.routes[0].points[2]=Vector2(350,850)
	d.advance(1.0/60.0)
	check(not d.validation_errors.is_empty() and d.volatile_fuses().is_empty(),"Changed source rejected at actual attachment")

	check(armed_count==6 and commits==6,"All six geometric kill bins actual")
	print("S06 actual death bins=%d releases=%d failures=%d"%[armed_count,commits,failures])

func weapon_case(primary:String,secondary:String,use_secondary:bool,hit_hazard:bool=false)->bool:
	var source:=make_source(false,secondary=="anchor_shot")
	var scene=load("res://combat/c01_survival_fixture.tscn").instantiate()
	scene.set_script(VolatileFixture)
	scene.test_primary=primary;scene.test_secondary=secondary
	scene.encounter=source;scene.fixture_hazards=false;scene.fixture_results=true
	scene.preserve_curved_fixture=false
	root.add_child(scene);await quiet(scene)
	check(scene._cannon.module_id==primary and scene._secondary==secondary,"Actual diagnostic equipment "+primary+"/"+secondary)
	scene.run.reset(3)
	scene._range.physical_drop_origins=true
	scene._waves.strict_physical_rewards=true
	check(scene._waves.install_volatile_sources({&"volatile_test":[&"volatile_scout"]},scene._volatile_tail_active),"Actual scene volatility source admission")
	var arms:Array[Dictionary]=[];var bolts:Array[Dictionary]=[];var accepted:Array[Dictionary]=[]
	var collected:Array[Dictionary]=[]
	var witness:=func(record):arms.append(record)
	var commit:=func(bolt):
		if bolt.threat_source!=null and bolt.threat_source.kind==Source.Kind.VOLATILE_DEATH:
			bolts.append({"id":bolt.threat_source.authored_id,"serial":bolt.threat_source.instance_serial,"origin":bolt.position,"time":bolt.threat_source.committed_at})
	var hit:=func(event):accepted.append(event)
	var pickup_event:=func(kind:int,before:Dictionary,after:Dictionary):if kind==Run.Pickup.WEAPON:collected.append({"before":before,"after":after})
	scene._waves.volatile_armed.connect(witness)
	scene.hostile_bolt_committed.connect(commit)
	scene.run.core_damage_accepted.connect(hit)
	scene.run.pickup_applied.connect(pickup_event)
	var fired:=false
	var marked:=false
	var pickup_ok:=false
	var primary_action:StringName=scene.control_action(&"primary_fire")
	var secondary_action:StringName=scene.control_action(&"secondary_fire")
	for tick in 720:
		var x:=220.0
		# Existing split/alternating gameplay streams are deliberately not
		# centered at tier 3; aim an actual branch at the held target.
		if not use_secondary and primary=="flare_cannon":x=290.0
		elif not use_secondary and primary=="crossline_cannon":x=355.0
		if not arms.is_empty():x=float(arms[0].origin.x) if hit_hazard else 648.0
		steer(scene,x,true)
		if arms.is_empty():
			if use_secondary:
				# Actual input event, original secondary implementation.
				if not fired and scene.run.elapsed_time>=3.0:
					var action:=InputEventAction.new();action.action=secondary_action;action.pressed=true
					scene._unhandled_input(action);fired=true
				if secondary=="signal_dart" and scene._range.marked_target!=null:
					marked=true;Input.action_press(primary_action)
			else:Input.action_press(primary_action)
		else:Input.action_release(primary_action)
		scene._physics_process(STEP)
		if not arms.is_empty() and not pickup_ok:
			for pickup in scene._range._pickups:
				if pickup.physical and pickup.origin_id==arms[0].source and pickup.birth_position.is_equal_approx(arms[0].origin):pickup_ok=true
		if not arms.is_empty() and scene.run.elapsed_time+0.00001<arms[0].commit_at:
			check(bolts.is_empty() and accepted.is_empty() and scene._waves.wave_index==0,"Actual fuse no premature projectile/contact/clear")
		if bolts.size()==3 and not scene._volatile_tail_active() and scene._waves.wave_index>=1 and (not hit_hazard or not collected.is_empty()):break
	Input.action_release(primary_action)
	scene._waves.volatile_armed.disconnect(witness)
	scene.hostile_bolt_committed.disconnect(commit)
	scene.run.core_damage_accepted.disconnect(hit)
	scene.run.pickup_applied.disconnect(pickup_event)
	var ok:bool=arms.size()==1 and bolts.size()==3 and pickup_ok and scene.run.is_alive() and not scene._victory_saved
	if ok:
		for b in bolts:check(b.id==arms[0].source and b.serial==arms[0].serial and b.origin==arms[0].origin and b.time==arms[0].commit_at,"Actual projectile source identity and exact death anchor")
	check(ok,"Actual shared lethal path, physical pickup and finite three-bolt discharge "+primary+"/"+secondary)
	check(scene._waves.wave_index>=1 and not scene._volatile_tail_active(),"Actual tail drains before wave clear")
	if hit_hazard:
		check(not accepted.is_empty() and accepted[0].before==3 and accepted[0].after==2,"Actual postcommit contact spends one tier")
		check(collected.size()==1 and scene.run.primary_tier==3,"Physical same-death pickup genuinely collected for recovery after contact")
	else:check(accepted.is_empty(),"Actual guaranteed opposite-side dodge")
	if secondary=="signal_dart" and use_secondary:check(marked,"Actual marked-primary lethal path")
	print("S06 weapon ",primary,"/",secondary," secondary=",use_secondary," arm=",arms.size()," bolts=",bolts.size()," pickup=",pickup_ok," contacts=",accepted.size())
	await close_scene(scene)
	return ok

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	fixture_only()
	var count:=0
	var quick:=OS.get_environment("S06_QUICK")=="1"
	for primary in ["pulse_cannon","plasma_spreader","warden_plasma_cannon","flare_cannon","threadbeam","crossline_cannon"]:
		if quick and primary!="pulse_cannon":continue
		count+=int(await weapon_case(primary,"missile_burst",false,primary=="pulse_cannon"))
	for secondary in ["missile_burst","sweep_disc","warden_missile_rack","relay_pod","rail_capacitor","signal_dart","anchor_shot"]:
		if quick and secondary!="missile_burst":continue
		count+=int(await weapon_case("pulse_cannon",secondary,true))
	check(count==(2 if quick else 13) and live.profile==untouched,"All supported actual lethal paths and no ordinary profile mutation")
	print("S06 actual weapon cases=%d failures=%d"%[count,failures])
	await process_frame
	await process_frame
	quit(int(failures>0))
