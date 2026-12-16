extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(right:bool,module:StringName)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	if module==Demo.FLARE:Dynamic._rook(enc,wave,"demo","base",0.0,right)
	else:
		var def:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"bastion")[0]
		enc.enemies.append(def)
		var x:=536.0 if right else 184.0
		var route:=FlightRoute.new();route.id=&"demo_path";route.points=PackedVector2Array([Vector2(x,-50),Vector2(x,250),Vector2(x,250),Vector2(x,250),Vector2(x,-50)]);route.travel_seconds=6.0;route.exits_on_completion=true
		enc.routes.append(route)
		var actor:=SpawnEvent.new();actor.id=&"demo";actor.enemy_id=def.id;actor.route_id=route.id;actor.attack_at_seconds=2.65;actor.attack_interval_seconds=4.5;actor.core_open_seconds=2.8
		wave.spawns.append(actor)
	enc.waves.append(wave)
	return enc
func drive(result:Dictionary,module:StringName,right:bool,hit_player:bool)->void:
	var d:=Director.new(result.encounter)
	check(d.validation_errors.is_empty(),"Actual variant catalog")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var actual:Array=[]
	var commits:Array=[]
	var splits:Array=[]
	scene.hostile_bolt_committed.connect(func(b):actual.append(b))
	scene.equipment_demonstration_committed.connect(func(m,source,index,bolts):commits.append([m,source,index,bolts]))
	scene.equipment_demonstration_split_completed.connect(func(source,parent,children):splits.append([source,parent,children]))
	d.reset()
	var blocked:=false;var killed:=false;var source_serial:=-1;var positioned:=false
	var ship:=Vector2(72 if right else 648,864);scene._previous_ship_position=ship
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			source_serial=a.serial
			if not blocked and a.position.y>50 and d.field_shield_active(a):
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Actual shield before completed signature")
				blocked=true
			if blocked and not killed and d.can_damage(a):
				if module==Demo.FLARE:check(splits.size()==1,"Shield through physical split, not merely parent launch")
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		var ready:=actual.size()>=3 if module==Demo.FLARE else not actual.is_empty()
		if hit_player and not positioned and ready:
			var b=actual[1 if module==Demo.FLARE else 0]
			ship=Vector2(b.position.x+b.velocity.x*(864.0-b.position.y)/b.velocity.y,864)
			check(ship.x>=72 and ship.x<=648,"Actual target line within Classic")
			positioned=true
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if killed and scene._bolts.is_empty():break
	check(blocked and killed and scene.run.primary_tier==(2 if hit_player else 3),"Real protection, exposure, flight and contact/dodge tier result")
	if module==Demo.FLARE:
		check(actual.size()==3 and commits.is_empty() and splits.size()==1,"Actual parent and two split children; no initial proof")
		if actual.size()==3 and splits.size()==1:
			var parent=actual[0];var entry:Array=splits[0];var child_dirs:=Demo.split_velocities(parent.velocity)
			check(entry[1]==parent.serial and parent.threat_source.instance_serial==source_serial,"Committed real parent serial")
			for i in [0,1]:
				var child=actual[i+1]
				check(child==entry[2][i] and child.threat_source.kind==Threat.Kind.PROJECTILE_SPLIT and child.threat_source.instance_serial==source_serial and child.threat_source.launch_anchor.distance_to(parent.threat_source.launch_anchor+Vector2.DOWN*224.0)<.01 and child.velocity.is_equal_approx(child_dirs[i]),"Actual split at stock distance and angle")
	else:
		check(actual.size()==1 and commits.size()==1 and splits.is_empty(),"One actual heavy signature")
		if actual.size()==1:check(actual[0].radius==Demo.HEAVY_RADIUS and not actual[0].shieldable and actual[0].threat_source.instance_serial==source_serial,"Real heavy Bastion pulse")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		for module in [Demo.FLARE,Demo.WARDEN]:
			var enc:=fixture(right,module)
			var result:=Variants.equipment_demo(enc,&"intro",&"demo",module,4096)
			check(result.ok,"Actual finite source "+str(module)+": "+str(result.get("reason","")))
			if not result.ok:continue
			check(not Variants.equipment_demo(enc,&"intro",&"demo",module,result.debit_q-1).ok,"Unpaid source refused")
			for hit in [false,true]:drive(result,module,right,hit);cases+=1
	print("S09c3 actual split and heavy signatures cases=%d failures=%d"%[cases,failures])
	quit(failures)
