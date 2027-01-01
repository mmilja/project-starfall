extends "l22_sector_entry_matrix.gd"
## Optional actual packet evidence: physical warning/commit/contact and paid
## defensive interception. No injected hazards, shields, charge or HP.
const COHORTS:=[
	{"route":"dead_colony","packet":"r19_salvage_dive","root":1902},
	{"route":"event_horizon","packet":"r22_1_4","root":1905},
	{"route":"event_horizon","packet":"r22_2_4","root":1905},
	{"route":"event_horizon","packet":"r22_2_1","root":1905},
	{"route":"dead_colony","packet":"r19_gantry_rail","root":1902},
]
func point(p:Vector2)->Array:return [p.x,p.y]
func mine_key(m)->String:
	return "%s/%d/%d/%d"%[m.threat_source.authored_id,m.threat_source.instance_serial,roundi(m.threat_source.committed_at*60.0),m.field_pulse_index] if m.threat_source!=null else ""
func rect_overlap(s:Sortie,left:float,right:float,top:float)->bool:
	return maxf(s._ship.position.y,s._previous_ship_position.y)>=top-12.0 and minf(s._ship.position.x,s._previous_ship_position.x)<=right+12.0 and maxf(s._ship.position.x,s._previous_ship_position.x)>=left-12.0
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":"pulse_cannon","secondary":"interceptor_pod","utility":"standard_shield","secondary_path":"B","utility_path":"Stock"}
	var completed:=0;var only:=option("--only-mode","");var study:=option("--study","ordinary")
	if study not in ["ordinary","tether_aware"] or (study=="tether_aware" and (int(arg)!=2 or only not in ["Normal","Bullet Hell ×2"])):quit(1);return
	for mode in ["Normal","Bullet Hell ×2"]:
		if not only.is_empty() and mode!=only:continue
		var chosen:=ELab.choose(mode,c.route,c.root,StringName(c.packet),20)
		if chosen.is_empty():check(false,"Missing real packet "+str(c));continue
		var original_cert:={}
		for variant in (["tether_aware"] if study=="tether_aware" else (["ordinary"] if mode=="Normal" else ["ordinary","hold_center"])):
			var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,fit),chosen) as Sortie
			if scene==null:check(false,"Missing fitted scene");continue
			prep(scene);await process_frame
			var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
			if scene.run.primary_tier!=rank or not ELab.matches(manifest,chosen) or not d.validation_errors.is_empty() or not scene.has_method("paid_intercept"):check(false,"Invalid actual hazard admission");await close_scene(scene);continue
			var cert:=d.certify_cyclic_lab_packet(lab)
			if not cert.get("ok",false):check(false,"Uncertified source");await close_scene(scene);continue
			if original_cert.is_empty():original_cert=cert
			else:check(original_cert==cert,"Matched ordinary/counter certificate")
			var actors:={};var cues:={};var physical:={};var tethers:={};var rails:={};var curves:Array[Dictionary]=[];var launches:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var paid:Array[Dictionary]=[];var resolved:Array[Dictionary]=[];var facts:Array[Dictionary]=[];var errors:Array[String]=[];var last_paid:=[{}];var initial:Dictionary=scene.run.pickup_values()
			var entered:=func(_w:int,a):actors[a.serial]={"id":String(a.spawn.id),"model":String(a.definition.model_key()),"serial":a.serial,"step":scene.run._core_step,"rate":a.spawn.firing_rate_multiplier,"hp":a.health}
			var launch:=func(b):
				var source=b.threat_source
				if source==null:errors.append("Missing physical bolt source");return
				launches.append({"serial":b.serial,"step":scene.run._core_step,"source":String(source.authored_id),"source_serial":source.instance_serial,"kind":int(source.kind),"at":source.committed_at,"anchor":point(source.launch_anchor),"position":point(b.position),"curve":b.curve!=null,"valid":source.is_valid(),"shieldable":b.shieldable})
			var curve:=func(obj):
				var source=obj.threat_source
				if source==null:errors.append("Missing curve source");return
				curves.append({"source":String(source.authored_id),"serial":source.instance_serial,"kind":int(source.kind),"at":source.committed_at,"origin":point(obj.position_at(0.0)),"anchor":point(source.launch_anchor),"step":scene.run._core_step})
			var resolution:=func(id:StringName,committed:bool,at:float):resolved.append({"kind":"belt","id":String(id),"committed":committed,"at":at,"step":scene.run._core_step})
			var controller:=func(owner:StringName,id:StringName,committed:bool,at:float):resolved.append({"kind":"controller","id":String(id),"owner":String(owner),"committed":committed,"at":at,"step":scene.run._core_step})
			var fact:=func(w:StringName,source:StringName,event:StringName,serial:int,_opening:int,_attack:StringName):facts.append({"kind":String(event),"source":String(source),"serial":serial,"wave":String(w),"step":scene.run._core_step})
			var pickup:=func(kind:int,b:Dictionary,a:Dictionary):pickups.append({"kind":kind,"before":b.duplicate(),"after":a.duplicate(),"step":scene.run._core_step})
			var contact:=func(event:Dictionary):
				var e:=event.duplicate();e.at=scene.run.elapsed_time;e.ship_from=point(scene._previous_ship_position);e.ship_to=point(scene._ship.position);var candidates:=[]
				for m in d.mines:
					var width:float=d.Wellwright.WIDTH if m.field_pulse_index>=0 else m.spawn.mine_width
					if m.active and rect_overlap(scene,m.origin.x-width*.5,m.origin.x+width*.5,m.origin.y):candidates.append({"kind":"pulse" if m.field_pulse_index>=0 else "mine","key":mine_key(m),"origin":point(m.origin),"width":width,"at":m.active_at,"ends":m.ends_at})
				var r:=d.current_rail()
				if r!=null and d.rail_active(r) and rect_overlap(scene,r.left,r.right,0):candidates.append({"kind":"rail","slot":d.rail_contact_slot(r),"left":r.left,"right":r.right})
				for state in d.belt.tethers:
					var t:TetherSweep=state.event
					if state.committed and t.contact(scene._previous_ship_position,scene._ship.position,scene.run.elapsed_time-STEP-d.belt.wave_started,scene.run.elapsed_time-d.belt.wave_started,12.0):candidates.append({"kind":"tether","key":String(t.id),"from_x":t.from_x,"to_x":t.to_x,"width":t.width,"top":t.top,"bottom":t.bottom,"active_at":d.belt.wave_started+t.active_at(),"ends":d.belt.wave_started+t.ends_at()})
				e.physical=candidates;contacts.append(e)
			d.enemy_entered.connect(entered);scene.hostile_bolt_committed.connect(launch);d.curve_launched.connect(curve);d.belt.resolved.connect(resolution);d.controller_resolved.connect(controller);d.objective_fact.connect(fact);scene.run.pickup_applied.connect(pickup);scene.run.core_damage_accepted.connect(contact)
			var sample:=func(s:Sortie,_tick:int):
				var time:=s.run.elapsed_time;var step:=s.run._core_step
				for a in d.live_enemies:
					if a.definition.behavior!=Model.Behavior.WELLWRIGHT:continue
					if a.lane_locked and is_finite(a.next_attack_at):
						var key:="%d/%d/%d"%[a.serial,roundi(a.next_attack_at*60.0),a.lane_index]
						if not cues.has(key):cues[key]={"serial":a.serial,"pulse":a.lane_index,"start":time,"due":a.next_attack_at,"center":point(a.lane_origin),"ticks":0}
						cues[key].ticks+=1
					for p in a.well_pending:
						var key:="%d/%d/%d"%[a.serial,roundi(p.at*60.0),p.index]
						if not cues.has(key):cues[key]={"serial":a.serial,"pulse":p.index,"start":time,"due":p.at,"center":point(p.center),"ticks":0}
						cues[key].ticks+=1
				for m in d.mines:
					var key:=mine_key(m)
					if key.is_empty():errors.append("Physical mine/pulse missing source");continue
					var width:float=d.Wellwright.WIDTH if m.field_pulse_index>=0 else m.spawn.mine_width
					if not physical.has(key):physical[key]={"key":key,"source":String(m.threat_source.authored_id),"serial":m.threat_source.instance_serial,"kind":"pulse" if m.field_pulse_index>=0 else "mine","pulse":m.field_pulse_index,"origin":point(m.origin),"width":width,"committed":m.threat_source.committed_at,"active_at":m.active_at,"ends":m.ends_at,"first_step":step,"last_step":step,"fuse_ticks":0,"active_ticks":0,"overlap_ticks":0,"valid":m.threat_source.is_valid()}
					var r:Dictionary=physical[key];r.last_step=step;r.fuse_ticks+=int(not m.active);r.active_ticks+=int(m.active);r.overlap_ticks+=int(m.active and rect_overlap(s,m.origin.x-width*.5,m.origin.x+width*.5,m.origin.y))
				for state in d.belt.tethers:
					var t:TetherSweep=state.event;var id:=String(t.id);var age:float=time-d.belt.wave_started
					if age<t.warning_at or age>=t.ends_at() or (state.resolved and not state.committed) or state.get("blocked",false):continue
					if not tethers.has(id):tethers[id]={"id":id,"owner":String(t.owner_id),"anchor":String(t.anchor_id),"from_x":t.from_x,"to_x":t.to_x,"width":t.width,"top":t.top,"bottom":t.bottom,"escape_x":t.escape_x,"warning_at":d.belt.wave_started+t.warning_at,"active_at":d.belt.wave_started+t.active_at(),"ends":d.belt.wave_started+t.ends_at(),"warning_ticks":0,"active_ticks":0,"overlap_ticks":0}
					var r:Dictionary=tethers[id];r.warning_ticks+=int(not state.committed);r.active_ticks+=int(state.committed);r.overlap_ticks+=int(state.committed and t.contact(s._previous_ship_position,s._ship.position,time-STEP-d.belt.wave_started,age,12.0))
				var rail:=d.current_rail()
				if rail!=null:
					var key:="%d"%d.rail_contact_slot(rail)
					if not rails.has(key):rails[key]={"slot":d.rail_contact_slot(rail),"id":String(rail.attack_id),"left":rail.left,"right":rail.right,"escape_x":rail.escape_x,"warning_at":d._wave_started_at+rail.warning_at,"active_at":d._wave_started_at+rail.active_at(),"ends":d._wave_started_at+rail.ends_at(),"warning_ticks":0,"active_ticks":0,"overlap_ticks":0}
					var r:Dictionary=rails[key];var active:=d.rail_active(rail);r.warning_ticks+=int(not active);r.active_ticks+=int(active);r.overlap_ticks+=int(active and rect_overlap(s,rail.left,rail.right,0))
				var receipt:Dictionary=s.paid_intercept()
				if not receipt.is_empty() and receipt!=last_paid[0]:
					var r:Dictionary=receipt.duplicate();r.origin=point(r.origin);r.forward=point(r.forward);r.step=step;r.remaining=s._bolts.map(func(b):return b.serial)
					paid.append(r);last_paid[0]=receipt
			roster_geometry_aim=true
			var row:=flight(scene,"center" if variant=="hold_center" else "threat",300 if variant=="hold_center" else 0,18,sample,180*60)
			d.enemy_entered.disconnect(entered);scene.hostile_bolt_committed.disconnect(launch);d.curve_launched.disconnect(curve);d.belt.resolved.disconnect(resolution);d.controller_resolved.disconnect(controller);d.objective_fact.disconnect(fact);scene.run.pickup_applied.disconnect(pickup);scene.run.core_damage_accepted.disconnect(contact)
			check(errors.is_empty() and row.error.is_empty() and not row.policy_fallback,"Actual source/hazard receipt integrity "+str(errors)+row.error)
			check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking hazard evidence")
			row.merge({"cohort":int(arg),"variant":variant,"mode":mode,"route":c.route,"packet":c.packet,"root":c.root,"rank":rank,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"actors":actors.values(),"initial":initial,"final":scene.run.pickup_values(),"grace":scene.run._core_grace,"contacts":contacts,"pickups":pickups,"well_cues":cues.values(),"mines":physical.values(),"tethers":tethers.values(),"rails":rails.values(),"curves":curves,"launches":launches,"resolutions":resolved,"facts":facts,"paid_intercepts":paid,"budget_events":d.budget.events(),"packet_receipt":chosen.row,"errors":errors,"failures":failures},true)
			print("HAZARD_ROW "+JSON.stringify(row));completed+=1;await close_scene(scene)
	lab.free();check(completed==(1 if study=="tether_aware" or only=="Normal" else 2 if only=="Bullet Hell ×2" else 3),"Complete stated ordinary/counter set")
	print("HAZARD_COMPLETE cohort=%s rows=%d failures=%d"%[arg,completed,failures]);quit(int(failures>0))
