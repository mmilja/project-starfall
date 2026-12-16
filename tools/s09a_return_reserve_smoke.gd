extends SceneTree
const Reserve:=preload("res://combat/strategy/return_reserve.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Lab:=preload("res://rc/test_lab.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func fixture(grouped:bool,right:bool)->Dictionary:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var from:=Dynamic.add_packet(enc,"before","hive_assembly" if grouped else "patrol_pair","base",right);enc.waves.append(from)
	var later:=Dynamic.add_packet(enc,"after","hive_assembly" if grouped else "patrol_pair","heavy",right);enc.waves.append(later)
	var ids:Array=[&"after_leader",&"after_left",&"after_right"] if grouped else [&"after_flank"]
	# The later ordinary attack remains meaningful even if there is no
	# return. The protected group has its actual finite ingress and clock.
	if grouped:
		for actor in from.spawns:
			if actor.id==&"before_relief":actor.at_seconds=0.0
		for actor in later.spawns:
			if actor.id==&"after_relief":actor.at_seconds=0.0
	else:
		# Strengthened return is an actual heavier DEF, not a scalar during play.
		var returning:SpawnEvent=later.spawns.filter(func(a):return a.id==&"after_flank")[0]
		for def in enc.enemies:
			if def.id==returning.enemy_id:def.health+=2
	var receipts:Array[Dictionary]=[]
	var q:=0
	for wave in enc.waves:
		var price:=Reserve._branch(enc,wave,[])
		check(price.ok,"Fixture full physical source "+str(price.get("reason","")))
		if not price.ok:return {}
		var row:={"id":"return_fixture/"+String(wave.id),"variant":String(wave.id),"wave":wave.id,"kind":"packet","start_q":q,"debit_q":price.q,"end_q":q+price.q,"tags":[]}
		q+=price.q;row.make_read_only();receipts.append(row)
	receipts.make_read_only()
	var source_id:=&"before_left" if grouped else &"before_lead"
	return {"enc":enc,"receipts":receipts,"rules":[{"from_wave":from.id,"actor":source_id,"to_wave":later.id,"return_ids":ids}],"total":q,"grouped":grouped}

func run_case(f:Dictionary,cert:Dictionary,kill_source:bool)->Dictionary:
	var store:=Lab.fresh()
	var d:=Director.new(f.enc);d.bind_internal_budget(f.receipts,f.total,func():return true)
	check(d.validation_errors.is_empty(),"Fixture exact source budget")
	check(not d.install_return_reserve(cert,null),"Unverified store cannot activate return source")
	check(d.install_return_reserve(cert,store),"Actual reserved source installed")
	check(not d.install_return_reserve(cert,store),"Duplicate registry refused")
	d.reset()
	var threat:=Threat.new()
	var seen:={}
	var physical_exit:=false
	var returned_count:=0
	var actual_serial:=-1
	var source_id:StringName=f.rules[0].actor
	var target_ids:Array=f.rules[0].return_ids
	for tick in range(1,1801):
		if d.wave_index>=d._encounter.waves.size():break
		var time:=tick/60.0
		d.advance(time)
		for a in d.live_enemies.duplicate():
			var key:=StringName(str(d.wave_index)+"/"+String(a.spawn.id))
			if not seen.has(key):seen[key]=a.serial
			if a.spawn.id==source_id:
				actual_serial=a.serial
				if not kill_source:continue
			if a.spawn.id==&"before_leader" and f.grouped and time<2.1:continue
			if a.spawn.id in target_ids:
				if a.return_source_serial==actual_serial:returned_count+=1
				else:check(false,"Return did not bind actual escaping source serial")
			if d.can_damage(a) and not a.withdrawing() and a.position.y>=0.0 and a.position.x>=0.0 and a.position.x<=720.0:d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups()
		threat.advance(d.live_enemies,time,Vector2(70,864),Vector2(70,864))
		if f.grouped and not kill_source and d.wave_index==0 and time>=2.1 and time<2.95:
			d.resolve_clear()
			check(d.wave_index==0,"Physical retreat not skipped")
		else:d.resolve_clear()
	var events:=d.return_events()
	for e in events:
		if e.state in [&"escaped",&"retreated"]:physical_exit=e.source_serial==actual_serial
	check(d.budget.resolved_q==f.total and d.wave_index==2,"Paid budget identical through actual cleared branches")
	check(d.validation_errors.is_empty(),"No director errors")
	var returned:=events.filter(func(e):return e.state==&"returned")
	check(returned.size()==(0 if kill_source else target_ids.size()),"Actual finite returned roster, no extra")
	check(physical_exit!=kill_source,"Real exit/retreat only if source alive")
	check(events.any(func(e):return e.state==(&"unused" if kill_source else &"admitted")),"Paid branch resolved")
	if not kill_source:
		for e in returned:check(e.source_serial==actual_serial and e.return_serial!=actual_serial,"Actual new serial and original source")
		d.reset()
		check(d.return_events().is_empty(),"Reset clears return ledger")
	store.free()
	return {"seen":seen,"events":events,"returned":returned.size()}

func partial_two_returns()->void:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	for id in ["gate","before","after"]:enc.waves.append(Dynamic.add_packet(enc,id,"patrol_pair","base",false))
	for actor in enc.waves[2].spawns:
		if actor.id==&"after_relief":actor.at_seconds=.2
	var receipts:Array[Dictionary]=[]
	var total:=0
	for i in enc.waves.size():
		var w:WaveDefinition=enc.waves[i]
		var price:=Reserve._branch(enc,w,[])
		check(price.ok,"Later tranche actual source")
		if not price.ok:return
		var row:={"id":String(w.id),"variant":String(w.id),"wave":w.id,"kind":"gate" if i==0 else "packet","start_q":total,"end_q":total+price.q,"debit_q":price.q,"tags":[]}
		total+=price.q;row.make_read_only();receipts.append(row)
	receipts.make_read_only()
	var rules:Array=[{"from_wave":&"before","actor":&"before_lead","to_wave":&"after","return_ids":[&"after_lead"]},{"from_wave":&"before","actor":&"before_flank","to_wave":&"after","return_ids":[&"after_flank"]}]
	var cert:=Reserve.compile(enc,receipts,rules)
	check(cert.ok,"All four partial escape branches: "+str(cert.get("reason","")))
	if not cert.ok:return
	check(cert.bounds[&"after"].branches.size()==4 and cert.bounds[&"after"].paid>=cert.bounds[&"after"].maximum,"Both partial groups priced independently")
	var store:=Lab.fresh()
	var d:=Director.new(enc);d.bind_internal_budget(receipts,total,func():return true)
	check(d.install_return_reserve(cert,store),"Actual two-escape source installed")
	d.reset()
	var source_serial:=-1
	for tick in range(1,2401):
		if d.wave_index>=enc.waves.size():break
		d.advance(tick/60.0)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==&"before_flank":
				source_serial=a.serial
				continue
			if a.spawn.id==&"after_lead":check(false,"Killed source must not return")
			if a.spawn.id==&"after_flank":check(a.return_source_serial==source_serial,"Only physically escaped source returns")
			if d.can_damage(a) and a.position.y>=0.0:d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups();d.resolve_clear()
	var records:=d.return_events().filter(func(e):return e.state==&"returned")
	check(records.size()==1 and records[0].source_serial==source_serial and d.budget.resolved_q==total,"Partial actual returns debit maximum once")
	store.free()

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var actual:=0
	for grouped in [false,true]:
		for right in [false,true]:
			var f:=fixture(grouped,right)
			if f.is_empty():continue
			var cert:=Reserve.compile(f.enc,f.receipts,f.rules)
			check(cert.ok,"Finite source return proof "+str(grouped)+"/"+str(right)+": "+str(cert.get("reason","")))
			if not cert.ok:continue
			check(cert.bounds[&"after"].branches.size()==2 and cert.bounds[&"after"].maximum>cert.bounds[&"after"].branches[0].q,"Paid complete present/absent branch with meaningful extra pressure")
			check(not Reserve.recovery_compatible(f.enc,cert,[[&"old_token",1,f.rules[0].return_ids[0]]]),"Conditional return cannot steal named recovery opportunity")
			check(Reserve.recovery_compatible(f.enc,cert,[[&"old_token",0,f.rules[0].actor]]),"Original genuine source opportunity remains independent")
			var escaped:=run_case(f,cert,false)
			var killed:=run_case(f,cert,true)
			check(escaped.returned>0 and killed.returned==0,"Choice changes real later group")
			var duplicate:Array=f.rules.duplicate(true);duplicate.append(duplicate[0].duplicate(true))
			check(not Reserve.compile(f.enc,f.receipts,duplicate).ok,"Duplicate source reservation rejected")
			var under:Array=f.receipts.duplicate(true);under[1].debit_q=cert.bounds[&"after"].maximum-1;under[1].end_q=under[1].start_q+under[1].debit_q
			check(not Reserve.compile(f.enc,under,f.rules).ok,"Unpaid later pressure rejected")
			var gate:Array=f.receipts.duplicate(true);gate[1].kind="gate"
			check(not Reserve.compile(f.enc,gate,f.rules).ok,"No crossing into gate")
			actual+=2
	partial_two_returns()
	var stale:=fixture(false,false)
	var cert:=Reserve.compile(stale.enc,stale.receipts,stale.rules)
	var lab:=Lab.fresh()
	var changed:=Director.new(stale.enc)
	changed.bind_internal_budget(stale.receipts,stale.total,func():return true)
	check(changed.install_return_reserve(cert,lab),"Exact source admitted before mutation")
	var actor:SpawnEvent=stale.enc.waves[0].spawns[0]
	actor.attack_at_seconds+=.1
	changed.reset();changed.advance(1.0/60.0)
	check(not changed.validation_errors.is_empty(),"Changed actual return source refused on attach")
	lab.free()
	print("S09a actual return cases=%d partial=1 failures=%d"%[actual,failures])
	quit(0 if failures==0 else 1)
