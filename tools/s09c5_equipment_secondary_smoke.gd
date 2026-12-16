extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	Dynamic._rook(enc,wave,"demo","base",0.0,right)
	enc.waves.append(wave)
	return enc
func drive(result:Dictionary,module:StringName,right:bool,hit_player:bool)->void:
	var d:=Director.new(result.encounter);var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var started:Array=[];var witnessed:Array=[];var bolts:Array=[]
	scene.equipment_demonstration_secondary_started.connect(func(v):started.append(v))
	scene.equipment_demonstration_secondary_witnessed.connect(func(v):witnessed.append(v))
	scene.hostile_bolt_committed.connect(func(b):bolts.append(b))
	d.reset()
	var safe:=Vector2(72 if right else 648,864);var ship:=safe
	scene._previous_ship_position=ship
	var blocked:=false;var killed:=false;var serial:=-1;var prearm_checked:=false
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			serial=a.serial
			if not blocked and a.position.y>50 and d.field_shield_active(a):
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Actual early shield contact blocked")
				blocked=true
			if blocked and not killed and d.can_damage(a):
				check(witnessed.size()==1,"Shield through actual arming/return signature")
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if not scene._demo_secondaries.is_empty():
			var demo=scene._demo_secondaries[0]
			var age:float=now-demo.source.committed_at
			check(not scene._manifest_safe_boundary(),"Actual secondary blocks manifest boundary")
			if hit_player:
				if module==Demo.SWEEP:ship=Vector2(demo.source.launch_anchor.x,864)
				elif age<.55:
					ship=Vector2(demo.source.launch_anchor.x,864)
					if age>.31:
						check(scene.run.primary_tier==3,"Body already on line at arming does not trigger")
						prearm_checked=true
				elif age<.75:ship=safe
				else:ship=Vector2(demo.source.launch_anchor.x,864)
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if killed and scene._manifest_safe_boundary():break
	check(blocked and killed and started.size()==1 and witnessed.size()==1 and bolts.is_empty(),"Real finite completed signature without generic bolts")
	if started.size()==1 and witnessed.size()==1:
		var demo=started[0]
		check(demo==witnessed[0] and demo.source.instance_serial==serial and demo.source.authored_id==&"demo","Actual source identity")
		check(scene.run.primary_tier==(2 if hit_player else 3),"Actual swept hit or dodge Core settlement")
		if module==Demo.SWEEP:
			check(demo.next==demo.route.size() and demo.position.is_equal_approx(demo.source.launch_anchor) and absf(demo.traveled-Demo.disc_length())<.01,"Actual stock outward and full wider return")
		else:
			check(absf(demo.anchor.a.distance_to(demo.anchor.b)-152.0)<.001 and absf(demo.anchor.arms_at-demo.source.committed_at-.3)<.001 and absf(demo.anchor.expires_at-demo.anchor.arms_at-2.1)<.001,"Actual stock finite arming and geometry")
			if hit_player:check(prearm_checked,"Actual arming occupancy branch")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		for module in [Demo.ANCHOR,Demo.SWEEP]:
			var enc:=fixture(right)
			var result:=Variants.equipment_demo(enc,&"intro",&"demo",module,4096)
			check(result.ok,"Paid actual secondary "+str(result.get("reason","")))
			if not result.ok:continue
			check(not Variants.equipment_demo(enc,&"intro",&"demo",module,result.debit_q-1).ok,"Unpaid secondary rejected")
			for hit in [false,true]:drive(result,module,right,hit);cases+=1
	print("S09c5 actual anchor and disc cases=%d failures=%d"%[cases,failures])
	quit(failures)
