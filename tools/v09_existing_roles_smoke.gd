extends "r32_integrated_candidate_smoke.gd"
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Source:=preload("res://combat/threat_source.gd")
const Present:=preload("res://combat/enemy_presentation.gd")

func actor(enc:CombatEncounter,wave:WaveDefinition,id:StringName,model:StringName,behavior:int,at:Vector2,duration:float,health:int,radius:float)->SpawnEvent:
	var def:=EnemyDefinition.new();def.id=StringName(str(id)+"_model");def.model_id=model;def.behavior=behavior;def.health=health;def.radius=radius;def.sprite_size=radius*3
	var path:=FlightRoute.new();path.id=StringName(str(id)+"_route");path.travel_seconds=duration;path.exits_on_completion=true
	path.points=PackedVector2Array([Vector2(at.x,-55),at,at,at,Vector2(at.x,-55)])
	var spawn:=SpawnEvent.new();spawn.id=id;spawn.enemy_id=def.id;spawn.route_id=path.id
	enc.enemies.append(def);enc.routes.append(path);wave.spawns.append(spawn)
	return spawn

func build(kind:String,right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"event_horizon" if kind!="broadside" else &"final_armada"
	var clear:=WaveClear.new();clear.id=&"clear"
	var w:=WaveDefinition.new();w.id=&"finite_roles_fixture";w.clear_id=clear.id;w.minimum_survival_seconds=8.0
	enc.clear_conditions=[clear];enc.waves=[w]
	var at:=Vector2(200 if right else 520,230)
	match kind:
		"broadside":
			var ship:=actor(enc,w,&"owner",&"broadside",EnemyDefinition.Behavior.BROADSIDE,at,7.5,12,36)
			ship.attack_at_seconds=3.0
			ship.broadside_lanes=PackedVector2Array([Vector2(20 if right else -20,24),Vector2(-20 if right else 20,24)])
		"pylon":
			var ship:=actor(enc,w,&"owner",&"pylon",EnemyDefinition.Behavior.DRIFT_PYLON,at,8.0,6,24)
			var lens:=actor(enc,w,&"anchor",&"lens",EnemyDefinition.Behavior.TARGET,Vector2(504 if right else 216,220),8.0,6,24)
			ship.escort_id=lens.id;ship.controlled_attack_id=&"owned_curve";lens.field_shield_seconds=1.5
			var event:=WaveDefinition.CurveEvent.new();event.attack_id=ship.controlled_attack_id;event.emitter=lens.id;event.physical_origin=true;event.warning_at=2.5;event.lead=1.0;event.mirrored=right
			w.curves=[event]
		"grappler":
			var ship:=actor(enc,w,&"owner",&"grappler",EnemyDefinition.Behavior.GRAPPLER,at,8.0,6,21)
			var anchor_at:=Vector2(280 if right else 440,360)
			var anchor:=actor(enc,w,&"anchor",&"scout",EnemyDefinition.Behavior.TARGET,anchor_at,8.0,3,16)
			var event:=WaveDefinition.Tether.new();event.id=&"owned_tether";event.owner_id=ship.id;event.anchor_id=anchor.id;event.warning_at=2.5;event.warning_seconds=1.2;event.active_seconds=.8;event.from_x=at.x;event.to_x=anchor_at.x;event.top=740;event.bottom=916;event.width=18;event.escape_x=540 if right else 180
			w.tethers=[event]
	return enc

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var cases:=0;var prices:Dictionary={}
	for kind in ["broadside","pylon","grappler"]:
		for right in [false,true]:
			var enc:=build(kind,right);var catalog:=Catalog.new(enc)
			check(catalog.errors.is_empty(),"Actual catalog "+kind+" "+str(catalog.errors))
			var safe_x:=540.0 if right else 180.0
			var law:=Dynamic.legality(enc.waves[0],catalog,{"safe_x":safe_x})
			check(law.ok,"Actual finite role envelope "+kind+" "+str(law.get("reason","")))
			var price:=Dynamic.new_price(enc.waves[0],catalog);check(price.ok and price.total>0,"Actual source price")
			if not prices.has(kind):prices[kind]=price.total
			else:check(prices[kind]==price.total,"Mirrored prices")
			var bad:=build(kind,right)
			if kind=="broadside":bad.waves[0].spawns[0].broadside_lanes[0].x*=3.0
			elif kind=="pylon":bad.waves[0].curves[0].additional_mirrors=[true]
			else:bad.waves[0].tethers[0].from_x+=20.0
			var bad_catalog:=Catalog.new(bad)
			check(not bad_catalog.errors.is_empty() or not Dynamic.legality(bad.waves[0],bad_catalog,{"safe_x":safe_x}).ok,"Forged source geometry rejected "+kind)
			for kill_mode in ["alive","before_owner","after_owner"]+(["before_anchor"] if kind!="broadside" else []):
				var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
				scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
				root.add_child(scene);await quiet(scene)
				var records:Array[Dictionary]=[];var launched:Array[Dictionary]=[];var committed:Array[bool]=[]
				scene.hostile_bolt_committed.connect(func(b):
					if b.threat_source!=null and b.threat_source.authored_id==&"owner":records.append({"origin":b.position,"source":b.threat_source}))
				scene._waves.curve_launched.connect(func(c):launched.append({"origin":c.position_at(0),"source":c.threat_source}))
				scene._waves.belt.resolved.connect(func(_id,accepted,_time):committed.append(accepted))
				var killed:=false;var post_tail:=false;var actual_hull:=false
				for tick in 450:
					steer(scene,safe_x,true);scene._physics_process(STEP)
					var owner=scene._waves.belt_member(&"owner")
					if owner!=null:
						actual_hull=actual_hull or Present.role_key(owner.definition)==kind and Present.role_hull(owner.definition)!=null
					var anchor=scene._waves.belt_member(&"anchor")
					if not killed:
						if kill_mode=="before_owner" and tick==145 and owner!=null:scene._waves.damage(owner,owner.health);killed=true
						elif kill_mode=="before_anchor" and tick==145 and anchor!=null:scene._waves.damage(anchor,anchor.health);killed=true
						elif kill_mode=="after_owner" and owner!=null and (records.size()>=2 or not launched.is_empty() or not committed.is_empty() and committed[0]):scene._waves.damage(owner,owner.health);killed=true
					if kind=="grappler" and not committed.is_empty() and committed[0]:
						var now:float=scene.run.elapsed_time
						if not scene._waves.belt.contact_sources(Vector2(enc.waves[0].tethers[0].x_at(now),864),Vector2(enc.waves[0].tethers[0].x_at(now),864),now-STEP,now,12.0).is_empty():post_tail=true
				check(actual_hull,"Actual visible role hull "+kind)
				if kind=="broadside":
					var count:=4 if kill_mode=="alive" else (2 if kill_mode=="after_owner" else 0)
					check(records.size()==count,"Bounded alternating actual volleys "+str([kill_mode,records.size()]))
					for i in records.size():
						var ray:=Vector2(enc.routes[0].position_at(3.0).x+enc.waves[0].spawns[0].broadside_lanes[i/2].x+(-7 if i%2==0 else 7),266.0)
						check(records[i].origin.is_equal_approx(ray) and records[i].source.launch_anchor.is_equal_approx(ray),"Actual side muzzle")
				elif kind=="pylon":
					var count:=1 if kill_mode in ["alive","after_owner"] else 0
					check(launched.size()==count,"Pylon real assisted commitment "+str([kill_mode,launched.size()]))
					if count==1 and launched.size()==1:check(launched[0].source.authored_id==&"anchor" and launched[0].origin.is_equal_approx(enc.routes[1].position_at(2.5)),"Actual Lens source")
				else:
					var success:bool=kill_mode in ["alive","after_owner"]
					check(committed.size()==1 and committed[0]==success and post_tail==success,"Actual tether commitment and contact "+str([kill_mode,committed,post_tail]))
				await close_scene(scene);cases+=1
	print("V09 existing roles cases=%d prices=%s failures=%d"%[cases,prices,failures]);quit(int(failures>0))
