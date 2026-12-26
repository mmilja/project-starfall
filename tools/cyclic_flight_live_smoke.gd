extends SceneTree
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

func run(behavior:int,cyclic:bool,planned:=false)->void:
	var enc:=fixture(behavior)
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
	director.authored_enemy_exited.connect(func(_w,_s,_p):counts[1]+=1)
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

func _initialize()->void:
	run(EnemyDefinition.Behavior.ROOK,false)
	run(EnemyDefinition.Behavior.ROOK,true)
	run(EnemyDefinition.Behavior.NEEDLE,true)
	run(EnemyDefinition.Behavior.ROOK,true,true)
	run(EnemyDefinition.Behavior.NEEDLE,true,true)
	mine_support()
	print("CYCLIC LIVE failures=",failures)
	quit(0 if failures==0 else 1)
