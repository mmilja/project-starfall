extends "l22_sector_entry_matrix.gd"
## Optional matched late-route progression evidence. No mutation to game
## state; one comparator chooses a reachable branch and one avoids visible
## tether sweeps. Actual aiming/steering/primary decisions retain 300ms.
const COHORTS:=[
	{"route":"final_armada","mode":"Normal","root":2006,"primary":"crossline_cannon","policy":"ordinary"},
	{"route":"final_armada","mode":"Normal","root":2006,"primary":"crossline_cannon","policy":"reachable_branch"},
	{"route":"final_armada","mode":"Normal","root":2006,"primary":"pulse_cannon","policy":"ordinary"},
	{"route":"event_horizon","mode":"Normal","root":2005,"primary":"pulse_cannon","policy":"ordinary"},
	{"route":"event_horizon","mode":"Bullet Hell","root":2005,"primary":"pulse_cannon","policy":"ordinary"},
	{"route":"event_horizon","mode":"Bullet Hell","root":2005,"primary":"pulse_cannon","policy":"tether_aware"},
]
var active_policy:="ordinary"
var corrected:={}
var tether_corrections:={}
func point(p:Vector2)->Array:return [p.x,p.y]
func primary_target_x(scene:Sortie,center:Vector2)->float:
	var target:=super.primary_target_x(scene,center)
	if active_policy!="reachable_branch" or scene._cannon.module_id!="crossline_cannon":return target
	var tier:=scene.run.primary_tier
	var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
	var dy:=maxf(0.0,muzzle.y-center.y)
	var angle:=6.0+3.0*clampi(tier,1,3) if tier<=3 else (17.0 if tier<=10 else 12.0)
	var lateral:=6.0+dy*tan(deg_to_rad(angle))
	var a:=center.x-lateral;var b:=center.x+lateral
	var left_ok:=a>=LEFT and a<=RIGHT;var right_ok:=b>=LEFT and b<=RIGHT
	if left_ok==right_ok:return target
	var alternative:=a if left_ok else b
	if absf(target-alternative)>0.01:
		var w:=scene._waves.wave_index
		if not corrected.has(w):corrected[w]={"count":0,"first_step":scene.run._core_step,"last_step":scene.run._core_step,"example":{"center":point(center),"ship":point(scene._ship.position),"left":a,"right":b,"reference":target,"alternative":alternative}}
		corrected[w].count+=1;corrected[w].last_step=scene.run._core_step
	return alternative
func curve_safe_target(scene:Sortie,desired:float)->float:
	var target:=super.curve_safe_target(scene,desired)
	if active_policy!="tether_aware":return target
	var d:=scene._waves;var age:float=scene.run.elapsed_time-d.belt.wave_started
	for state in d.belt.tethers:
		var t:TetherSweep=state.event
		if age<t.warning_at or age>=t.ends_at() or (state.resolved and not state.committed) or state.get("blocked",false):continue
		if target>=minf(t.from_x,t.to_x)-t.width*.5-12.0 and target<=maxf(t.from_x,t.to_x)+t.width*.5+12.0:
			var id:="%d/%s"%[d.wave_index,t.id]
			if not tether_corrections.has(id):tether_corrections[id]={"wave":d.wave_index,"id":String(t.id),"count":0,"first_step":scene.run._core_step,"last_step":scene.run._core_step,"example":{"age":age,"warning":t.warning_at,"ends":t.ends_at(),"reference":target,"from":t.from_x,"to":t.to_x,"width":t.width,"escape":t.escape_x}}
			tether_corrections[id].count+=1;tether_corrections[id].last_step=scene.run._core_step;target=t.escape_x
	return clampf(target,LEFT,RIGHT)
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];active_policy=c.policy
	var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20;scene._normal_campaign._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Late route certificate unavailable");quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var init:Dictionary=scene.run.pickup_values();var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var actors:={};var defeats:Array[Dictionary]=[];var exits:Array[Dictionary]=[];var bolts:={};var per_wave:={};var tethers:={};var last_serial:={}
	var caps:={"primary":scene.run.primary_tier_cap,"shield":scene.run.passive_shield_cap,"missiles":scene.run.missile_capacity}
	var wave_row:=func(w:int)->Dictionary:
		if not per_wave.has(w):per_wave[w]={"wave":w,"id":String(d._encounter.waves[w].id) if w<d._encounter.waves.size() else "terminal","first_step":scene.run._core_step,"last_step":scene.run._core_step,"samples":0,"visible_ticks":0,"danger_ticks":0,"peak_alive":0,"volleys":0,"damage_events":0,"cleared_step":-1,"rank_first":scene.run.primary_tier,"rank_last":scene.run.primary_tier}
		return per_wave[w]
	var observe_enter:=func(w:int,a):
		last_serial["%d/%s"%[w,a.spawn.id]]=a.serial
		actors[a.serial]={"wave":w,"actor":String(a.spawn.id),"serial":a.serial,"step":scene.run._core_step,"model":String(a.definition.model_key()),"hp":a.health}
	d.enemy_entered.connect(observe_enter)
	var observe_defeat:=func(w:int,id:StringName,at:Vector2):defeats.append({"wave":w,"actor":String(id),"serial":last_serial.get("%d/%s"%[w,id],-1),"step":scene.run._core_step,"position":point(at)})
	d.authored_enemy_defeated.connect(observe_defeat)
	var observe_exit:=func(w:int,id:StringName,at:Vector2):exits.append({"wave":w,"actor":String(id),"serial":last_serial.get("%d/%s"%[w,id],-1),"step":scene.run._core_step,"position":point(at)})
	d.authored_enemy_exited.connect(observe_exit)
	var observe_hit:=func(w:int,_id:StringName,_serial:int):wave_row.call(w).damage_events+=1
	d.authored_enemy_hit.connect(observe_hit)
	var observe_clear:=func(w:int):wave_row.call(w).cleared_step=scene.run._core_step
	d.wave_cleared.connect(observe_clear)
	var observe_volley:=func():wave_row.call(d.wave_index).volleys+=1
	scene._cannon.fired.connect(observe_volley)
	var observe_bolt:=func(b):
		var source=b.threat_source
		if source==null:return
		bolts[b.serial]={"serial":b.serial,"source":String(source.authored_id),"source_serial":source.instance_serial,"kind":int(source.kind),"step":scene.run._core_step,"wave":d.wave_index,"valid":source.is_valid()}
	scene.hostile_bolt_committed.connect(observe_bolt)
	var observe_contact:=func(e):
		var r:Dictionary=e.duplicate();r.wave=d.wave_index;r.ship=point(scene._ship.position);contacts.append(r)
	scene.run.core_damage_accepted.connect(observe_contact)
	var observe_pickup:=func(kind:int,b:Dictionary,a:Dictionary):pickups.append({"kind":kind,"step":scene.run._core_step,"before":b.duplicate(),"after":a.duplicate()})
	scene.run.pickup_applied.connect(observe_pickup)
	var sample:=func(s:Sortie,_tick:int):
		var r:Dictionary=wave_row.call(d.wave_index);r.samples+=1;r.last_step=s.run._core_step;r.rank_last=s.run.primary_tier
		var visible:=d.live_enemies.any(func(a):return a.visibility>=1.0 and a.position.y>=0.0 and a.position.y<s._ship.position.y)
		r.visible_ticks+=int(visible);r.danger_ticks+=int(visible or not s._bolts.is_empty() or not d.mines.is_empty() or d.current_rail()!=null)
		r.peak_alive=maxi(r.peak_alive,d.live_enemies.size())
		for state in d.belt.tethers:
			var t:TetherSweep=state.event;var age:float=s.run.elapsed_time-d.belt.wave_started
			if age<t.warning_at or age>=t.ends_at() or (state.resolved and not state.committed) or state.get("blocked",false):continue
			var key:="%d/%s"%[d.wave_index,t.id]
			if not tethers.has(key):tethers[key]={"wave":d.wave_index,"id":String(t.id),"warning":t.warning_at,"active":t.active_at(),"ends":t.ends_at(),"from":t.from_x,"to":t.to_x,"width":t.width,"escape":t.escape_x,"warning_ticks":0,"active_ticks":0,"overlap_ticks":0}
			var row:Dictionary=tethers[key];row.warning_ticks+=int(not state.committed);row.active_ticks+=int(state.committed);row.overlap_ticks+=int(state.committed and t.contact(s._previous_ship_position,s._ship.position,age-STEP,age,12.0))
	roster_geometry_aim=true
	var row:=play_row(scene,true,rank,"n04_priority",1200*60,false,false,true,true,&"",sample,&"", &"", &"",18)
	var ending:Dictionary=scene.run.pickup_values()
	var status:="boss_entry" if scene._terminal!=null and scene.run.is_alive() else ("censored" if scene.run.is_alive() else "defeat")
	var survivors:Array[Dictionary]=[]
	for a in d.live_enemies:survivors.append({"serial":a.serial,"actor":String(a.spawn.id),"model":String(a.definition.model_key()),"hp":a.health,"position":point(a.position),"visible":a.visibility,"damageable":d.can_damage(a),"cyclic":a.cyclic})
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No bank or live profile mutation")
	check(d.validation_errors.is_empty() and contacts.size()==row.hits and contacts.filter(func(r):return r.absorbed).size()==row.shields_spent,"Actual contacts match counts")
	row.merge({"cohort":int(arg),"mode":c.mode,"root":c.root,"fit":fit,"policy":active_policy,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"stage":status,"initial":init,"final":ending,"caps":caps,"contacts":contacts,"pickups":pickups,"actors":actors.values(),"defeats":defeats,"exits":exits,"bolts":bolts.values(),"waves":per_wave.values(),"survivors":survivors,"budget_events":d.budget.events(),"reachable_branch_corrections":corrected,"tether_corrections":tether_corrections,"tethers":tethers.values(),"ending_wave":d.wave_index,"pending":scene.run.pending_unlocks.keys(),"failures":failures},true)
	d.enemy_entered.disconnect(observe_enter);d.authored_enemy_defeated.disconnect(observe_defeat);d.authored_enemy_exited.disconnect(observe_exit)
	d.authored_enemy_hit.disconnect(observe_hit);d.wave_cleared.disconnect(observe_clear);scene._cannon.fired.disconnect(observe_volley)
	scene.hostile_bolt_committed.disconnect(observe_bolt);scene.run.core_damage_accepted.disconnect(observe_contact);scene.run.pickup_applied.disconnect(observe_pickup)
	print("LATE_ROW "+JSON.stringify(row));await close_scene(scene);lab.free()
	print("LATE_COMPLETE cohort=%s rows=1 failures=%d"%[arg,failures]);quit(int(failures>0))
