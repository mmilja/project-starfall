extends "l22_sector_entry_matrix.gd"
## Optional matched actual route-prefix pilot sensitivity. Stock paid
## secondary commands retain the same 18-tick delay as steering/fire.
const COHORTS:=[
	{"mode":"Bullet Hell","primary":"pulse_cannon","paid":false,"lead":0.0},
	{"mode":"Bullet Hell","primary":"pulse_cannon","paid":true,"lead":0.0},
	{"mode":"Bullet Hell","primary":"crossline_cannon","paid":true,"lead":0.0},
	{"mode":"Bullet Hell","primary":"plasma_spreader","paid":true,"lead":0.0},
	{"mode":"Expert","primary":"pulse_cannon","paid":true,"lead":0.0},
	{"mode":"Bullet Hell","primary":"pulse_cannon","paid":true,"lead":0.3},
]
var forecast_lead:=0.0
func primary_travel(scene:Sortie,dy:float)->float:
	return super.primary_travel(scene,dy)+forecast_lead
func point(p:Vector2)->Array:return [p.x,p.y]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)]
	var route:="dead_colony";var rank:int=(Carry.EXPERT_BASE if c.mode=="Expert" else Carry.NORMAL_BASE)[1]
	var seed:=ELab.attempt_seed(c.mode,2002)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Counter source certification unavailable");quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var init:Dictionary=scene.run.pickup_values();var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var paid:Array[Dictionary]=[];var opportunities:Array[Dictionary]=[];var actors:={};var defeats:Array[Dictionary]=[];var bolts:={};var observers:=[0,0]
	var caps:={"primary":scene.run.primary_tier_cap,"shield":scene.run.passive_shield_cap,"missiles":scene.run.missile_capacity}
	check(init.primary==rank and init.shield==0 and init.missiles==caps.missiles,"Actual authored entry and refill capacity")
	d.enemy_entered.connect(func(w:int,a):actors[a.serial]={"wave":w,"actor":String(a.spawn.id),"serial":a.serial,"step":scene.run._core_step,"model":String(a.definition.model_key())})
	d.authored_enemy_defeated.connect(func(w:int,id:StringName,at:Vector2):defeats.append({"wave":w,"actor":String(id),"step":scene.run._core_step,"position":point(at)}))
	scene.hostile_bolt_committed.connect(func(b):
		var source=b.threat_source
		if source==null:return
		bolts[b.serial]={"serial":b.serial,"source":String(source.authored_id),"source_serial":source.instance_serial,"kind":int(source.kind),"step":scene.run._core_step,"valid":source.is_valid()})
	scene.run.core_damage_accepted.connect(func(e):
		var r:Dictionary=e.duplicate();r.wave=d.wave_index;r.ship=point(scene._ship.position);contacts.append(r))
	scene.run.pickup_applied.connect(func(kind:int,b:Dictionary,a:Dictionary):pickups.append({"kind":kind,"step":scene.run._core_step,"before":b.duplicate(),"after":a.duplicate()}))
	var secondary_fifo:=ReactionBuffer.new(18);var last_decision:=[-180]
	var sample:=func(s:Sortie,tick:int):
		var chosen:=-1
		if c.paid and s.run.missile_charges>0 and tick-last_decision[0]>=180:
			var nearest:=INF
			for enemy in d.live_enemies:
				var dx:float=absf(enemy.position.x-s._ship.position.x)
				if d.can_damage(enemy) and enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<s._ship.position.y and dx<90.0 and dx<nearest:chosen=enemy.serial;nearest=dx
		if chosen>=0:
			last_decision[0]=tick;opportunities.append({"tick":tick,"step":s.run._core_step,"actor":chosen,"ammo":s.run.missile_charges})
		var cmd:Dictionary=secondary_fifo.step(tick,s._ship.position.x,false,chosen>=0)
		if not cmd.is_empty() and cmd.secondary:
			var ammo:=s.run.missile_charges;var old:Array=s._missiles.duplicate()
			emit_secondary(s)
			var launched:Array=[]
			for shot in s._missiles:
				if shot not in old:launched.append({"position":point(shot.position),"direction":point(shot.direction)})
			paid.append({"decided":cmd.decided,"applied":tick,"step":s.run._core_step,"ammo_before":ammo,"ammo_after":s.run.missile_charges,"launched":launched})
	roster_geometry_aim=true;forecast_lead=c.lead
	var row:=play_row(scene,true,rank,"n04_priority",1200*60,false,false,true,true,&"",sample,&"", &"", &"",18)
	var ending:Dictionary=scene.run.pickup_values()
	var status:="boss_entry" if scene._terminal!=null and scene.run.is_alive() else ("censored" if scene.run.is_alive() else "defeat")
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No bank or live profile mutation")
	check(d.validation_errors.is_empty() and contacts.size()==row.hits and contacts.filter(func(r):return r.absorbed).size()==row.shields_spent,"Actual contacts match counts")
	check(secondary_fifo.evidence()==row.reaction,"Identical submitted ticks and reaction contract for independent secondary decisions")
	row.merge({"cohort":int(arg),"mode":c.mode,"root":2002,"fit":fit,"paid_policy":c.paid,"forecast_lead":forecast_lead,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"stage":status,"initial":init,"final":ending,"caps":caps,"contacts":contacts,"pickups":pickups,"opportunities":opportunities,"paid":paid,"secondary_reaction":secondary_fifo.evidence(),"actors":actors.values(),"defeats":defeats,"bolts":bolts.values(),"pending":scene.run.pending_unlocks.keys(),"failures":failures},true)
	print("COUNTER_ROW "+JSON.stringify(row));await close_scene(scene);lab.free()
	print("COUNTER_COMPLETE cohort=%s rows=1 failures=%d"%[arg,failures]);quit(int(failures>0))
