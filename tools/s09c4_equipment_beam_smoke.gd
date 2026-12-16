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
func drive(result:Dictionary,right:bool,mode:String)->void:
	var d:=Director.new(result.encounter);var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var started:Array=[];var completed:Array=[];var bolts:Array=[]
	scene.equipment_demonstration_beam_started.connect(func(b):started.append(b))
	scene.equipment_demonstration_beam_completed.connect(func(b):completed.append(b))
	scene.hostile_bolt_committed.connect(func(b):bolts.append(b))
	d.reset()
	var safe:=Vector2(72 if right else 648,864);var ship:=safe
	scene._previous_ship_position=ship
	var blocked:=false;var killed:=false;var serial:=-1
	var max_grip:=0.0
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
				check(completed.size()==1,"Shield through complete finite beam")
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if not started.is_empty() and completed.is_empty():
			var beam=started[0]
			var age:float=now-beam.source.committed_at
			var in_ray:=mode=="hold" or (mode=="break" and (age<.2 or age>.98))
			ship=Vector2(beam.source.launch_anchor.x,864) if in_ray else safe
			check(not scene._manifest_safe_boundary(),"Actual beam blocks safe manifest boundary")
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if not started.is_empty():max_grip=maxf(max_grip,started[0].grip)
		if killed and scene._manifest_safe_boundary():break
	check(blocked and killed and started.size()==1 and completed.size()==1 and bolts.is_empty(),"Real finite complete beam, not a projectile or unowned rectangle")
	if started.size()==1 and completed.size()==1:
		var beam=started[0]
		check(beam==completed[0] and beam.source.instance_serial==serial and beam.source.authored_id==&"demo" and is_equal_approx(beam.age,Demo.BEAM_DURATION),"Actual source serial and duration retained")
		check(scene.run.primary_tier==(2 if mode=="hold" else 3),"Actual hold loses one tier; dodge or breaking grip loses none")
		if mode=="break":check(beam.breaks>0 and max_grip>0.0 and max_grip<Demo.BEAM_RAMP,"Actual interrupted contact resets ramp")
		if mode=="hold":check(beam.spent and max_grip>=Demo.BEAM_RAMP-.001,"Actual sustained contact reaches ramp once")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		var enc:=fixture(right)
		var result:=Variants.equipment_demo(enc,&"intro",&"demo",Demo.THREADBEAM,4096)
		check(result.ok,"Paid actual beam "+str(result.get("reason","")))
		if not result.ok:continue
		check(not Variants.equipment_demo(enc,&"intro",&"demo",Demo.THREADBEAM,result.debit_q-1).ok,"Unpaid beam refused")
		for mode in ["hold","dodge","break"]:drive(result,right,mode);cases+=1
	print("S09c4 actual sustained beam cases=%d failures=%d"%[cases,failures])
	quit(failures)
