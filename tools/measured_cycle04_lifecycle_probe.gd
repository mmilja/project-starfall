extends "l22_sector_entry_matrix.gd"
## Optional actual route-prefix witness for persistence, retreat, finite reserve
## and attack/re-engagement opportunities. No injected actor, damage or rank.
const COHORTS:=[
	{"mode":"Normal","route":"the_hive","root":1801,"primary":"pulse_cannon","style":"n04_priority"},
	{"mode":"Normal","route":"the_hive","root":1801,"primary":"pulse_cannon","style":"careful"},
	{"mode":"Bullet Hell","route":"event_horizon","root":1802,"primary":"pulse_cannon","style":"n04_priority"},
	{"mode":"Expert","route":"final_armada","root":1803,"primary":"pulse_cannon","style":"n04_priority"},
]
func point(p:Vector2)->Array:return [p.x,p.y]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];var index:=NormalSession.CHAIN.find(c.route)
	var rank:int=(Carry.EXPERT_BASE if c.mode=="Expert" else Carry.NORMAL_BASE)[index]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Lifecycle route certificate unavailable: "+str(cert.get("failures",{})));quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var reserve:Dictionary=manifest.get("return_certificate",{})
	var actors:={};var keys:={};var errors:Array[String]=[];var launches:Array[Dictionary]=[];var convoys:Array[Dictionary]=[];var children:Array[Dictionary]=[];var clears:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var repeats:Array[Dictionary]=[];var returns:Array[Dictionary]=[];var open_returns:={};var events:Array[Dictionary]=[]
	var entered:=func(w:int,a):
		var wave:String=String(d._encounter.waves[w].id);var key:="%s/%s"%[wave,a.spawn.id]
		if actors.has(a.serial) or keys.has(key):errors.append("Duplicate actor: "+key);return
		var policy:=CyclicPolicy.completion(d._encounter.waves[w],a.spawn,a.required or not d.sector_recovery(a.spawn.id).is_empty())
		var route:FlightRoute=a.admitted_route
		var lower_entry:bool=route.points[0].y>=scene.field_rect.position.y+preload("res://combat/combat_field.gd").SHIP_Y_OFFSET-180.0
		var lower_sweep:bool=a.definition.behavior in [Model.Behavior.NEEDLE,Model.Behavior.WRAITH] and lower_entry
		actors[a.serial]={"serial":a.serial,"wave":wave,"id":String(a.spawn.id),"model":String(a.definition.model_key()),"policy":int(policy),"cyclic":a.cyclic,"period":a.cycle_period_ticks,"required":a.required,"entry_step":scene.run._core_step,"entry":point(a.position),"hp":a.health,"lower_sweep":lower_sweep,"sampled_ticks":0,"return_ticks":0,"visible_return_ticks":0,"targetable_return_ticks":0,"forward_targetable_return_ticks":0,"hit_count":0,"return_hit_count":0,"repeat_count":0,"end":"", "end_step":-1,"end_hp":-1}
		keys[key]=a.serial
	var hit:=func(_w:int,_id:StringName,serial:int):
		if not actors.has(serial):errors.append("Hit without entrant");return
		var a=d.live_enemies.filter(func(e):return e.serial==serial)
		if a.size()!=1:errors.append("Hit without live actor");return
		actors[serial].hit_count+=1
		if a[0].returning():actors[serial].return_hit_count+=1
		events.append({"kind":"hit","serial":serial,"step":scene.run._core_step,"hp":a[0].health,"returning":a[0].returning(),"cycle":a[0].cycle_index})
	var ended:=func(serial:int,reason:String,hp:int,at:Vector2):
		if not actors.has(serial) or not actors[serial].end.is_empty():errors.append("Invalid terminal disposition "+str(serial));return
		actors[serial].end=reason;actors[serial].end_step=scene.run._core_step;actors[serial].end_hp=hp;actors[serial].end_position=point(at)
		if open_returns.has(serial):
			var item:Dictionary=returns[open_returns[serial]];item.end_step=scene.run._core_step;item.end_hp=hp;item.end_reason=reason;open_returns.erase(serial)
	var killed:=func(serial:int):ended.call(serial,"kill",0,Vector2.ZERO)
	var withdrew:=func(_w:int,_id:StringName,serial:int,at:Vector2):
		var a=d.live_enemies.filter(func(e):return e.serial==serial)
		if a.size()!=1:errors.append("Withdrawal without live actor");return
		ended.call(serial,"formation_withdrawal",a[0].health,at)
	var exited:=func(w:int,id:StringName,at:Vector2):
		var serial:int=keys.get("%s/%s"%[d._encounter.waves[w].id,id],-1);var a=d.live_enemies.filter(func(e):return e.serial==serial)
		if a.size()!=1:errors.append("Exit without live actor");return
		ended.call(serial,"route_exit",a[0].health,at)
	var panel:=func(_w:int,_id:StringName,serial:int):ended.call(serial,"panel_removed",0,Vector2.ZERO)
	var repeated:=func(_w:int,_id:StringName,serial:int,cycle:int):
		var a=d.live_enemies.filter(func(e):return e.serial==serial)
		if a.size()!=1 or not actors.has(serial) or not open_returns.has(serial):errors.append("Repeat without witnessed return "+str(serial));return
		actors[serial].repeat_count+=1
		var item:Dictionary=returns[open_returns[serial]];item.end_step=scene.run._core_step;item.end_hp=a[0].health;item.end_reason="repeat";open_returns.erase(serial)
		repeats.append({"serial":serial,"cycle":cycle,"step":scene.run._core_step,"hp":a[0].health,"position":point(a[0].position),"start":point(a[0].admitted_route.points[0])})
	var bolt:=func(b):
		var source=b.threat_source
		if source==null:errors.append("Physical bolt missing source");return
		var serial:int=source.instance_serial;var actor=d.live_enemies.filter(func(e):return e.serial==serial)
		launches.append({"step":scene.run._core_step,"serial":b.serial,"source":String(source.authored_id),"source_serial":serial,"kind":int(source.kind),"at":source.committed_at,"anchor":point(source.launch_anchor),"position":point(b.position),"actor_live":actor.size()==1,"actor_returning":actor.size()==1 and actor[0].returning(),"actor_cycle":actor[0].cycle_index if actor.size()==1 else -1,"valid":source.is_valid()})
	var deploy:=func(id:StringName,serial:int,bay:Vector2,ids:Array[StringName]):convoys.append({"id":String(id),"serial":serial,"step":scene.run._core_step,"bay":point(bay),"children":Array(ids)})
	var child:=func(serial:int,child_serial:int,id:StringName,origin:Vector2):children.append({"source_serial":serial,"serial":child_serial,"id":String(id),"step":scene.run._core_step,"origin":point(origin)})
	var clear:=func(w:int):clears.append({"wave":String(d._encounter.waves[w].id),"step":scene.run._core_step})
	var contact:=func(e):contacts.append(e.duplicate())
	d.enemy_entered.connect(entered);d.authored_enemy_hit.connect(hit);d.enemy_defeated.connect(killed);d.authored_enemy_withdrew.connect(withdrew);d.authored_enemy_exited.connect(exited);d.authored_panel_removed.connect(panel);d.enemy_flight_repeated.connect(repeated);d.convoy_deployed.connect(deploy);d.convoy_child_entered.connect(child);d.wave_cleared.connect(clear);scene.hostile_bolt_committed.connect(bolt);scene.run.core_damage_accepted.connect(contact)
	var source_window:=option("--source-window","0")=="1"
	var window:={"sampled":0,"visible":0,"targetable":0,"forward":0,"relay_blocked":0,"withdrawing":0,"targetable_before_withdrawal":0,"first_targetable_step":-1,"last_targetable_step":-1}
	var sample:=func(s:Sortie,_tick:int):
		for a in d.live_enemies:
			if not actors.has(a.serial):errors.append("Live actor missing arrival");continue
			var row:Dictionary=actors[a.serial];row.sampled_ticks+=1
			if source_window and not reserve.get("rules",[]).is_empty() and row.wave==String(reserve.rules[0].from_wave) and row.id==String(reserve.rules[0].actor):
				var vis:bool=a.visibility>=1.0 and s.field_rect.has_point(a.position);var can:bool=vis and d.can_damage(a)
				window.sampled+=1;window.visible+=int(vis);window.targetable+=int(can);window.forward+=int(can and a.position.y<s._ship.position.y);window.relay_blocked+=int(vis and d.protecting_relay(a)!=null);window.withdrawing+=int(a.withdrawing());window.targetable_before_withdrawal+=int(can and not a.withdrawing())
				if can:
					if window.first_targetable_step<0:window.first_targetable_step=s.run._core_step
					window.last_targetable_step=s.run._core_step
			if not a.returning():continue
			if not open_returns.has(a.serial):
				open_returns[a.serial]=returns.size()
				returns.append({"serial":a.serial,"cycle":a.cycle_index,"start_step":s.run._core_step,"start_hp":a.health,"start_position":point(a.position),"end_step":-1,"end_hp":-1,"end_reason":"","ticks":0,"visible_ticks":0,"targetable_ticks":0,"forward_targetable_ticks":0,"min_y":a.position.y,"max_y":a.position.y})
			var item:Dictionary=returns[open_returns[a.serial]]
			var visible:bool=a.visibility>=1.0 and s.field_rect.has_point(a.position)
			var targetable:bool=visible and d.can_damage(a)
			var forward:bool=targetable and a.position.y<s._ship.position.y
			row.return_ticks+=1;row.visible_return_ticks+=int(visible);row.targetable_return_ticks+=int(targetable);row.forward_targetable_return_ticks+=int(forward)
			item.ticks+=1;item.visible_ticks+=int(visible);item.targetable_ticks+=int(targetable);item.forward_targetable_ticks+=int(forward);item.min_y=minf(item.min_y,a.position.y);item.max_y=maxf(item.max_y,a.position.y)
	roster_geometry_aim=true
	var counter:=option("--reserve-counter","none")
	if counter not in ["none","kill"] or (counter=="kill" and (int(arg)!=0 or reserve.get("rules",[]).size()!=1)):quit(1);return
	var priority_wave:StringName=&"";var priority_actor:StringName=&""
	if counter=="kill":
		priority_wave=reserve.rules[0].from_wave;priority_actor=reserve.rules[0].actor;exclusive_priority_focus=true
	var row:=play_row(scene,true,rank,c.style,1200*60,false,false,true,true,&"",sample,&"",priority_wave,priority_actor,18)
	var status:="boss_entry" if scene._terminal!=null and scene.run.is_alive() else ("censored" if scene.run.is_alive() else "defeat")
	for a in d.live_enemies:
		if not actors.has(a.serial):continue
		actors[a.serial].remaining_hp=a.health;actors[a.serial].remaining_cycle=a.cycle_index
	var actor_rows:Array=actors.values();actor_rows.sort_custom(func(a,b):return a.serial<b.serial)
	check(errors.is_empty() and d.validation_errors.is_empty(),"Actual actor lifecycle/source identity "+str(errors))
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking lifecycle evidence")
	row.merge({"cohort":int(arg),"mode":c.mode,"root":c.root,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"status":status,"actor_rows":actor_rows,"hit_events":events,"returns":returns,"repeats":repeats,"launches":launches,"convoys":convoys,"children":children,"clears":clears,"contacts":contacts,"reserve_rules":reserve.get("rules",[]),"reserve_bounds":reserve.get("bounds",{}),"reserve_events":d.return_events(),"reserve_completed":d.return_reserve_completed(reserve),"errors":errors,"failures":failures},true)
	if source_window:row.source_window=window
	print("LIFECYCLE_ROW "+JSON.stringify(row))
	d.enemy_entered.disconnect(entered);d.authored_enemy_hit.disconnect(hit);d.enemy_defeated.disconnect(killed);d.authored_enemy_withdrew.disconnect(withdrew);d.authored_enemy_exited.disconnect(exited);d.authored_panel_removed.disconnect(panel);d.enemy_flight_repeated.disconnect(repeated);d.convoy_deployed.disconnect(deploy);d.convoy_child_entered.disconnect(child);d.wave_cleared.disconnect(clear);scene.hostile_bolt_committed.disconnect(bolt);scene.run.core_damage_accepted.disconnect(contact)
	await close_scene(scene);lab.free();print("LIFECYCLE_COMPLETE cohort=%s failures=%d"%[arg,failures]);quit(int(failures>0))
