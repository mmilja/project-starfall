extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Field:=preload("res://combat/combat_field.gd")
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
	var pods:Array=[];var fired:Array=[];var commits:Array=[];var actual:Array=[]
	scene.equipment_demonstration_pod_started.connect(func(p):pods.append(p))
	scene.equipment_demonstration_pod_fired.connect(func(p,bs):fired.append([p,bs]))
	scene.equipment_demonstration_committed.connect(func(m,s,i,bs):commits.append([m,s,i,bs]))
	scene.hostile_bolt_committed.connect(func(b):actual.append(b))
	d.reset()
	var safe:=Vector2(72 if right else 648,864);var ship:=safe
	scene._previous_ship_position=ship
	var blocked:=false;var killed:=false;var serial:=-1;var marked:=false
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			serial=a.serial
			if not blocked and a.position.y>50 and d.field_shield_active(a):
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Physical shield before real commitment")
				blocked=true
			if blocked and not killed and d.can_damage(a):
				check((fired.size()==1 if module==Demo.RELAY else commits.size()==2),"Shield through complete physical signature")
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if module==Demo.RELAY and not scene._demo_pods.is_empty():check(not scene._manifest_safe_boundary(),"Actual pending pod blocks safe boundary")
		if hit_player:
			if module==Demo.RELAY and not pods.is_empty():ship=Vector2(pods[0].position.x,864)
			elif module==Demo.DART and not actual.is_empty():ship=Vector2(actual[0].threat_source.launch_anchor.x,864)
		scene._advance_bolts(1.0/60.0,Field.CLASSIC,ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if scene._demo_mark_serial>=0 and not marked:
			marked=true;check(scene.run.primary_tier==3,"Actual mark is not itself tier damage")
		if killed and scene._manifest_safe_boundary():break
	check(blocked and killed and scene.run.primary_tier==(2 if hit_player else 3),"Actual signature and matching contact/dodge outcome")
	if module==Demo.RELAY:
		check(pods.size()==1 and fired.size()==1 and actual.size()==3 and commits.is_empty(),"Visible deployed pod then three real rays, no initial proof")
		if fired.size()==1 and actual.size()==3:
			var p:Dictionary=fired[0][0];check(p==pods[0] and p.source.instance_serial==serial and p.position.is_equal_approx(p.source.launch_anchor+Vector2.DOWN*44.0),"Actual pod physical origin and source")
			for i in 3:
				var b=actual[i]
				check(b==fired[0][1][i] and b.threat_source.kind==Threat.Kind.POD_MUZZLE and b.threat_source.instance_serial==serial and b.threat_source.launch_anchor==p.position and b.velocity.is_equal_approx(Demo.pod_rays()[i]) and absf(b.threat_source.committed_at-p.source.committed_at-.55)<.035,"Real three pod pulses and delayed provenance")
	else:
		check(commits.size()==2 and actual.size()==2 and actual[0].demonstration_effect==&"mark" and actual[1].demonstration_effect==&"followup" and marked==hit_player,"Actual dart then followup from distinct commitments")
		if actual.size()==2:check(actual[0].threat_source.instance_serial==serial and actual[1].threat_source.instance_serial==serial and actual[1].radius==(8.0 if hit_player else 5.0),"Actual same-source mark enhances follow-up radius only when marked")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		for module in [Demo.RELAY,Demo.DART]:
			var enc:=fixture(right)
			var result:=Variants.equipment_demo(enc,&"intro",&"demo",module,4096)
			check(result.ok,"Paid actual source "+str(result.get("reason","")))
			if not result.ok:continue
			check(not Variants.equipment_demo(enc,&"intro",&"demo",module,result.debit_q-1).ok,"Unpaid source rejected")
			for hit in [false,true]:drive(result,module,right,hit);cases+=1
	print("S09c6 actual pod and dart cases=%d failures=%d"%[cases,failures])
	quit(failures)
