extends "r32_integrated_candidate_smoke.gd"
const Director:=preload("res://combat/wave_director.gd")
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pattern:=preload("res://combat/strategy/picket_pattern.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func source(right:bool)->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=&"picket_fixture";def.model_id=&"picket";def.behavior=EnemyDefinition.Behavior.PICKET;def.health=3;def.radius=18;def.sprite_size=64
	var path:=FlightRoute.new();path.id=&"picket_route";path.travel_seconds=8;path.exits_on_completion=true
	for point in [Vector2(180,-55),Vector2(180,240),Vector2(180,240),Vector2(180,240),Vector2(500,250),Vector2(500,-55)]:
		path.points.append(Vector2(720-point.x,point.y) if right else point)
	var spawn:=SpawnEvent.new();spawn.id=&"picket_01";spawn.enemy_id=def.id;spawn.route_id=path.id;spawn.attack_at_seconds=3.0
	var clear:=WaveClear.new();clear.id=&"picket_clear"
	var wave:=WaveDefinition.new();wave.id=&"picket_test";wave.clear_id=clear.id;wave.spawns=[spawn]
	wave.minimum_survival_seconds=8.0
	var enc:=CombatEncounter.new();enc.id=&"orbital_defense";enc.enemies=[def];enc.routes=[path];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var shots:=0
	var canceled:=0
	for right in [false,true]:
		var enc:=source(right)
		var catalog:=Catalog.new(enc)
		check(catalog.errors.is_empty(),"Admitted finite Picket source "+str(catalog.errors))
		var law:=Dynamic.legality(enc.waves[0],catalog)
		check(law.ok and law.get("geometry",{}).get("hazards",[]).size()==1,"One safe priced Picket channel "+str(law.get("reason","")))
		var price:=Dynamic.new_price(enc.waves[0],catalog)
		check(price.ok and price.total==6,"Derived 6q one-ray Picket price "+str(price))
		var bad:=source(right);bad.routes[0].points[2].x+=20.0
		check(not Catalog.new(bad).errors.is_empty(),"Moving muzzle during warn/commit refused")
		for interrupt in [false,true]:
			var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
			scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
			root.add_child(scene);await quiet(scene)
			check(scene._waves.validation_errors.is_empty(),"Actual fixture validates")
			var records:Array[Dictionary]=[]
			scene.hostile_bolt_committed.connect(func(b):
				if b.threat_source!=null and b.threat_source.authored_id==&"picket_01":records.append({"origin":b.position,"velocity":b.velocity,"source":b.threat_source}))
			var aimed:=Vector2.ZERO;var frozen_origin:=Vector2.ZERO;var relocated:=false
			for tick in 440:
				var t:=float(tick)/60.0
				var x:=648.0 if (not right)==(t<2.6) else 72.0
				steer(scene,x,true)
				scene._physics_process(STEP)
				if scene._waves.live_enemies.is_empty():continue
				var actor=scene._waves.live_enemies[0]
				check(Present.role_key(actor.definition)=="picket" and Present.role_hull(actor.definition).resource_path.ends_with("picket.png"),"Actual Picket hull")
				if actor.lane_locked and aimed==Vector2.ZERO:
					aimed=actor.picket_direction;frozen_origin=actor.lane_origin
					if interrupt:scene._waves.damage(actor,actor.health)
				elif actor.lane_locked:check(actor.picket_direction.is_equal_approx(aimed),"Aim frozen through actual tell")
				if t>5.0 and absf(actor.position.x-frozen_origin.x)>32.0:relocated=true
			check(aimed!=Vector2.ZERO,"Real warning window reached")
			if interrupt:
				check(records.is_empty(),"Destroyed Picket cancels uncommitted shot");canceled+=1
			else:
				check(records.size()==1 and relocated,"One actual shot then relocation")
				if records.size()==1:
					var row:=records[0];var threat:Source=row.source
					check(threat.kind==Source.Kind.ENEMY_MUZZLE and threat.launch_anchor.is_equal_approx(frozen_origin) and row.origin.is_equal_approx(frozen_origin) and row.velocity.is_equal_approx(aimed*Pattern.SPEED),"Real immutable projected shot")
					shots+=1
			await close_scene(scene)
	check(shots==2 and canceled==2,"Mirrored actual Picket cases")
	print("V04 Picket shots=%d canceled=%d failures=%d"%[shots,canceled,failures]);quit(int(failures>0))
