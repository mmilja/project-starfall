extends "r32_integrated_candidate_smoke.gd"
const Director:=preload("res://combat/wave_director.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Bulwark:=preload("res://combat/strategy/bulwark_pattern.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func source()->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=&"bulwark_fixture";def.model_id=&"bulwark";def.behavior=EnemyDefinition.Behavior.BULWARK;def.health=8;def.radius=22;def.sprite_size=68
	var rook:=EnemyDefinition.new();rook.id=&"bulwark_ally";rook.model_id=&"rook";rook.behavior=EnemyDefinition.Behavior.ROOK;rook.health=8;rook.radius=14;rook.sprite_size=54
	var route:=FlightRoute.new();route.id=&"bulwark_path";route.travel_seconds=8.0;route.exits_on_completion=true;route.points=PackedVector2Array([Vector2(180,-55),Vector2(180,300),Vector2(180,300),Vector2(180,300),Vector2(120,240),Vector2(120,-55)])
	var other:=FlightRoute.new();other.id=&"ally_path";other.travel_seconds=8.0;other.exits_on_completion=true;other.points=PackedVector2Array([Vector2(222,-55),Vector2(222,270),Vector2(222,270),Vector2(222,270),Vector2(160,220),Vector2(160,-55)])
	var owner:=SpawnEvent.new();owner.id=&"bulwark_01";owner.enemy_id=def.id;owner.route_id=route.id;owner.protected_spawn_ids=[&"ally_01"];owner.protection_starts_at_seconds=2.0;owner.protection_seconds=2.0
	var ally:=SpawnEvent.new();ally.id=&"ally_01";ally.enemy_id=rook.id;ally.route_id=other.id;ally.attack_at_seconds=3.0
	var clear:=WaveClear.new();clear.id=&"bulwark_clear"
	var wave:=WaveDefinition.new();wave.id=&"bulwark_test";wave.clear_id=clear.id;wave.spawns=[owner,ally];wave.minimum_survival_seconds=8.0
	var enc:=CombatEncounter.new();enc.id=&"dead_colony";enc.enemies=[def,rook];enc.routes=[route,other];enc.clear_conditions=[clear];enc.waves=[wave]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var enc:=source();var catalog:=Catalog.new(enc)
	check(catalog.errors.is_empty(),"Admitted finite Bulwark source "+str(catalog.errors))
	var law:=Dynamic.legality(enc.waves[0],catalog)
	check(law.ok,"Legal paid guard/actual gunner channel "+str(law.get("reason","")))
	var price:=Dynamic.new_price(enc.waves[0],catalog)
	check(price.ok and price.total>12,"Actual two actor and protection overlap price "+str(price))
	var bad:=source();bad.routes[1].points[2].x+=20.0
	check(not Catalog.new(bad).errors.is_empty(),"Moving linked ally during finite screen refused")
	var wrong:=source();wrong.waves[0].spawns[0].protected_spawn_ids=[&"missing"]
	check(not Catalog.new(wrong).errors.is_empty(),"Missing exact linked actor refused")
	var cases:=0
	for branch in ["cooldown","owner_killed","ally_killed"]:
		var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
		scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
		root.add_child(scene);await quiet(scene)
		check(scene._waves.validation_errors.is_empty(),"Actual fixture validates")
		for tick in 160:
			steer(scene,648.0,true);scene._physics_process(STEP)
		var d:Director=scene._waves
		var owner=d.live_enemies.filter(func(e):return e.spawn.id==&"bulwark_01")[0]
		var ally=d.live_enemies.filter(func(e):return e.spawn.id==&"ally_01")[0]
		check(d.bulwark_ally(owner)==ally and d.can_damage(ally),"Actual linked screen is physical, not global immunity")
		check(Present.role_key(owner.definition)=="bulwark" and Present.role_hull(owner.definition).resource_path.ends_with("bulwark.png"),"Actual distinct hull")
		var before:int=ally.health
		var at:Vector2=ally.position
		check(scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==before,"Center ray intercepted by real screen")
		var flank:=at+Vector2(ally.radius*.85,0)
		check(scene._range.hit_target(flank+Vector2(0,200),flank-Vector2(0,30),1) and ally.health==before-1,"Exposed right flank still hittable")
		if branch=="owner_killed":
			d.damage(owner,owner.health)
			check(d.bulwark_ally(owner)==null and scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==before-2,"Owner death removes screen immediately")
		elif branch=="ally_killed":
			d.damage(ally,ally.health)
			check(d.bulwark_ally(owner)==null and owner in d.live_enemies,"Ally death removes screen immediately")
		else:
			while scene.run.elapsed_time<4.2:
				steer(scene,648.0,true);scene._physics_process(STEP)
			check(d.bulwark_ally(owner)==null,"Finite cooldown opens all approaches")
			at=ally.position
			check(scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==before-2,"Center now hits after cooldown")
		cases+=1
		await close_scene(scene)
	print("V05 Bulwark actual screen cases=%d price_q=%d failures=%d"%[cases,price.get("total",-1),failures]);quit(int(failures>0))
