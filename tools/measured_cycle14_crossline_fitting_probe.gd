extends "l22_sector_entry_matrix.gd"
## Optional representative real packet fitting contrasts, not campaign balance.
const CONTEXTS:=[
	{"route":"orbital_defense","packet":"r18_entry_patrol","root":2201},
	{"route":"dead_colony","packet":"r19_salvage_dive","root":2202},
]
const FITS:=[
	{"primary":"pulse_cannon","secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"},
	{"primary":"crossline_cannon","secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"},
	{"primary":"crossline_cannon","secondary":"missile_burst","utility":"reflection_lens","secondary_path":"Stock","utility_path":"A"},
	{"primary":"crossline_cannon","secondary":"missile_burst","utility":"engine_accelerator","secondary_path":"Stock","utility_path":"A"},
]
func primary_travel(scene:Sortie,dy:float)->float:
	return super.primary_travel(scene,dy)+.3
func primary_target_x(scene:Sortie,center:Vector2)->float:
	if scene._cannon.module_id!="crossline_cannon":return super.primary_target_x(scene,center)
	var tier:=scene.run.primary_tier
	var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
	var dy:=maxf(0.0,muzzle.y-center.y)
	var angle:=6.0+3.0*clampi(tier,1,3) if tier<=3 else (17.0 if tier<=10 else 12.0)
	var width:float=scene._utility.primary_width()
	var lateral:=6.0+dy*tan(deg_to_rad(angle)*width)
	var left:=clampf(center.x-lateral,LEFT,RIGHT);var right:=clampf(center.x+lateral,LEFT,RIGHT)
	return left if absf(left-scene._ship.position.x)<=absf(right-scene._ship.position.x) else right
func point(p:Vector2)->Array:return [p.x,p.y]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=6:quit(1);return
	var cohort:=int(arg);var c:Dictionary=CONTEXTS[cohort/3];var mode:String=MODES[cohort%3]
	var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var spec:=ELab.choose(mode,c.route,c.root,StringName(c.packet),20)
	if spec.is_empty():printerr("Unavailable actual packet");quit(1);return
	var cert_identity:={};var completed:=0
	for fit_index in FITS.size():
		var fit:Dictionary=FITS[fit_index]
		var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,fit),spec) as Sortie
		if scene==null:check(false,"Unavailable actual Lab fitting");quit(1);return
		prep(scene);await process_frame
		var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
		if not ELab.matches(manifest,spec) or not d.validation_errors.is_empty() or scene.run.primary_tier!=rank:check(false,"Actual source fit");quit(1);return
		var cert:=d.certify_cyclic_lab_packet(lab)
		if not cert.get("ok",false):check(false,"Actual packet certification");quit(1);return
		if cert_identity.is_empty():cert_identity=cert
		else:check(cert==cert_identity,"Exact matched certified source")
		var init:Dictionary=scene.run.pickup_values()
		var util:Dictionary=scene._utility.snapshot()
		check(scene._cannon.module_id==fit.primary and scene._secondary==fit.secondary and scene.selected_core_fit().gear.utility==fit.utility and scene.selected_core_fit().utility_path==fit.utility_path,"Actual immutable admitted gear")
		var width:float=scene._utility.primary_width();var steering:float=scene._utility.steering(true)
		var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var actors:={};var primary_hits:Array[Dictionary]=[];var hp_events:Array[Dictionary]=[];var kills:Array[Dictionary]=[];var bolts:Array[Dictionary]=[];var examples:Array[Dictionary]=[];var utility_samples:={};var volleys:=[0]
		d.enemy_entered.connect(func(w:int,a):actors[a.serial]={"serial":a.serial,"id":String(a.spawn.id),"model":String(a.definition.model_key()),"step":scene.run._core_step,"hp":a.health,"radius":a.radius,"wave":w,"targetable_ticks":0})
		d.authored_enemy_hit.connect(func(w:int,id:StringName,serial:int):
			var a=d.live_enemies.filter(func(e):return e.serial==serial)
			if a.size()!=1 or not actors.has(serial):check(false,"Damage without admitted actor");return
			hp_events.append({"step":scene.run._core_step,"serial":serial,"id":String(id),"wave":w,"hp":a[0].health}))
		d.enemy_defeated.connect(func(serial:int):kills.append({"step":scene.run._core_step,"serial":serial}))
		scene._range.primary_enemy_damage.connect(func(id:StringName):primary_hits.append({"step":scene.run._core_step,"id":String(id)}))
		scene.hostile_bolt_committed.connect(func(b):
			var source=b.threat_source
			bolts.append({"step":scene.run._core_step,"serial":b.serial,"source":String(source.authored_id) if source!=null else "","source_serial":source.instance_serial if source!=null else -1,"kind":int(source.kind) if source!=null else -1,"valid":source!=null and source.is_valid()}))
		scene.run.core_damage_accepted.connect(func(e):contacts.append(e.duplicate()))
		scene.run.pickup_applied.connect(func(kind:int,b:Dictionary,a:Dictionary):pickups.append({"step":scene.run._core_step,"kind":kind,"before":b.duplicate(),"after":a.duplicate()}))
		scene._cannon.fired.connect(func():
			volleys[0]+=1
			if examples.size()>=12 or scene._cannon.pulses.is_empty():return
			var shot=scene._cannon.pulses.back()
			var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
			examples.append({"step":scene.run._core_step,"tier":scene.run.primary_tier,"launch_tier":shot.launch_tier,"position":point(shot.position),"muzzle":point(muzzle),"direction":point(shot.direction),"width":scene._utility.primary_width(),"util_rank":scene._utility.rank,"speed":shot.profile_speed,"payload":shot.profile_payload}))
		var sample:=func(s:Sortie,_tick:int):
			var key:=str(s._utility.rank)
			if not utility_samples.has(key):utility_samples[key]={"rank":s._utility.rank,"width":s._utility.primary_width(),"steering":s._utility.steering(true),"ticks":0}
			utility_samples[key].ticks+=1
			for a in d.live_enemies:
				if not actors.has(a.serial):check(false,"Target sample missing actual arrival");continue
				actors[a.serial].targetable_ticks+=int(a.visibility>=1.0 and s.field_rect.has_point(a.position) and a.position.y<s._ship.position.y and d.can_damage(a))
		roster_geometry_aim=true
		var row:=flight(scene,"threat",0,18,sample,180*60)
		var stage:="clear" if row.clear else ("censored" if row.alive else "defeat")
		check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Actual isolated nonbanking")
		check(row.error.is_empty() and row.primary_volley_events==volleys[0] and row.primary_projectile_damage_events==primary_hits.size() and row.accepted_enemy_hit_events==hp_events.size() and row.bolt_commits==bolts.size(),"Exact actual observation counts")
		row.merge({"cohort":cohort,"fit_index":fit_index,"fit":fit,"route":c.route,"mode":mode,"packet":c.packet,"root":c.root,"rank":rank,"pressure_revision":20,"source_signature":spec.signature,"base_signature":spec.base_signature,"certificate_hash":JSON.stringify(cert).sha256_text(),"packet_receipt":spec.row,"derived_seed":{"root":String(spec.seed.root),"director":String(spec.seed.director),"enemy":str(spec.seed.enemy),"loot":str(spec.seed.loot)},"stage":stage,"initial":init,"final":scene.run.pickup_values(),"utility":util,"initial_width":width,"initial_steering":steering,"utility_samples":utility_samples.values(),"launch_examples":examples,"primary_hits":primary_hits,"actor_rows":actors.values(),"hp_events":hp_events,"kill_events":kills,"actual_bolts":bolts,"all_contacts":contacts,"all_pickups":pickups,"budget_events":d.budget.events(),"source_slots":source_census(scene,StringName(c.packet)),"failures":failures},true)
		print("FITTING_ROW "+JSON.stringify(row));await close_scene(scene);completed+=1
	lab.free()
	print("FITTING_COMPLETE cohort=%s rows=%d failures=%d"%[arg,completed,failures]);quit(int(failures>0))
