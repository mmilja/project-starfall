extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Moved:=preload("res://combat/core_sector_rewards.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Field:=preload("res://combat/combat_field.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(reference:Dictionary)->CombatEncounter:
	var stock:CombatEncounter=reference.encounter
	var enc:=stock.duplicate(false) as CombatEncounter
	enc.requires_terminal=false;enc.enemies=stock.enemies.duplicate();enc.routes=stock.routes.duplicate();enc.clear_conditions=stock.clear_conditions.duplicate()
	enc.waves=[]
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	Dynamic._rook(enc,wave,"demo","base",0.0,false)
	enc.waves.append(wave)
	for w in stock.waves:
		if w.id in [&"p00_approach",&"p04_relay_gantry"]:enc.waves.append(w)
	return enc
func drive(base:CombatEncounter,result:Dictionary,module:StringName,witness:bool,collect:bool,store:Node,reference:Dictionary)->void:
	var profile_before:=Pacing.signature(store.profile)
	var d:=Director.new(result.encounter);d.physical_equipment_recovery=true
	var bind:=Moved.bind("dead_colony",result.encounter,[])
	check(bind.ok,"Original migrated Colony carriers retained")
	d.core_sector_rewards=bind.rows
	check(not d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,store),"No unverified compiled source admitted")
	check(d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,store,reference),"Exact compiled Colony source and private lab gate")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d);range_tool.physical_drop_origins=true
	if witness:scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	scene.equipment_demonstration_secondary_started.connect(func(v):check(not d.observe_equipment_secondary_witness(v,scene._demo_secondaries),"Premature signature cannot mint proof"))
	d.reset()
	var source_serial:=-1;var carrier_serial:=-1;var carrier_death:=Vector2.INF
	var carrier_id:=&"p00_second_rook" if module==Demo.SWEEP else &"p04_gantry_tail"
	var safe:=Vector2(648,864);scene._previous_ship_position=safe
	for tick in range(1,7201):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==&"demo":source_serial=a.serial
			if a.spawn.id==carrier_id:carrier_serial=a.serial
			if Field.CLASSIC.has_point(a.position) and d.can_damage(a):
				if a.spawn.id==carrier_id:
					carrier_death=a.position
					check(not d._equipment_recovery_allowed(module,carrier_id,a.serial),"No live carrier consumption")
				d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups();d.resolve_controllers()
		scene._threats.advance(d.live_enemies,now,safe,safe)
		scene._advance_bolts(1.0/60.0,Field.CLASSIC,safe)
		scene.run.settle_core_contacts()
		d.resolve_clear()
		var collector:=safe
		for cap in range_tool._capsules:
			if cap.id==module:
				collector.x=clampf(cap.position.x,72.0,648.0) if collect else (648.0 if cap.position.x<360.0 else 72.0)
		range_tool._advance_capsules(1.0/60.0,Field.CLASSIC,collector,collector)
		if d.wave_index>=d._encounter.waves.size() and range_tool._capsules.is_empty():break
	var events:=d.equipment_demo_events()
	var proof:=events.filter(func(e):return e.kind==&"committed")
	var recovered:=events.filter(func(e):return e.kind==&"recovered")
	var spawned:=range_tool.capsule_trace.filter(func(e):return e.id==module and e.outcome=="spawned")
	check(carrier_serial>=0 and source_serial>=0 and carrier_serial!=source_serial and carrier_death.is_finite(),"Actual later Colony carrier death")
	check(proof.size()==(1 if witness else 0) and recovered.size()==(1 if witness else 0),"Actual arming/return proof gates later recovery")
	check(spawned.size()==(1 if witness else 0),"Genuine physical capsule only after witness")
	if witness and spawned.size()==1:check(spawned[0].position==carrier_death and recovered[0].serial==carrier_serial and recovered[0].demonstration_serial==source_serial,"Real exact capsule origin and two serial provenance")
	check(scene.run.pending_unlocks.has(module)==(witness and collect),"Actual collected vs missed/pending, no auto grant")
	check(Pacing.signature(store.profile)==profile_before,"No profile bank in Lab")
	d.reset();scene.run.reset(3)
	check(d.equipment_demo_events().is_empty() and scene.run.pending_unlocks.is_empty(),"Retry resets actual evidence")
	scene.free()
func _run()->void:
	var actual:=0
	var store:=Lab.fresh()
	check(store!=null,"Private Lab store")
	if store==null:quit(1);return
	var source:=Dynamic.compile("dead_colony","0000000000000219","r19_colony")
	check(source.ok,"Exact source manifest")
	if not source.ok:store.free();quit(1);return
	for module in [Demo.ANCHOR,Demo.SWEEP]:
		var base:=fixture(source)
		var result:=Variants.equipment_demo(base,&"intro",&"demo",module,4096)
		check(result.ok,"Exact actual Colony carrier and legal earlier source "+str(result.get("reason","")))
		if not result.ok:continue
		for mode in [[true,true],[true,false],[false,true]]:
			drive(base,result,module,mode[0],mode[1],store,source);actual+=1
	store.free()
	print("S09c5 actual secondary recovery cases=%d failures=%d"%[actual,failures])
	quit(failures)
