extends "r32_integrated_candidate_smoke.gd"
const Director:=preload("res://combat/wave_director.gd")
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pattern:=preload("res://combat/strategy/wellwright_pattern.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func source(right:bool)->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=&"wellwright_fixture";def.model_id=&"wellwright";def.behavior=EnemyDefinition.Behavior.WELLWRIGHT;def.health=8;def.radius=34;def.sprite_size=108
	var path:=FlightRoute.new();path.id=&"wellwright_route";path.travel_seconds=8.5;path.exits_on_completion=true
	for point in [Vector2(520,-55),Vector2(520,235),Vector2(520,235),Vector2(520,235),Vector2(775,210)]:
		path.points.append(Vector2(720-point.x,point.y) if right else point)
	var spawn:=SpawnEvent.new();spawn.id=&"wellwright_01";spawn.enemy_id=def.id;spawn.route_id=path.id;spawn.attack_at_seconds=3.0
	var clear:=WaveClear.new();clear.id=&"wellwright_clear"
	var wave:=WaveDefinition.new();wave.id=&"wellwright_test";wave.clear_id=clear.id;wave.spawns=[spawn];wave.minimum_survival_seconds=8.5
	var enc:=CombatEncounter.new();enc.id=&"event_horizon";enc.enemies=[def];enc.routes=[path];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var cases:=0;var prices:Array[int]=[]
	for right in [false,true]:
		var enc:=source(right);var catalog:=Catalog.new(enc)
		check(catalog.errors.is_empty(),"Admitted Wellwright "+str(catalog.errors))
		var safe_x:=540.0 if right else 180.0
		var law:=Dynamic.legality(enc.waves[0],catalog,{"safe_x":safe_x})
		check(law.ok and law.get("geometry",{}).get("hazards",[]).size()==2,"Two separate paid closure windows "+str(law.get("reason","")))
		var price:=Dynamic.new_price(enc.waves[0],catalog);check(price.ok and price.total==26,"Actual derived two owned 6q pulses "+str(price));prices.append(price.total)
		var bad:=source(right);bad.routes[0].points[2].x+=20.0
		check(not Catalog.new(bad).errors.is_empty(),"Moving lens rejected")
		for interrupt_after in [0,1,2]:
			var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
			scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
			root.add_child(scene);await quiet(scene)
			var origin:=Vector2.ZERO;var seen:Dictionary={};var killed:=false;var post_commit_seen:=false
			for tick in 430:
				steer(scene,safe_x,true);scene._physics_process(STEP)
				for pulse in scene._waves.mines:
					if pulse.field_pulse_index<0:continue
					var index:int=pulse.field_pulse_index
					var threat:Source=pulse.threat_source
					check(pulse.active and pulse.origin.is_equal_approx(Pattern.lens(origin,34.0,index)) and threat.kind==Source.Kind.ENEMY_MUZZLE and threat.launch_anchor.is_equal_approx(pulse.origin) and threat.authored_id==&"wellwright_01" and is_equal_approx(pulse.ends_at-pulse.active_at,Pattern.DURATION),"Physical lens and finite committed effect")
					check(pulse.contact_fraction(pulse.origin,pulse.origin)==-1.0,"Not a shootable mine")
					seen[index]=true
					if killed:post_commit_seen=true
				if scene._waves.live_enemies.is_empty():continue
				var actor=scene._waves.live_enemies[0]
				if actor.lane_locked and origin==Vector2.ZERO:
					origin=actor.lane_origin
					check(Present.role_key(actor.definition)=="wellwright" and Present.role_hull(actor.definition).resource_path.ends_with("wellwright.png"),"Actual Wellwright hull")
				if not killed and ((interrupt_after==0 and actor.lane_locked) or (interrupt_after==1 and seen.has(0))):
					scene._waves.damage(actor,actor.health);killed=true
			check(origin!=Vector2.ZERO and seen.size()==interrupt_after and scene._waves.mines.is_empty(),"Finite pulse count after interruption %d: %s"%[interrupt_after,seen])
			if interrupt_after==1:check(post_commit_seen,"Committed pulse persists after source destruction")
			await close_scene(scene);cases+=1
		var hit=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
		hit.encounter=enc;hit.fixture_hazards=false;hit.fixture_results=true;hit.preserve_curved_fixture=false
		root.add_child(hit);await quiet(hit)
		var center:=enc.routes[0].position_at(3.0)
		var lens:=Pattern.lens(center,34.0,0)
		var before:int=hit.run.core_unshielded_contacts
		for tick in 230:
			steer(hit,lens.x,true);hit._physics_process(STEP)
		check(hit.run.core_unshielded_contacts==before+1,"Actual field contact accepted once")
		await close_scene(hit);cases+=1
	print("V09 Wellwright cases=%d prices=%s failures=%d"%[cases,prices,failures]);quit(int(failures>0))
