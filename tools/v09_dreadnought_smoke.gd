extends "r32_integrated_candidate_smoke.gd"
const Director:=preload("res://combat/wave_director.gd")
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pattern:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func source(right:bool)->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=&"dreadnought_fixture";def.model_id=&"dreadnought";def.behavior=EnemyDefinition.Behavior.DREADNOUGHT;def.health=10;def.radius=36;def.sprite_size=108
	var path:=FlightRoute.new();path.id=&"dreadnought_route";path.travel_seconds=10.5;path.exits_on_completion=true
	for point in [Vector2(520,-55),Vector2(520,235),Vector2(520,235),Vector2(520,235),Vector2(520,235),Vector2(520,235),Vector2(775,210)]:
		path.points.append(Vector2(720-point.x,point.y) if right else point)
	var spawn:=SpawnEvent.new();spawn.id=&"dreadnought_01";spawn.enemy_id=def.id;spawn.route_id=path.id;spawn.attack_at_seconds=3.0
	var clear:=WaveClear.new();clear.id=&"dreadnought_clear"
	var wave:=WaveDefinition.new();wave.id=&"dreadnought_test";wave.clear_id=clear.id;wave.spawns=[spawn];wave.minimum_survival_seconds=10.5
	var enc:=CombatEncounter.new();enc.id=&"final_armada";enc.enemies=[def];enc.routes=[path];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var cases:=0
	for right in [false,true]:
		var enc:=source(right);var catalog:=Catalog.new(enc)
		check(catalog.errors.is_empty(),"Admitted Dreadnought "+str(catalog.errors))
		var safe_x:=540.0 if right else 180.0
		var law:=Dynamic.legality(enc.waves[0],catalog,{"safe_x":safe_x})
		check(law.ok and law.get("geometry",{}).get("hazards",[]).size()==3,"Three complete physical firing windows "+str(law.get("reason","")))
		var price:=Dynamic.new_price(enc.waves[0],catalog);check(price.ok and price.total==16,"Derived 16q fixture "+str(price))
		var bad:=source(right);bad.routes[0].points[3].x+=20.0
		check(not Catalog.new(bad).errors.is_empty(),"Moving between ports rejected")
		for interrupt_after in [0,1,2,3]:
			var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
			scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
			root.add_child(scene);await quiet(scene)
			var records:Array[Dictionary]=[];var origin:=Vector2.ZERO
			scene.hostile_bolt_committed.connect(func(b):
				if b.threat_source!=null and b.threat_source.authored_id==&"dreadnought_01":records.append({"origin":b.position,"velocity":b.velocity,"source":b.threat_source}))
			for tick in 575:
				steer(scene,safe_x,true);scene._physics_process(STEP)
				if scene._waves.live_enemies.is_empty():continue
				var actor=scene._waves.live_enemies[0]
				if actor.lane_locked:
					if origin==Vector2.ZERO:
						origin=actor.lane_origin
						check(Present.role_key(actor.definition)=="dreadnought" and Present.role_hull(actor.definition).resource_path.ends_with("dreadnought.png"),"Actual Dreadnought hull")
					check(actor.lane_origin==origin,"Actual held firing ports")
					if actor.lane_index==interrupt_after:scene._waves.damage(actor,actor.health)
			var expected:Array[Dictionary]=[]
			for index in interrupt_after:expected.append_array(Pattern.rays(origin,36.0,index))
			check(origin!=Vector2.ZERO and records.size()==expected.size(),"Finite sequence interrupted after %d: %s"%[interrupt_after,records.size()])
			for i in mini(records.size(),expected.size()):
				var row:=records[i];var ray:=expected[i];var threat:Source=row.source
				check(threat.kind==Source.Kind.ENEMY_MUZZLE and threat.launch_anchor.is_equal_approx(ray.origin) and row.origin.is_equal_approx(ray.origin) and row.velocity.is_equal_approx(ray.direction*Pattern.SPEED),"True fitted port and ray")
			await close_scene(scene);cases+=1
	print("V09 Dreadnought cases=%d failures=%d"%[cases,failures]);quit(int(failures>0))
