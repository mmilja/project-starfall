extends "cyclic_flight_live_smoke.gd"
const Sortie:=preload("res://combat/sortie.gd")
const State:=preload("res://combat/run_state.gd")
const Scene:=preload("res://combat/c01_survival_fixture.tscn")
const STEP:=1.0/60.0

func _initialize()->void:
	verify_contacts.call_deferred()

func contact_fixture(behavior:int,rate:int)->CombatEncounter:
	var enc:=fixture(behavior)
	if behavior==EnemyDefinition.Behavior.MINE_LAYER:
		enc.routes[0].points=PackedVector2Array([Vector2(254,-50),Vector2(254,320),Vector2(254,320),Vector2(254,320),Vector2(254,-50)])
		enc.waves[0].spawns[0].firing_rate_multiplier=rate
		# The real source can outlive grace; repeated ticks of the same
		# physical mine must never spend a second shield.
		enc.waves[0].spawns[0].mine_duration=.85
		if rate==2:
			enc.enemies[0].model_id=&"mine"
			enc.waves[0].spawns[0].reward_id=&""
	return enc

func witness(behavior:int,rate:int)->void:
	var scene:=Scene.instantiate() as Sortie
	scene.encounter=contact_fixture(behavior,rate)
	scene.fixture_hazards=false
	root.add_child(scene)
	scene.set_physics_process(false);scene._ship.set_physics_process(false);scene._ship.set_process_input(false)
	var d:=scene._waves
	check(d.validation_errors.is_empty(),"admitted fixture: "+str(d.validation_errors))
	check(d.enable_cyclic_flight_fixture(),"cyclic enabled before first physical frame")
	scene._ship.position=Vector2(618,864) if behavior==EnemyDefinition.Behavior.NEEDLE else Vector2(254,864)
	scene._previous_ship_position=scene._ship.position
	# Three shields let the fixture observe multiple contacts, without altering hit/grace rules.
	scene.run.configure_rules(State.Rules.CORE_V1,State.TerminalTie.FATAL_CONTACT,3)
	for i in 3:scene.run.collect_pickup(State.Pickup.SHIELD)
	var physical:=[];var accepted:=[];var mine_seen:={}
	var on_dive:=func(serial,fraction):
		var actor=d.live_enemies[0]
		physical.append({"time":scene.run.elapsed_time,"serial":serial,"cycle":actor.cycle_index,"grace":scene.run.invulnerability_remaining,"fraction":fraction})
	scene._threats.dive_contact_source.connect(on_dive)
	var on_hit:=func(row):accepted.append({"time":scene.run.elapsed_time,"row":row.duplicate()})
	scene.run.core_damage_accepted.connect(on_hit)
	for tick in range(1,2701):
		scene._physics_process(STEP)
		for mine in d.mines:
			if not mine.active or mine_seen.has(mine.threat_source.authored_id):continue
			if absf(scene._ship.position.x-mine.origin.x)>mine.spawn.mine_width*.5+12 or scene._ship.position.y<mine.origin.y-12:continue
			mine_seen[mine.threat_source.authored_id]=true
			physical.append({"time":scene.run.elapsed_time,"serial":mine.threat_source.instance_serial,"source":mine.threat_source.authored_id,"cycle":d.live_enemies[0].cycle_index,"grace_after":scene.run.invulnerability_remaining})
		if physical.size()>=3:break
	check(physical.size()==3 and d.validation_errors.is_empty(),"three actual physical events observed")
	var ids:=accepted.map(func(row):return row.row.id)
	check(accepted.size()==3 and ids[0]!=ids[1] and ids[1]!=ids[2] and ids[0]!=ids[2] and scene.run.primary_tier==3 and scene.run.passive_shields==0,"Each distinct recurring physical contact spends one shield; no duplicate per event")
	for row in accepted:
		check(row.row.absorbed and row.row.before==3 and row.row.after==3,"Shield rule and rank unchanged")
	print("GP CONTACT "+JSON.stringify({"behavior":behavior,"rate":rate,"physical":physical,"accepted":accepted,"rank":scene.run.primary_tier,"shield":scene.run.passive_shields,"errors":d.validation_errors}))
	scene._threats.dive_contact_source.disconnect(on_dive)
	scene.run.core_damage_accepted.disconnect(on_hit)
	if scene._core_sfx!=null:scene._core_sfx.reset()
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop();player.stream=null
	scene.queue_free();await process_frame

func verify_contacts()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(0,true)
	await witness(EnemyDefinition.Behavior.NEEDLE,1)
	await witness(EnemyDefinition.Behavior.MINE_LAYER,1)
	await witness(EnemyDefinition.Behavior.MINE_LAYER,2)
	print("GP CONTACT WITNESS failures=",failures)
	quit(int(failures>0))
