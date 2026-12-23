extends "r32_integrated_candidate_smoke.gd"
const Director:=preload("res://combat/wave_director.gd")
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pattern:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func source(right:bool)->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=&"ghostwing_fixture";def.model_id=&"ghostwing";def.behavior=EnemyDefinition.Behavior.GHOSTWING;def.health=3;def.radius=18;def.sprite_size=72
	var path:=FlightRoute.new();path.id=&"ghostwing_route";path.travel_seconds=8.5;path.exits_on_completion=true
	for point in [Vector2(-55,190),Vector2(520,235),Vector2(520,235),Vector2(520,235),Vector2(775,210)]:
		path.points.append(Vector2(720-point.x,point.y) if right else point)
	var spawn:=SpawnEvent.new();spawn.id=&"ghostwing_01";spawn.enemy_id=def.id;spawn.route_id=path.id;spawn.attack_at_seconds=3.0
	var clear:=WaveClear.new();clear.id=&"ghostwing_clear"
	var wave:=WaveDefinition.new();wave.id=&"ghostwing_test";wave.clear_id=clear.id;wave.spawns=[spawn];wave.minimum_survival_seconds=8.5
	var enc:=CombatEncounter.new();enc.id=&"crimson_nebula";enc.enemies=[def];enc.routes=[path];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var commits:=0;var canceled:=0
	for right in [false,true]:
		var enc:=source(right);var catalog:=Catalog.new(enc)
		check(catalog.errors.is_empty(),"Admitted visible Ghostwing endpoint "+str(catalog.errors))
		var safe_x:=540.0 if right else 180.0
		var law:=Dynamic.legality(enc.waves[0],catalog,{"safe_x":safe_x})
		check(law.ok and law.get("geometry",{}).get("hazards",[]).size()==1,"One safe complete fan envelope "+str(law.get("reason","")))
		var price:=Dynamic.new_price(enc.waves[0],catalog);check(price.ok and price.total==10,"Derived 10q fixture price "+str(price))
		var bad:=source(right);bad.routes[0].points[2].x+=20.0
		check(not Catalog.new(bad).errors.is_empty(),"Moving endpoint rejected")
		for interrupt in [false,true]:
			var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
			scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
			root.add_child(scene);await quiet(scene)
			var records:Array[Dictionary]=[];var origin:=Vector2.ZERO;var first_x:=0.0;var travel_seen:=false
			scene.hostile_bolt_committed.connect(func(b):
				if b.threat_source!=null and b.threat_source.authored_id==&"ghostwing_01":records.append({"origin":b.position,"velocity":b.velocity,"source":b.threat_source}))
			for tick in 430:
				steer(scene,safe_x,true);scene._physics_process(STEP)
				if scene._waves.live_enemies.is_empty():continue
				var actor=scene._waves.live_enemies[0]
				if tick==0:first_x=actor.position.x
				if absf(actor.position.x-first_x)>180.0:travel_seen=true
				if actor.lane_locked and origin==Vector2.ZERO:
					origin=actor.lane_origin
					check(travel_seen,"Actual side crossing before endpoint tell")
					if interrupt:scene._waves.damage(actor,actor.health)
					else:check(Present.role_key(actor.definition)=="ghostwing" and Present.role_hull(actor.definition).resource_path.ends_with("ghostwing.png"),"Actual distinct Ghostwing hull")
				elif actor.lane_locked:check(actor.lane_origin==origin,"Endpoint fixed through warning")
			check(origin!=Vector2.ZERO,"Actual charge reached")
			if interrupt:
				check(records.is_empty(),"Precommit destruction prevents fan");canceled+=1
			else:
				check(records.size()==3,"Exactly one actual three-ray fan")
				if records.size()==3:
					var rays:=Pattern.directions()
					for i in 3:
						var row:=records[i];var threat:Source=row.source
						check(threat.kind==Source.Kind.ENEMY_MUZZLE and threat.launch_anchor.is_equal_approx(origin) and row.origin.is_equal_approx(origin) and row.velocity.is_equal_approx(rays[i]*Pattern.SPEED),"True endpoint origin and actual fan velocity")
					commits+=1
			await close_scene(scene)
	check(commits==2 and canceled==2,"Both actual mirrored options")
	print("V07 Ghostwing fan_commits=%d canceled=%d failures=%d"%[commits,canceled,failures]);quit(int(failures>0))
