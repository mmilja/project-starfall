extends SceneTree
const Director:=preload("res://combat/wave_director.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func source(model:StringName)->CombatEncounter:
	var def:=EnemyDefinition.new();def.id=StringName(String(model)+"_fixture");def.model_id=model;def.health=8;def.radius=24
	match model:
		&"mine":def.behavior=EnemyDefinition.Behavior.MINE_LAYER
		&"rail":def.behavior=EnemyDefinition.Behavior.RAIL_TENDER
		&"barge":def.behavior=EnemyDefinition.Behavior.SALVAGE_BARGE
	var x:=180.0 if model==&"mine" else 360.0
	var path:=FlightRoute.new();path.id=&"owner_path";path.travel_seconds=10.0;path.exits_on_completion=true
	path.points=PackedVector2Array([Vector2(x,-55),Vector2(x,220),Vector2(x,220),Vector2(x,220),Vector2(x,220),Vector2(x,-55)])
	var owner:=SpawnEvent.new();owner.id=&"owner";owner.enemy_id=def.id;owner.route_id=path.id
	var clear:=WaveClear.new();clear.id=&"resolve"
	var wave:=WaveDefinition.new();wave.id=&"colony_role";wave.clear_id=clear.id;wave.spawns=[owner];wave.minimum_survival_seconds=11.0
	var enc:=CombatEncounter.new();enc.id=&"dead_colony";enc.enemies=[def];enc.routes=[path];enc.clear_conditions=[clear];enc.waves=[wave]
	if model==&"mine":
		owner.attack_at_seconds=3.0;owner.mine_width=60.0;owner.mine_fuse=1.2;owner.mine_duration=.35
	elif model==&"rail":
		owner.attack_at_seconds=2.1;owner.controlled_attack_id=&"rail_test"
		var rail:=WaveDefinition.Rail.new();rail.attack_id=owner.controlled_attack_id;rail.warning_at=3.0;rail.warning_seconds=.75;rail.active_seconds=.5;rail.left=320;rail.right=400;rail.escape_x=180;wave.rails=[rail]
	else:
		var rook:=EnemyDefinition.new();rook.id=&"paid_rook";rook.model_id=&"rook";rook.behavior=EnemyDefinition.Behavior.ROOK;rook.health=3;rook.radius=14
		enc.enemies.append(rook)
		for i in [0,1]:
			var side:float=-1.0 if i==0 else 1.0
			var wing:=FlightRoute.new();wing.id=StringName("wing%d"%i);wing.travel_seconds=6.0;wing.exits_on_completion=true
			var hold:=Vector2(360+180*side,310)
			wing.points=PackedVector2Array([Vector2(360+22*side,220),hold,hold,hold,hold,Vector2(hold.x,-55)])
			var child:=SpawnEvent.new();child.id=StringName("child%d"%i);child.enemy_id=rook.id;child.route_id=wing.id;child.at_seconds=3.05+i*2.0;child.attack_at_seconds=2.8
			enc.routes.append(wing);wave.spawns.append(child)
			var event:=WaveDefinition.EscortRelease.new();event.id=StringName("release%d"%i);event.owner_id=owner.id;event.escort_id=child.id;event.warning_at=2.0+i*2.0;event.release_at=2.8+i*2.0;wave.escort_releases.append(event)
	return enc

func run_case(enc:CombatEncounter,kill_at:float,defuse:bool=false)->Dictionary:
	var d:=Director.new(enc);d.reset();var fired:Array=[];var releases:Array=[];var spawned:={};var mine_witness:Array=[];var killed:=false;var post_commit_rail:=false
	d.controller_resolved.connect(func(id,attack,committed,at):fired.append([id,attack,committed,at]))
	d.belt.resolved.connect(func(id,committed,at):releases.append([id,committed,at]))
	for frame in range(1,661):
		var time:=float(frame)/60.0
		d.advance(time)
		for a in d.live_enemies:
			spawned[a.spawn.id]=true
			if a.spawn.id==&"owner":check(Present.role_key(a.definition)==String(a.definition.model_id) and Present.role_hull(a.definition)!=null,"Actual physical role hull")
		if kill_at>=0.0 and time>=kill_at and not killed:
			for a in d.live_enemies.duplicate():
				if a.spawn.id==&"owner":d.damage(a,a.health);killed=true;break
		d.resolve_controllers();d.resolve_belt();d.resolve_specials();d.resolve_groups()
		if not d.mines.is_empty() and mine_witness.is_empty():
			var m:Director.Mine=d.mines[0];mine_witness.append([m.origin,m.threat_source.is_valid(),m.active_at,m.ends_at])
			if defuse:check(d.defuse(m.origin-Vector2(0,20),m.origin+Vector2(0,20)),"Actual committed mine can be defused while arming")
		if d.current_rail()!=null and d.rail_active(d.current_rail()):post_commit_rail=true
	check(d.validation_errors.is_empty(),"Actual finite source valid")
	check(d.mines.is_empty(),"No unbounded mine remains")
	return {"fired":fired,"releases":releases,"spawned":spawned,"mine":mine_witness,"rail":post_commit_rail,"killed":killed}

func _initialize()->void:
	call_deferred("verify")

func verify()->void:
	var count:=0;var prices:={}
	for model in [&"mine",&"rail",&"barge"]:
		var enc:=source(model);var catalog:=Catalog.new(enc)
		check(catalog.errors.is_empty(),"Finite exact source "+str(model)+str(catalog.errors))
		var law:=Dynamic.legality(enc.waves[0],catalog)
		check(law.ok,"Complete conservative role geometry "+str(model)+": "+str(law.get("reason","")))
		var price:=Dynamic.new_price(enc.waves[0],catalog);check(price.ok,"Actual source price "+str(model));prices[model]=price.get("total",-1)
		var before:=run_case(enc,2.4);var after:=run_case(enc,3.3);var alive:=run_case(enc,-1.0)
		if model==&"mine":
			check(before.mine.is_empty() and after.mine.size()==1 and after.mine[0][1] and alive.mine.size()==1,"Precommit kill cancels; actual postcommit mine remains")
			var defused:=run_case(enc,-1.0,true);check(defused.mine.size()==1,"A real mine source was defused")
		elif model==&"rail":
			check(not before.rail and after.rail and alive.rail and after.fired[0][2],"Precommit Tender kill cancels; machine survives committed warning")
		else:
			check(not before.spawned.has(&"child0") and not before.spawned.has(&"child1"),"Pre-release Barge destruction cancels paid reserves")
			check(after.spawned.has(&"child0") and not after.spawned.has(&"child1"),"Committed first child remains; second cancels")
			check(alive.spawned.has(&"child0") and alive.spawned.has(&"child1"),"Both paid bay releases occur in actual runtime")
		count+=3
	print("V06 Colony roles actual cases=%d prices=%s failures=%d"%[count,prices,failures]);quit(int(failures>0))
