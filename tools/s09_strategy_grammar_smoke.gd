extends SceneTree
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Bullet:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Recovery:=preload("res://combat/pressure/rc2_integrated_recovery.gd")
const Orbital:=preload("res://combat/orbital_recovery_pilot.gd")
const ExpertOrbital:=preload("res://combat/expert_orbital_recovery.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func base_for(seed:Dictionary)->Dictionary:
	var s:="%016x"%seed.enemy
	match seed.director:
		Seed.NORMAL:return Dynamic.compile("orbital_defense",s,Dynamic.NormalRecipes.orbital_defense)
		Seed.EXPERT:return Dynamic.compile("orbital_defense",s,"r38_expert")
		Seed.BULLET_CAMPAIGN:return Bullet.compile("orbital_defense",s,false,false)
		Seed.EXPERT_BULLET_CAMPAIGN:return Bullet.compile("orbital_defense",s,true,true)
	return {}

func drive_actual(candidate:Dictionary)->Dictionary:
	var source:Dictionary=candidate.base
	var dynamic:Dictionary=source.base if source.has("mode") else source
	var lab:=Lab.fresh()
	check(lab!=null,"Real nonbanking Lab store")
	if lab==null:return {}
	var d:=Director.new(dynamic.base.encounter)
	var safe:=func():return true
	var base_ok:=d.install_expert_orbital_budget(dynamic.base,safe) if dynamic.recipe=="r38_expert" else d.install_orbital_budget(dynamic.base,safe)
	check(base_ok,"Install authentic Orbital origin")
	if not base_ok:lab.free();return {}
	check(d.install_private_rc2(dynamic,safe,lab),"Install verified actual base")
	if source.has("mode"):check(d.install_bullet_campaign_lab(source,safe,lab),"Install actual matched Bullet source")
	check(not d.install_strategy_grammar(candidate,null,func():return false),"Unverified store cannot activate strategy")
	var installed:=d.install_strategy_grammar(candidate,lab,func():return false)
	check(installed,"Runtime accepts verified actual candidate")
	if not installed:lab.free();return {}
	check(not d.install_strategy_grammar(candidate,lab,func():return false),"Duplicate strategy install refused")
	d.reset()
	var threat:=Threat.new()
	var observed:={}
	var deaths:Array=[]
	d.volatile_discharged.connect(func(record):deaths.append(record))
	var kills:=0
	for tick in range(1,18001):
		if d.wave_index>=d._encounter.waves.size()-1:break
		var time:=tick/60.0
		d.advance(time)
		var w:WaveDefinition=d._encounter.waves[d.wave_index]
		var strategic:bool=candidate.rules.has(w.id)
		for a in d.live_enemies.duplicate():
			if a.route.get("variant_id")!=null:observed[w.id]=a.route.variant_id
			if strategic and time-d._wave_started_at<4.2:continue
			if d.can_damage(a) and a.position.y>=0.0:
				d.damage(a,a.health);kills+=1
		d.resolve_specials();d.resolve_controllers();d.resolve_belt();d.resolve_groups()
		threat.advance(d.live_enemies,time,Vector2(70,864),Vector2(70,864))
		d.resolve_clear()
	check(d.validation_errors.is_empty(),"No actual director errors")
	check(d.wave_index==d._encounter.waves.size()-1 and d.budget.resolved_q==candidate.total_q,"Actual ordered gates and preboss debit")
	var orders:=d.commander_events()
	var support:=d.support_plan_events()
	var resolved:=d.budget.resolved_q
	for c in d.volatile_discharged.get_connections():d.volatile_discharged.disconnect(c.callable)
	lab.free()
	return {"seen":observed,"orders":orders,"support":support,"deaths":deaths,"kills":kills,"resolved":resolved}

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var actual:=0
	for mode in [Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]:
		var seed:=Seed.derive("00000000000000000000000000000219",mode)
		var base:=base_for(seed)
		check(base.get("ok",false),"Actual source "+str(mode))
		if not base.get("ok",false):continue
		var rules:={&"r18_dive_screen":{"kind":&"evasive","early":false},&"r18_relay_patrol":{"kind":&"support_control","early":false}}
		if mode in [Seed.NORMAL,Seed.EXPERT]:
			rules[&"r18_patrol_relief"]={"kind":&"commander_sync" if mode==Seed.NORMAL else &"commander_alternate","early":false}
		if mode==Seed.NORMAL:rules[&"r18_protected_flank"]={"kind":&"volatile_target","early":false}
		var compiled:=Grammar.compile(base,seed,rules)
		check(compiled.ok,"Actual strategic pool and gate manifest "+str(mode)+": "+str(compiled.get("reason","")))
		if not compiled.ok:continue
		check(Grammar.verify(compiled),"Exact reconstructed source manifest")
		var forged:Dictionary=compiled.duplicate();forged.total_q-=1;forged.make_read_only()
		check(not Grammar.verify(forged),"Forged source debit refused")
		if mode==Seed.NORMAL:
			check(not Grammar.compile(base,seed,{&"relay_formation":{"kind":&"evasive","early":false}}).ok,"Actual fixed gate cannot become a strategic packet")
			var other:=Seed.derive("00000000000000000000000000000220",mode)
			check(not Grammar.compile(base,other,rules).ok,"Wrong seed cannot reuse source")
			var alternate:=Grammar.compile(base_for(other),other,rules)
			check(alternate.ok and alternate.total_q==compiled.total_q and alternate.gates==compiled.gates,"Source pools preserve exact gate debit across seeds")
		for i in base.encounter.waves.size():
			var w:WaveDefinition=base.encounter.waves[i]
			for a in w.spawns:
				check(compiled.encounter.waves[i].spawns.any(func(b):return a.id==b.id and a.reward_id==b.reward_id),"Original actual actor/reward identity preserved")
		var root:Dictionary=base.base if base.has("mode") else base
		var pilot=ExpertOrbital.new(root.base,seed.loot) if root.recipe=="r38_expert" else Orbital.new(seed.loot)
		var old:=Recovery.from_source(root,pilot,null,seed.loot,30 if root.recipe=="r38_expert" else 20,true)
		check(old!=null,"Actual existing recovery opportunity source")
		var moved:=Recovery.rebase_strategy(old,compiled)
		check(moved!=null and moved._slots.size()==old._slots.size() and moved._drop._attempt_seed==old._drop._attempt_seed,"Stable source tokens and loot seed")
		var run:=drive_actual(compiled)
		check(run.get("seen",{}).has(&"r18_dive_screen"),"Selected actual evasive actor observed")
		check(run.get("support",[]).any(func(e):return e.get("source_kind")==&"protect" or e.get("effect")==&"protect"),"Actual existing support plan observed")
		if mode==Seed.NORMAL:check(run.get("deaths",[]).size()==1,"Actual unique volatile source discharge")
		if mode in [Seed.NORMAL,Seed.EXPERT]:
			check(run.get("orders",[]).any(func(e):return e.state==&"committed"),"Actual commander order committed")
		actual+=1
		print("S09 mode ",mode," q ",compiled.total_q," gates ",compiled.gates," observed ",run.get("seen",{}))
	var actual_scenes:=0
	for mode in Lab.DISPLAY_MODES:
		var store:=Lab.fresh()
		var before:=Pacing.signature(store.profile)
		var scene:=Lab.mount_current(store,mode,"orbital_defense",8 if "Expert" in mode else 3,Fit.current_draft(store))
		check(scene!=null,"Actual current mode entry "+mode)
		if scene==null:store.free();continue
		check(scene.configure_private_strategy_lab({&"r18_dive_screen":{"kind":&"evasive","early":false}}),"Explicit real Lab strategy entry "+mode)
		root.add_child(scene)
		scene.set_physics_process(false)
		await process_frame
		var candidate:Dictionary=scene.private_strategy_manifest()
		check(candidate.get("ok",false) and scene._waves.budget!=null and scene._waves.budget._receipts==candidate.get("receipts",[]) and scene._manifest_recovery!=null,"Actual Sortie source and migrated recovery "+mode)
		check(Pacing.signature(store.profile)==before and scene.is_private_lab(),"No-banking actual scene unchanged "+mode)
		if candidate.get("ok",false):actual_scenes+=1
		for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
		scene.queue_free();await process_frame
		store.free()
	print("S09 actual mode sources=%d scenes=%d failures=%d"%[actual,actual_scenes,failures])
	quit(0 if failures==0 else 1)
