extends SceneTree
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Policy:=preload("res://combat/strategy/commander_policy.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Director:=preload("res://combat/wave_director.gd")
const Volatile:=preload("res://combat/strategy/volatile_death.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Ship:=preload("res://prototype/vanguard.gd")
const Field:=preload("res://combat/combat_field.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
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


func volatile_fixture(role:int,right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"s08_volatile_fixture"
	var clear:=WaveClear.new();clear.id=&"clear"
	var w:=WaveDefinition.new();w.id=&"volatile";w.clear_id=clear.id
	enc.clear_conditions=[clear];enc.waves=[w]
	var hive:=load("res://combat/encounters/hive.tres") as CombatEncounter
	var opening:=load("res://combat/encounters/opening_waves.tres") as CombatEncounter
	var mines:=load("res://combat/encounters/mine_layer_fixture.tres") as CombatEncounter
	var origin:EnemyDefinition
	for e in hive.enemies+opening.enemies+mines.enemies:
		if e.behavior==role and (role!=Enemy.Behavior.TARGET or e.id==&"escort"):origin=e;break
	if origin==null:
		printerr("Missing actual role");return enc
	enc.enemies=[origin]
	var route:=FlightRoute.new();route.id=&"cell_route";route.travel_seconds=10.0;route.exits_on_completion=true
	for p in [Vector2(185,-45),Vector2(185,180),Vector2(220,350),Vector2(220,350),Vector2(220,350),Vector2(185,-45)]:
		route.points.append(Vector2(720-p.x,p.y) if right else p)
	enc.routes=[route]
	var spawn:=SpawnEvent.new();spawn.id=&"cell";spawn.enemy_id=origin.id;spawn.route_id=route.id
	spawn.attack_at_seconds=3.0;spawn.attack_interval_seconds=4.0;spawn.core_open_seconds=1.5
	spawn.mine_fuse=1.2;spawn.mine_duration=.35;spawn.mine_width=60
	w.spawns=[spawn]
	var award:EncounterReward=opening.rewards.filter(func(r):return r.id==&"opening_weapon")[0]
	enc.rewards=[award];spawn.reward_id=award.id
	return enc

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var seed:=Seed.derive("00000000000000000000000000001928",Seed.NORMAL)
	var branches:=0;var admitted:=0;var reserve_positive:=0
	var actual_deaths:=0
	for kind in Policy.KINDS:
		var f:=fixture(kind)
		var spec:={"commander":f.policy}
		var result:=Compiler.compile(f.enc,&"orbital_defense",f.wave.id,seed,spec,4096)
		check(result.ok,"Commander branch proof "+str(kind)+": "+str(result.get("reason","")))
		if not result.ok:continue
		admitted+=1;branches+=result.rows.size()
		check(result.rows.size()==2 and result.debit_q>=result.base_q and result.base_q>0 and result.reserve_q==result.debit_q-result.base_q,"Worst alive/fallback debit")
		if result.reserve_q>0:reserve_positive+=1
		check(Pacing.signature(result.encounter)==Pacing.signature(f.enc),"Commander runtime clocks unchanged until commit")
		check(Compiler.verify(result,f.enc,&"orbital_defense",f.wave.id,seed,spec,4096),"Exact reproduced commander certificate")
		check(not Compiler.compile(f.enc,&"orbital_defense",f.wave.id,seed,spec,result.debit_q-1).ok,"Underbudget branch refused")
	for right in [false,true]:
		var enc:=CombatEncounter.new();enc.id=&"s08_evasion_fixture"
		var w:=Dynamic.add_packet(enc,"s08","pincer_dive","base",right);enc.waves.append(w)
		var spec:={"evasive":&"s08_needle"}
		var result:=Compiler.compile(enc,&"orbital_defense",w.id,seed,spec,4096)
		check(result.ok,"Evasion family "+str(right)+": "+str(result.get("reason","")))
		if not result.ok:continue
		admitted+=1;branches+=result.rows.size()
		check(result.rows.size()==3 and Compiler.verify(result,enc,&"orbital_defense",w.id,seed,spec,4096),"All three paths and exact deterministic actual route")
		var other_seed:=Seed.derive("00000000000000000000000000001929",Seed.NORMAL)
		var other:=Compiler.compile(enc,&"orbital_defense",w.id,other_seed,spec,4096)
		check(other.ok and other.debit_q==result.debit_q,"All seeds pay identical maximum reserve")
		var changed:Dictionary=result.duplicate();changed.debit_q-=1
		check(not Compiler.verify(changed,enc,&"orbital_defense",w.id,seed,spec,4096),"Forged debit refused")
	for role in [Enemy.Behavior.TARGET,Enemy.Behavior.MINE_LAYER,Enemy.Behavior.BASTION]:
		for right in [false,true]:
			var enc:=volatile_fixture(role,right)
			var result:=Compiler.compile(enc,&"orbital_defense",&"volatile",seed,{"volatile":&"cell"},4096)
			check(result.ok,"Volatile role "+str(role)+" "+str(right)+": "+str(result.get("reason","")))
			if not result.ok:continue
			admitted+=1;branches+=result.rows.size()
			check(result.rows.size()>30 and result.reserve_q>0,"All-position bins paid plus baseline")
			if result.reserve_q>0:reserve_positive+=1
			check(Compiler.verify(result,enc,&"orbital_defense",&"volatile",seed,{"volatile":&"cell"},4096),"Reproduced exact full death reserve")
			check(not Compiler.compile(enc,&"orbital_defense",&"volatile",seed,{"volatile":&"cell"},result.debit_q-1).ok,"No unpaid death reserve")
			# Runtime accepts actual lethal owner only when the base role
			# permits damage. Hit at a real exposed tick; verify the physical
			# three-ray cell contact/tail lies inside its compiled bin.
			var d:=Director.new(result.encounter);d.reset()
			check(d.install_volatile_sources({&"volatile":[&"cell"]},func():return false),"Compiled actual death source install")
			var records:Array=[]
			d.volatile_discharged.connect(func(record):records.append(record))
			var threat:=preload("res://combat/enemy_threats.gd").new()
			var killed_tick:=-1
			for i in range(1,481):
				var time:=i/60.0
				d.advance(time);d.resolve_specials()
				threat.advance(d.live_enemies,time,Vector2(72,864),Vector2(72,864))
				if killed_tick<0 and i>=200 and not d.live_enemies.is_empty() and d.can_damage(d.live_enemies[0]):
					var target=d.live_enemies[0];d.damage(target,target.health)
					if not d.live_enemies.has(target):killed_tick=i
			check(killed_tick>=0 and records.size()==1,"Actual exactly one committed death-source")
			if records.size()==1:
				var record:Dictionary=records[0]
				var bin_rows:Array=result.rows.filter(func(row):return row.death.x<=killed_tick and killed_tick<=row.death.y and row.has("contact"))
				check(not bin_rows.is_empty(),"Actual death in compiled tick bin")
				if not bin_rows.is_empty():
					var proof:Dictionary=bin_rows[0]
					for direction in Volatile.directions():
						var t:float=(Field.SHIP_Y_OFFSET-record.origin.y)/(direction.y*Sortie.BOLT_SPEED)
						var contact_tick:float=(record.commit_at+t)*60.0
						var contact_x:float=record.origin.x+direction.x*Sortie.BOLT_SPEED*t
						check(contact_tick>=proof.contact.x and contact_tick<proof.contact.y and contact_x>=proof.band.x and contact_x<=proof.band.y,"Physical cell ray is inside reserved contact")
					check(proof.tail.y>=ceili((record.commit_at+(Field.CLASSIC.end.y+RangeTool.PICKUP_RADIUS-record.origin.y)/(Sortie.BOLT_SPEED/sqrt(1.0+Volatile.FAN_SLOPE*Volatile.FAN_SLOPE)))*60.0),"Full real tail reserved")
					actual_deaths+=1
			for c in d.volatile_discharged.get_connections():d.volatile_discharged.disconnect(c.callable)
			print("S08 role ",role," right ",right," bins ",result.rows.size()," q ",result.base_q,"+",result.reserve_q)
	# Separate pressure beats may combine legal commander and volatile
	# branches; the compiler must pay the Cartesian worst case, not sum
	# impossible duplicate branches or pick a lucky death.
	var combined:=fixture(&"sync")
	var cell:=volatile_fixture(Enemy.Behavior.TARGET,false)
	var source:SpawnEvent=cell.waves[0].spawns[0]
	source.at_seconds=10.4
	combined.enc.enemies.append_array(cell.enemies);combined.enc.routes.append_array(cell.routes);combined.enc.rewards.append_array(cell.rewards);combined.wave.spawns.append(source)
	var pair_spec:={"commander":combined.policy,"volatile":&"cell"}
	var pair:=Compiler.compile(combined.enc,&"orbital_defense",combined.wave.id,seed,pair_spec,4096)
	check(pair.ok,"Distinct actual commander/death branches: "+str(pair.get("reason","")))
	if pair.ok:
		admitted+=1;branches+=pair.rows.size()
		check(pair.rows.size()==80 and pair.reserve_q>0 and pair.debit_q==pair.rows.map(func(row):return row.q).max(),"Cartesian maximum branch paid once")
		if pair.reserve_q>0:reserve_positive+=1
		check(not Compiler.compile(combined.enc,&"orbital_defense",combined.wave.id,seed,pair_spec,pair.debit_q-1).ok,"Underpaid combined branch refused")
	var dense:=fixture(&"sync")
	for actor in dense.wave.spawns:
		if actor.id==&"s07_flank" or actor.id==&"s07_relief":actor.at_seconds=0.0
	var dense_spec:={"commander":dense.policy}
	var normal_dense:=Compiler.compile(dense.enc,&"orbital_defense",dense.wave.id,seed,dense_spec,4096)
	var early_dense:=Compiler.compile(dense.enc,&"orbital_defense",dense.wave.id,seed,dense_spec,4096,true)
	check(normal_dense.ok and not early_dense.ok and "concurrent pressure" in early_dense.get("reason",""),"Early introduction denies third actual simultaneous channel: "+str(early_dense.get("reason","")))
	var illegal:=volatile_fixture(Enemy.Behavior.TARGET,false)
	var path:FlightRoute=illegal.routes[0]
	path.points[3]=Vector2(650,350)
	check(not Compiler.compile(illegal,&"orbital_defense",&"volatile",seed,{"volatile":&"cell"},4096).ok,"Unavoidable death branch cannot be bought")
	var malformed:=fixture(&"sync")
	check(not Compiler.compile(malformed.enc,&"orbital_defense",malformed.wave.id,seed,{"commander":malformed.policy,"damage":100},4096).ok,"Unknown spec refused")
	check(not Compiler.compile(malformed.enc,&"orbital_defense",malformed.wave.id,{},{"commander":malformed.policy},4096).ok,"Invalid seed refused")
	check(not Compiler.compile(malformed.enc,&"orbital_defense",malformed.wave.id,seed,{"commander":malformed.policy,"evasive":&"s07_lead"},4096).ok,"Overlapping sources refused")
	print("S08 actual source packets=%d branches=%d reserves=%d deaths=%d failures=%d"%[admitted,branches,reserve_positive,actual_deaths,failures])
	quit(0 if failures==0 else 1)
