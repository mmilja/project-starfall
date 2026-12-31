extends SceneTree
const Physical := preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const Director := preload("res://combat/wave_director.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Threats := preload("res://combat/enemy_threats.gd")
var failures := 0

func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func fixture(behavior:int)->CombatEncounter:
	var enc:=CombatEncounter.new()
	enc.id=&"cycle_live"
	var hull:=EnemyDefinition.new()
	hull.id=&"hull"
	hull.health=12
	hull.behavior=behavior as EnemyDefinition.Behavior
	var path:=FlightRoute.new()
	path.id=&"path"
	path.exits_on_completion=true
	if behavior==EnemyDefinition.Behavior.NEEDLE:
		path.points=PackedVector2Array([Vector2(540,-45),Vector2(540,230),Vector2(550,250),Vector2(620,880),Vector2(760,1010)])
		path.travel_seconds=5.6
	else:
		path.points=PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(254,320),Vector2(254,320),Vector2(184,-50)])
		path.travel_seconds=6.0
	var spawn:=SpawnEvent.new()
	spawn.id=&"independent"
	spawn.enemy_id=hull.id
	spawn.route_id=path.id
	spawn.attack_at_seconds=2.65 if behavior==EnemyDefinition.Behavior.ROOK else 2.8
	spawn.dive_seconds=2.0 if behavior==EnemyDefinition.Behavior.NEEDLE else 0.0
	var reward:=EncounterReward.new()
	reward.id=&"score"
	reward.kind=preload("res://combat/run_state.gd").Pickup.SCORE
	spawn.reward_id=reward.id
	var clear:=WaveClear.new()
	clear.id=&"clear"
	var wave:=WaveDefinition.new()
	wave.id=&"wave"
	wave.clear_id=clear.id
	wave.spawns=[spawn]
	enc.enemies=[hull]
	enc.routes=[path]
	enc.rewards=[reward]
	enc.clear_conditions=[clear]
	enc.waves=[wave]
	return enc

func run(behavior:int,cyclic:bool,planned:=false,held:=false)->void:
	var enc:=fixture(behavior)
	if held:
		enc.routes[0].exits_on_completion=false
		enc.routes[0].points[-1]=Vector2(254,320)
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Fixture is valid: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return
	if cyclic:check(director.enable_cyclic_flight_fixture(),"Explicit fixture opt-in")
	director.reset()
	if planned:check(director.install_existing_role_plans(enc.id,Seed.derive("%032x"%17,Seed.NORMAL),{&"wave":[&"independent"]}),"Admitted real role plan")
	var threats:=Threats.new()
	var counts:=[0,0,0,0,0,0] # entries, exits, repeats, fire, kills, rewards
	var fire_cycles:={}
	var dive_cycles:={}
	director.enemy_entered.connect(func(_w,_actor):counts[0]+=1)
	director.authored_enemy_exited.connect(func(_w,id,pos):
		counts[1]+=1
		var actors:=director.live_enemies.filter(func(e):return e.spawn.id==id)
		check(actors.size()==1,"Finite exit retains actual actor at signal")
		if actors.size()==1:
			var actor:Director.LiveEnemy=actors[0]
			var endpoint:=actor.route.position_at(actor.route.travel_seconds)
			print("CYCLIC EXIT ",id," actual=",pos," endpoint=",endpoint)
			check(pos.is_equal_approx(endpoint) and actor.position.is_equal_approx(endpoint),"Legacy finite exit exact endpoint"))
	director.enemy_flight_repeated.connect(func(_w,_s,_serial,_cycle):counts[2]+=1)
	director.enemy_defeated.connect(func(_serial):counts[4]+=1)
	director.pickup_spawned.connect(func(_kind,_pos):counts[5]+=1)
	threats.lane_fired.connect(func(_pos):
		counts[3]+=1
		var actor=director.live_enemies[0]
		check(not actor.returning(),"No transit shot")
		check(threats.emitting_source.instance_serial==actor.serial,"Same actual muzzle source")
		fire_cycles[actor.cycle_index]=true)
	threats.dive_contact_source.connect(func(serial,_fraction):
		var actor=director.live_enemies[0]
		check(serial==actor.serial and not actor.returning(),"Real dive source, no return-leg contact")
		dive_cycles[actor.cycle_index]=true)
	var first:Director.LiveEnemy
	var damaged:=false
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		if not director.live_enemies.is_empty():
			var live:=director.live_enemies[0]
			if first==null:first=live
			check(first==live and live.serial==0,"Same actor instance throughout")
			if not damaged and live.position.y>100 and live.position.y<500:
				director.damage(live,3)
				damaged=true
			if damaged:check(live.health==9,"Damaged hull stays damaged")
			var old_fires:int=counts[3]
			var ship:=Vector2(618,864) if behavior==EnemyDefinition.Behavior.NEEDLE else Vector2(360,864)
			threats.advance(director.live_enemies,time,ship,ship)
			if live.returning():check(counts[3]==old_fires,"No shot during return")
			if cyclic and live.cycle_index>=2 and live.position.y>100 and live.position.y<500 and (behavior!=EnemyDefinition.Behavior.ROOK or fire_cycles.has(2)):
				director.damage(live,99)
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	if cyclic:
		check(counts[0]==1 and counts[1]==0 and counts[2]==2 and counts[4]==1 and counts[5]==1,"Two passes, one arrival/kill/reward, no exit: "+str(counts))
		if behavior==EnemyDefinition.Behavior.ROOK:check(fire_cycles.has_all([0,1,2]),"Fresh actual shot on every circuit")
		if behavior==EnemyDefinition.Behavior.NEEDLE:check(dive_cycles.has_all([0,1]),"Real path contact re-armed on each complete dive")
	else:
		check(counts[0]==1 and counts[1]==1 and counts[2]==0 and counts[4]==0 and counts[5]==0,"Frozen old lifecycle unchanged")
	check(director.wave_index==enc.waves.size(),"Wave completed")
	if planned:
		var plan_cycles:={}
		for row in director.class_plan_events():
			if row.has("source_kind"):plan_cycles[row.get("cycle",0)]=true
		check(plan_cycles.has_all([0,1]),"Actual class plan commits survive rebind")
		check(director.class_plan_events().all(func(e):return e.reason not in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible"]),"No hidden/failed rebind")
		print("CYCLIC PLAN behavior=",behavior," committed_cycles=",plan_cycles.keys())
	print("CYCLIC LIVE behavior=",behavior," enabled=",cyclic," counters=",counts)

func mine_support()->void:
	var enc:=fixture(EnemyDefinition.Behavior.MINE_LAYER)
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Mine fixture is valid: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic Mine Layer")
	director.reset()
	check(director.install_support_role_plans(enc.id,Seed.derive("%032x"%18,Seed.NORMAL),{&"wave":[&"independent"]}),"Admitted real support plan")
	var seen:={}
	var serials:={}
	var reward:=[0]
	director.pickup_spawned.connect(func(_kind,_pos):reward[0]+=1)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		director.resolve_specials()
		for mine in director.mines:
			var source=mine.threat_source
			seen[source.authored_id]=true
			serials[source.instance_serial]=true
		if not director.live_enemies.is_empty():
			var live:=director.live_enemies[0]
			if live.cycle_index>=2 and seen.size()==3:director.damage(live,99)
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	var cycles:={}
	for e in director.support_plan_events():
		if e.get("source_kind")==&"existing_support_fact" and e.effect==&"mine":cycles[e.get("cycle",0)]=true
	check(seen.size()==3 and serials.size()==1 and cycles.has_all([0,1,2]),"Three separately committed mines, one persistent source")
	check(reward[0]==1 and director.wave_index==enc.waves.size(),"Mine actor removed by kill and tails settle")
	check(director.support_plan_events().all(func(e):return e.reason not in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"]),"Recurring support plan clock remains valid")
	print("CYCLIC SUPPORT mines=",seen.keys()," committed_cycles=",cycles.keys())

func lens_support()->void:
	var enc:=CombatEncounter.new()
	enc.id=&"lens_cycle"
	enc.waves.append(Dynamic.add_packet(enc,"lens","lens_escort","base",false))
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Lens packet is valid: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic Lens packet")
	director.reset()
	check(director.install_support_role_plans(enc.id,Seed.derive("%032x"%19,Seed.NORMAL),{&"lens":[&"lens_lens0",&"lens_lens1"]}),"Admitted both real Lens plans")
	var seen:={}
	var first_warning:={}
	var witness:=func(cue):
		var owner=director._member(cue.visual_source_owner,director._time)
		check(owner!=null and not owner.returning() and owner.serial==cue.threat_source.instance_serial and owner.position.is_equal_approx(cue.position_at(0.0)),"Actual Lens muzzle witness")
		var key:="%s/%d"%[owner.spawn.id,owner.cycle_index]
		check(first_warning.has(key) and cue.launched_at-float(first_warning.get(key,0.0))>=1.25-1.0/60.0-.00001,"Entire recurring physical curve tell")
		seen[key]=owner.serial
	director.curve_launched.connect(witness)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		for cue in director.visible_curve_warnings():
			var owner=director._member(cue.visual_source_owner,time)
			if owner!=null:
				var key:="%s/%d"%[owner.spawn.id,owner.cycle_index]
				if not first_warning.has(key):first_warning[key]=time
		for live in director.live_enemies.duplicate():
			if live.spawn.id not in [&"lens_lens0",&"lens_lens1"] or live.cycle_index>=2 and seen.has("%s/2"%live.spawn.id):
				director.damage(live,999)
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	var records:=director.support_plan_events()
	var commits:=records.filter(func(e):return e.has("source_kind") and e.effect==&"curve")
	check(seen.size()==6 and commits.size()==6 and director.wave_index==enc.waves.size(),"Six physical curves from two repeating sources and clear")
	check(records.all(func(e):return e.reason not in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"]),"Recurring Lens support proof")
	print("CYCLIC CURVES ",seen)
	director.curve_launched.disconnect(witness)

func controller_support(template:String,role:EnemyDefinition.Behavior,kill_recipient:=false)->void:
	var enc:=CombatEncounter.new()
	enc.id=&"controller_cycle"
	enc.waves.append(Dynamic.add_packet(enc,"controller",template,"base",false))
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Controller packet is valid: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic controller")
	director.reset()
	var actor_id:StringName
	var recipient:StringName
	for spawn in enc.waves[0].spawns:
		if director._catalog.enemies[spawn.enemy_id].behavior==role:
			actor_id=spawn.id
			recipient=spawn.escort_id
			break
	check(director.install_support_role_plans(enc.id,Seed.derive("%032x"%20,Seed.NORMAL),{&"controller":[actor_id]}),"Admitted controller plan")
	var seen:={}
	var rail_slots:={}
	var rendered:={}
	var curves:=[0]
	var cancelled:=[0]
	var key_for:={}
	var witness:=func(id,attack,committed,_at):
		if not committed:
			cancelled[0]+=1
			return
		var owner=director._member(id,director._time)
		check(owner!=null and not owner.returning(),"Controller has real live source")
		seen[owner.cycle_index]=owner.serial
		key_for[attack]=true
	var curve_witness:=func(cue):
		var owner=director._member(cue.emitter_id,director._time)
		check(owner!=null and not owner.returning() and owner.serial==cue.threat_source.instance_serial and owner.position.is_equal_approx(cue.position_at(0.0)),"Controller linked physical muzzle")
		curves[0]+=1
	director.controller_resolved.connect(witness)
	director.curve_launched.connect(curve_witness)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		director.resolve_controllers()
		var rail=director.current_rail()
		if rail!=null:
			var slot:=director.rail_contact_slot(rail)
			rail_slots[slot]=true
			check(slot>=0 and director.rail_projector(rail)==director.rail_projector(enc.waves[0].rails[0]),"Distinct contact slot retains actual projector")
			if director.rail_active(rail):rendered[slot]=true
		for live in director.live_enemies.duplicate():
			var done:bool=live.cycle_index>=2 and (seen.has(2) or (kill_recipient and cancelled[0]>=2))
			if live.spawn.id not in [actor_id,recipient] or (live.spawn.id==recipient and (done or kill_recipient and seen.has(0))) or (live.spawn.id==actor_id and done):
				director.damage(live,999)
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	var records:=director.support_plan_events()
	var commits:=records.filter(func(e):return e.has("source_kind"))
	if kill_recipient:check(seen.size()==1 and cancelled[0]>=2 and commits.size()==1,"Dead linked recipient cannot repeat attack")
	else:
		check(seen.has_all([0,1,2]) and commits.size()==3 and key_for.size()==3,"Three actual independent controller circuit witnesses")
		if role==EnemyDefinition.Behavior.RAIL_TENDER:check(rail_slots.size()==3 and rendered.size()==3,"Three distinct real rail intervals")
		else:check(curves[0]==3,"Three real linked curve launches")
	check(director.wave_index==enc.waves.size(),"All committed controller tails settle")
	check(records.all(func(e):return e.reason not in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"]),"Recurring controller support proof")
	print("CYCLIC CONTROLLER ",template," killed_partner=",kill_recipient," cycles=",seen," cancellations=",cancelled[0])
	director.controller_resolved.disconnect(witness)
	director.curve_launched.disconnect(curve_witness)

func tether_support(kill_anchor:=false)->void:
	var enc:=CombatEncounter.new()
	enc.id=&"tether_cycle"
	enc.waves.append(Dynamic.add_packet(enc,"tether","horizon_grappler","base",false))
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Tether packet is valid: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic Grappler")
	director.reset()
	var event:WaveDefinition.Tether=enc.waves[0].tethers[0]
	check(director.install_support_role_plans(enc.id,Seed.derive("%032x"%21,Seed.NORMAL),{&"tether":[event.owner_id]}),"Admitted Grappler plan")
	var seen:={}
	var contacts:={}
	var canceled:=[0]
	var witness:=func(id,committed,_at):
		if committed:seen[id]=true
		else:canceled[0]+=1
	director.belt.resolved.connect(witness)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		director.resolve_belt()
		for id in director.belt.contact_sources(Vector2(300,864),Vector2(300,864),time-1.0/60.0,time,12.0):contacts[id]=true
		for live in director.live_enemies.duplicate():
			var done:bool=live.cycle_index>=2 and (seen.size()>=3 or kill_anchor and canceled[0]>=2)
			if live.spawn.id not in [event.owner_id,event.anchor_id] or (live.spawn.id==event.anchor_id and (done or kill_anchor and seen.size()>0)) or (live.spawn.id==event.owner_id and done):
				director.damage(live,999)
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	var records:=director.support_plan_events()
	var commits:=records.filter(func(e):return e.has("source_kind") and e.effect==&"tether")
	if kill_anchor:check(seen.size()==1 and canceled[0]>=2 and commits.size()==1 and contacts.size()==1,"Anchor death cancels new tethers but not committed tail")
	else:check(seen.size()==3 and commits.size()==3 and contacts.size()==3,"Three real tether commitments and swept contacts")
	check(director.wave_index==enc.waves.size(),"All committed tether tails settle")
	check(records.all(func(e):return e.reason not in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"]),"Recurring tether support proof")
	print("CYCLIC TETHERS killed_anchor=",kill_anchor," commits=",seen.keys()," contacts=",contacts.keys()," canceled=",canceled[0])
	director.belt.resolved.disconnect(witness)

func volatile_return()->void:
	var enc:=fixture(EnemyDefinition.Behavior.TARGET)
	# End inside the visible certified envelope; reverse the same path
	# during recovery, rather than invent a new out-of-envelope kill point.
	enc.routes[0].points=PackedVector2Array([Vector2(185,-45),Vector2(185,180),Vector2(220,350),Vector2(220,350)])
	enc.routes[0].travel_seconds=10.0
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Volatile fixture source valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic volatile")
	director.reset()
	check(director.install_volatile_sources({&"wave":[&"independent"]},func():return false),"Admit original volatile proof")
	var armed:=[]
	var released:=[]
	director.volatile_armed.connect(func(row):armed.append(row))
	director.volatile_discharged.connect(func(row):released.append(row))
	for tick in range(1,1800):
		director.advance(tick/60.0)
		for live in director.live_enemies.duplicate():
			if live.returning() and live.position.y>180 and live.position.y<350:director.damage(live,999)
		director.resolve_clear()
		if director.wave_index==enc.waves.size():break
	check(armed.size()==1 and released.size()==1 and director.validation_errors.is_empty() and director.wave_index==enc.waves.size(),"Visible return lethal source obeys original proof and discharges once")
	print("CYCLIC VOLATILE armed=",armed.size()," released=",released.size())

func formation_lifecycle(template:String)->void:
	var enc:=CombatEncounter.new()
	enc.id=&"formation_cycle"
	enc.waves.append(Dynamic.add_packet(enc,"formation",template,"base",false))
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Formation fixture valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable independent persistence")
	director.reset()
	var arrivals:={}
	var exits:={}
	var withdrawals:={}
	var repeats:={}
	var bad:=[0]
	var wave:WaveDefinition=enc.waves[0]
	var owner:StringName
	if not wave.groups.is_empty():owner=wave.groups[0].coordinator
	director.enemy_entered.connect(func(_w,actor):arrivals[actor.spawn.id]=int(arrivals.get(actor.spawn.id,0))+1)
	director.authored_enemy_exited.connect(func(_w,id,pos):
		exits[id]=true
		var actors:=director.live_enemies.filter(func(e):return e.spawn.id==id)
		check(actors.size()==1,"Finite formation exit retains actual actor at signal")
		if actors.size()==1:
			var actor:Director.LiveEnemy=actors[0]
			var endpoint:=actor.route.position_at(actor.route.travel_seconds)
			print("CYCLIC FORMATION EXIT ",id," actual=",pos," endpoint=",endpoint)
			check(pos.is_equal_approx(endpoint) and actor.position.is_equal_approx(endpoint),"Finite actual formation exit exact endpoint"))
	director.authored_enemy_withdrew.connect(func(_w,id,_serial,_pos):withdrawals[id]=true)
	director.enemy_flight_repeated.connect(func(_w,id,_serial,_c):repeats[id]=true)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		director.resolve_groups()
		director.resolve_specials()
		for live in director.live_enemies.duplicate():
			if live.spawn.id==owner and time>3.0 or live.cycle_index>=1 and live.position.y>50:
				director.damage(live,999)
		director.resolve_clear()
		if director.wave_index==enc.waves.size():break
	for id in exits.keys()+withdrawals.keys():
		var spawn:SpawnEvent=wave.spawns.filter(func(s):return s.id==id)[0]
		if preload("res://combat/strategy/cyclic_flight.gd").completion(wave,spawn,false)!=preload("res://combat/strategy/cyclic_flight.gd").Completion.FORMATION_RETREAT:bad[0]+=1
	check(bad[0]==0 and arrivals.values().all(func(n):return n==1) and not repeats.is_empty() and director.wave_index==enc.waves.size(),"Only actual formation exits, no extra arrivals, independent repeats")
	if template=="hive_assembly":check(withdrawals.size()>0,"Formation retreat completes physically")
	if template=="brood_convoy":check(arrivals.size()==4 and exits.size()==3,"Exactly one convoy and two paid children")
	print("CYCLIC FORMATION ",template," arrivals=",arrivals," exits=",exits.keys()," withdrawals=",withdrawals.keys()," repeats=",repeats.keys())

func demonstration_repeat()->void:
	var enc:=CombatEncounter.new()
	enc.id=&"demo_cycle"
	enc.waves.append(Dynamic.add_packet(enc,"demo","patrol_pair","base",false))
	var catalog=preload("res://combat/encounters/encounter_catalog.gd").new(enc)
	var source_id:StringName
	for spawn in enc.waves[0].spawns:
		if catalog.enemies[spawn.enemy_id].behavior==EnemyDefinition.Behavior.ROOK and spawn.attack_at_seconds>=1.5:
			source_id=spawn.id
			break
	var prepared:=Physical.equipment_demo_source(enc,&"demo",source_id,&"crossline_cannon")
	check(prepared.ok,"Exact original signature source available")
	if not prepared.ok:return
	var director:=Director.new(prepared.encounter)
	check(director.validation_errors.is_empty(),"Signature source valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable recurring signature actor")
	director.reset()
	var threats:=Threats.new()
	var cycles:={}
	var entries:=[0]
	director.enemy_entered.connect(func(_w,actor):if actor.spawn.id==source_id:entries[0]+=1)
	threats.demonstration_fired.connect(func(at,module,index):
		var source=threats.emitting_source
		var owner=director._member(source_id,director._time)
		check(module==&"crossline_cannon" and not owner.returning() and owner.serial==source.instance_serial and source.launch_anchor==at,"Repeat is actual same fitted ship signature")
		cycles["%d/%d"%[owner.cycle_index,index]]=true)
	for tick in range(1,2700):
		var time:=tick/60.0
		director.advance(time)
		threats.advance(director.live_enemies,time,Vector2(360,864),Vector2(360,864))
		for live in director.live_enemies.duplicate():
			if live.spawn.id!=source_id or cycles.has("1/1"):
				director.damage(live,999)
		director.resolve_clear()
		if director.wave_index==prepared.encounter.waves.size():break
	check(entries[0]==1 and cycles.has_all(["0/0","0/1","1/0","1/1"]) and director.wave_index==prepared.encounter.waves.size(),"Two actual signature rounds, one source arrival")
	print("CYCLIC SIGNATURE ",cycles.keys()," arrivals=",entries[0])

func commander_repeat(aligned:bool)->void:
	var enc:=CombatEncounter.new()
	enc.id=&"command_cycle"
	var wave:=Dynamic.add_packet(enc,"command","patrol_pair","base",false)
	enc.waves.append(wave)
	var hive:=load("res://combat/encounters/hive.tres") as CombatEncounter
	var model:EnemyDefinition=hive.enemies.filter(func(e):return e.id==&"signal")[0]
	enc.enemies.append(model)
	var path:=FlightRoute.new()
	path.id=&"commander_return"
	path.points=PackedVector2Array([Vector2(350,-50),Vector2(350,150),Vector2(350,210),Vector2(350,210),Vector2(350,-50)])
	path.travel_seconds=6.0 if aligned else 8.0
	path.exits_on_completion=true
	enc.routes.append(path)
	var owner:=SpawnEvent.new()
	owner.id=&"commander";owner.enemy_id=model.id;owner.route_id=path.id
	wave.spawns.append(owner)
	var order:={"id":&"first","kind":&"sync","warning":1.65,"commit":1.95,"expiry":4.0,
		"targets":[{"id":&"command_lead","at":2.8},{"id":&"command_flank","at":2.8}]}
	var policy:={"owner":owner.id,"members":[&"command_lead",&"command_flank"],"orders":[order]}
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Commander fixture valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic commander")
	director.reset()
	check(director.install_commander_orders({wave.id:policy}),"Admitted actual sync order")
	var threat:=Threats.new()
	var observed:={}
	var witness:=func(_at):
		var source=threat.emitting_source
		if source.authored_id in [&"command_lead",&"command_flank"]:
			var actor=director._member(source.authored_id,director._time)
			if actor!=null and absf(source.committed_at-(actor.started_at-actor.spawn.at_seconds+2.8))<.02:
				observed["%d/%s"%[actor.cycle_index,actor.spawn.id]]=true
	threat.lane_fired.connect(witness)
	for tick in range(1,1801):
		var time:=tick/60.0
		director.advance(time)
		threat.advance(director.live_enemies,time,Vector2(360,864),Vector2(360,864))
	var commits:=director.commander_events().filter(func(e):return e.state==&"committed")
	var canceled:=director.commander_events().filter(func(e):return e.state==&"cancelled")
	check(commits.size()>=1 and commits[0].owner_serial>=0,"Initial command remains actual")
	if aligned:
		check(commits.size()>=3 and observed.has_all(["1/command_lead","1/command_flank","2/command_lead","2/command_flank"]),"Aligned recurrence retimes actual muzzles")
		check(commits.all(func(e):return e.owner_serial==commits[0].owner_serial),"Same commander serial")
	else:
		check(commits.size()==1 and canceled.any(func(e):return e.get("cycle",0)>0),"Unaligned repeat explicitly cancels")
	threat.lane_fired.disconnect(witness)
	print("CYCLIC COMMAND aligned=",aligned," commits=",commits.size()," canceled=",canceled.size())
	director.close_active_strategy()

func pincer_return()->void:
	var enc:=CombatEncounter.new()
	enc.id=&"pincer_cycle"
	var wave:=Dynamic.add_packet(enc,"pincer","pincer_dive","base",false)
	enc.waves.append(wave)
	var hive:=load("res://combat/encounters/hive.tres") as CombatEncounter
	var model:EnemyDefinition=hive.enemies.filter(func(e):return e.id==&"signal")[0]
	enc.enemies.append(model)
	var path:=FlightRoute.new()
	path.id=&"commander_return"
	path.points=PackedVector2Array([Vector2(350,150),Vector2(350,210),Vector2(350,210),Vector2(350,-60)])
	path.travel_seconds=8.0;path.exits_on_completion=true
	enc.routes.append(path)
	var owner:=SpawnEvent.new()
	owner.id=&"commander";owner.enemy_id=model.id;owner.route_id=path.id
	wave.spawns.append(owner)
	var target:SpawnEvent=wave.spawns.filter(func(a):return a.id==&"pincer_needle")[0]
	var original:FlightRoute=enc.routes.filter(func(r):return r.id==target.route_id)[0]
	var points:=original.points.duplicate();points[3].x-=30.0
	var order:={"id":&"first","kind":&"pincer","warning":1.65,"commit":1.95,"expiry":4.0,
		"targets":[{"id":target.id,"junction":1,"points":points}]}
	var policy:={"owner":owner.id,"members":[target.id],"orders":[order]}
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Pincer fixture valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture(),"Enable cyclic pincer")
	director.reset()
	check(director.install_commander_orders({wave.id:policy}),"Admitted actual pincer order")
	var alternate_observed:=false
	var restored:=false
	for tick in range(1,1801):
		director.advance(tick/60.0)
		for actor in director.live_enemies:
			if actor.spawn.id!=target.id:continue
			if actor.cycle_index==0 and actor.route!=original:alternate_observed=true
			if actor.cycle_index==1 and actor.route==original:restored=true
	check(alternate_observed and restored,"Committed alternate repeats only after a new command, otherwise original path restored")
	print("CYCLIC PINCER original_restored=",restored)
	director.close_active_strategy()

func staged_live(survive:bool)->void:
	var enc:=fixture(EnemyDefinition.Behavior.ROOK)
	var second:=enc.waves[0].duplicate(false) as WaveDefinition
	second.id=&"next_wave"
	enc.waves.append(second)
	var director:=Director.new(enc)
	check(director.validation_errors.is_empty(),"Staged live fixture source valid")
	if not director.validation_errors.is_empty():return
	check(director.enable_cyclic_flight_fixture({&"wave":{&"independent":480}}),"Explicit phase test switch")
	director.reset()
	var unlocks:=[]
	var starts:=[]
	var first_done:=[-1.0]
	var reached_next:=false
	director.cyclic_pressure_unlocked.connect(func(w,serial,limit,time):unlocks.append([w,serial,limit,time]))
	var on_repeat:=func(w,_id,_serial,cycle):if w==0:starts.append([cycle,director._time])
	director.enemy_flight_repeated.connect(on_repeat)
	for tick in range(1,4201):
		var time:=tick/60.0
		director.advance(time)
		for actor in director.live_enemies.duplicate():
			if director.wave_index==0:
				if actor.first_cycle_completed_at>=0:first_done[0]=actor.first_cycle_completed_at
				if actor.cycle_index>=1 and actor.position.y>100 and (not survive or director.cycle_pressure_allowance==8):director.damage(actor,999)
			else:
				check(director.cycle_pressure_allowance==5,"Allowance reset in next actual wave")
				reached_next=true
				director.damage(actor,999)
		director.resolve_clear()
		if director.wave_index==enc.waves.size():break
	check(reached_next,"Both physical waves settled")
	if survive:
		check(unlocks.size()==3,"Exactly three actual late-survival unlocks")
		for i in unlocks.size():
			var row:Array=unlocks[i]
			check(row[0]==0 and row[1]==0 and row[2]==6+i and absf(row[3]-first_done[0]-15.0*(i+1))<.02,"Same survivor crosses exact staged threshold")
	else:check(unlocks.is_empty(),"Killed actor cannot earn later allowance")
	for row in starts:check(absf(row[1]-8.0*row[0])<.02,"Real physical circuit starts at proven integral phase")
	director.enemy_flight_repeated.disconnect(on_repeat)
	print("CYCLIC STAGED survive=",survive," unlocks=",unlocks," phase_starts=",starts)

func _initialize()->void:
	run(EnemyDefinition.Behavior.ROOK,false)
	run(EnemyDefinition.Behavior.ROOK,true)
	run(EnemyDefinition.Behavior.NEEDLE,true)
	run(EnemyDefinition.Behavior.ROOK,true,true)
	run(EnemyDefinition.Behavior.NEEDLE,true,true)
	mine_support()
	lens_support()
	controller_support("colony_tender",EnemyDefinition.Behavior.RAIL_TENDER)
	controller_support("horizon_pylon",EnemyDefinition.Behavior.DRIFT_PYLON)
	controller_support("horizon_pylon",EnemyDefinition.Behavior.DRIFT_PYLON,true)
	tether_support()
	tether_support(true)
	run(EnemyDefinition.Behavior.ROOK,true,false,true)
	volatile_return()
	formation_lifecycle("hive_assembly")
	formation_lifecycle("brood_convoy")
	demonstration_repeat()
	commander_repeat(true)
	commander_repeat(false)
	pincer_return()
	staged_live(true)
	staged_live(false)
	print("CYCLIC LIVE failures=",failures)
	quit(0 if failures==0 else 1)
