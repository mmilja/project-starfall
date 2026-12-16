extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Field:=preload("res://combat/combat_field.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(right:bool,module:StringName)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	Dynamic._rook(enc,wave,"demo","base",0.0,right)
	if module==Demo.INTERCEPT:Dynamic._rook(enc,wave,"later","base",6.0,right)
	enc.waves.append(wave)
	return enc
func drive(result:Dictionary,module:StringName,right:bool,action:bool)->void:
	var d:=Director.new(result.encounter);var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var commits:Array=[];var actual:Array=[];var cone:Array=[];var fired:Array=[]
	scene.equipment_demonstration_committed.connect(func(m,s,i,bs):commits.append([m,s,i,bs]))
	scene.hostile_bolt_committed.connect(func(b):actual.append(b))
	scene.equipment_demonstration_intercepted.connect(func(s,i,removed):cone.append([s,i,removed]))
	scene._cannon.fired.connect(func():fired.append(scene.run.elapsed_time))
	d.reset()
	var safe:=Vector2(72 if right else 648,864);var ship:=safe
	scene._previous_ship_position=ship
	var blocked:=false;var killed:=false;var serial:=-1;var turned:=false
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id!=&"demo":
				if Field.CLASSIC.has_point(a.position) and d.can_damage(a):d.damage(a,a.health)
				continue
			serial=a.serial
			if module==Demo.INTERCEPT and action and not killed:
				ship=Vector2(clampf(a.position.x,72.0,648.0),864)
				Input.action_press(scene._cannon.fire_action)
				scene._cannon.advance(1.0/60,Transform2D(0.0,ship),Field.CLASSIC,func(from,to):return range_tool.hit_target(from,to,1,null,true),3)
				Input.action_release(scene._cannon.fire_action)
			if not blocked and a.position.y>50 and d.field_shield_active(a):
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Physical shield before real commitment")
				blocked=true
			if blocked and not killed and d.can_damage(a):
				check((cone.size()==Demo.count(module) if module==Demo.INTERCEPT else commits.size()==1),"Shield through finite actual signature")
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if module==Demo.RACK and not actual.is_empty():
			if action:ship=Vector2(actual[0].threat_source.launch_anchor.x+(-80 if right else 80),864)
			turned=turned or absf(actual[0].velocity.x)>1.0
			check(absf(Vector2.DOWN.angle_to(actual[0].velocity.normalized()))<=Demo.RACK_HALF_ANGLE+.001,"Actual guided arcade path remains within read and priced cone")
		scene._advance_bolts(1.0/60.0,Field.CLASSIC,ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if killed and scene._manifest_safe_boundary():break
	check(blocked and killed,"Actual finite protected source then opening")
	if module==Demo.RACK:
		check(actual.size()==1 and commits.size()==1 and turned and actual[0].threat_source.instance_serial==serial,"Single actual guided projectile and physical source")
		check(scene.run.primary_tier==(2 if action else 3),"Real guided contact or safe dodge")
	else:
		var removed:=0
		for row in cone:
			check(row[0].authored_id==&"demo" and row[0].instance_serial==serial and row[2].size()<=4,"Exact bounded real defensive cone")
			for shot in row[2]:
				check(shot not in scene._cannon.pulses and Demo.in_intercept(row[0].launch_anchor,shot.position),"Actual player object removed from cone")
				removed+=1
		check(cone.size()==2 and actual.is_empty() and (removed>0 and not fired.is_empty() if action else removed==0),"Actual player fired objects removed, no fabricated firing or generic hostile shot")
		check(scene.run.primary_tier==3,"Defensive demonstration creates no artificial contact")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		for module in [Demo.RACK,Demo.INTERCEPT]:
			var enc:=fixture(right,module)
			var result:=Variants.equipment_demo(enc,&"intro",&"demo",module,4096)
			check(result.ok,"Paid actual source "+str(result.get("reason","")))
			if not result.ok:continue
			check(not Variants.equipment_demo(enc,&"intro",&"demo",module,result.debit_q-1).ok,"Unpaid source rejected")
			for action in [false,true]:drive(result,module,right,action);cases+=1
	print("S09c7 actual rack and interceptor cases=%d failures=%d"%[cases,failures])
	quit(failures)
