extends "s19_strategy_rank_matrix_smoke.gd"
## Same source/seed/rank and targeting policy, different real entry-owned fit.
## Source audit separately checks acquisition order. No assisted damage or bank.
const Entry:=preload("v16_equipment_entry_contract.gd")
var model_aim:=false
var _offset_fire:=false
## Diagnostic-only second policy, using the readable shape of the actual
## alternating and forked streams instead of firing down their empty axis.
## Recovery and committed hazard avoidance retain the original precedence.
func curve_safe_target(scene:Sortie,desired:float)->float:
	_offset_fire=false
	if not model_aim:return super.curve_safe_target(scene,desired)
	var module:String=scene._cannon.module_id
	if module not in ["crossline_cannon","flare_cannon","plasma_spreader"]:return super.curve_safe_target(scene,desired)
	var ship:Vector2=scene._ship.position;var point:=Vector2(desired,-1);var boss:=scene._terminal
	if scene._waves.current_rail()!=null:return super.curve_safe_target(scene,desired)
	if boss==null:
		for pickup in scene._range._pickups:
			if pickup.position.y>ship.y-200 and pickup.position.y<ship.y+26:return super.curve_safe_target(scene,desired)
		for capsule in scene._range._capsules:
			if capsule.position.y>ship.y-210 and capsule.position.y<ship.y+26:return super.curve_safe_target(scene,desired)
		var nearest:=55.0
		for e in scene._waves.live_enemies:
			if not scene._waves.can_damage(e) or e.position.y<0.0 or e.position.y>ship.y:continue
			var dt:=maxf(0.0,ship.y-e.position.y)/(480.0 if module=="plasma_spreader" else 800.0)
			var age:=scene.run.elapsed_time-e.started_at+dt
			if e.ambush!=null:age-=e.ambush.reveal_start
			var future:Vector2=e.route.position_at(age)
			if absf(desired-future.x)<nearest:nearest=absf(desired-future.x);point=future
	else:
		if not boss.exposed(0) or absf(desired-boss.target_center(0).x)>50.0:return super.curve_safe_target(scene,desired)
		point=boss.target_center(0)
	if point.y<0.0:return super.curve_safe_target(scene,desired)
	var muzzle:Vector2=scene.to_local(scene._muzzle.global_position)
	var distance:=maxf(0.0,muzzle.y-point.y)
	var offset:=0.0
	match module:
		"crossline_cannon":
			var preview:=scene._cannon.expert_crossline_preview(scene.run.primary_tier)
			var axis:=absf(scene._cannon.next_motion_axis(scene.run.primary_tier)-scene._cannon.motion_heading())
			offset=absf(float(preview.get("offset",6.0)))+distance*tan(axis)
		"flare_cannon":offset=maxf(0.0,distance-205.0)*tan(deg_to_rad(16.0*scene._cannon._width()))
		"plasma_spreader":
			if boss==null:return super.curve_safe_target(scene,desired)
			offset=5.0+distance*tan(deg_to_rad(11.0*scene._cannon._width()))
	if offset<4.0:return super.curve_safe_target(scene,desired)
	var left:=desired-offset;var right:=desired+offset
	var aimed:=left if left>=LEFT and (right>RIGHT or absf(ship.x-left)<=absf(ship.x-right)) else right
	var safe:=super.curve_safe_target(scene,aimed)
	_offset_fire=boss!=null and absf(safe-aimed)<1.0 and absf(ship.x-safe)<22.0
	return safe

func steer(scene:Sortie,target:float,mouse:bool)->void:
	super.steer(scene,target,mouse)
	if _offset_fire:Input.action_press(scene.control_action(&"primary_fire"))
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var filters:=[-1,-1,-1]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v16-case="):
			var parts:=String(arg).get_slice("=",1).split(":")
			if parts.size()!=3:quit(1);return
			for i in 3:filters[i]=int(parts[i])
	model_aim="--v16-model-aim" in OS.get_cmdline_user_args()
	var count:=0;var clears:=0
	for mode in 4:
		if filters[0]>=0 and filters[0]!=mode:continue
		for sector in 6:
			if filters[1]>=0 and filters[1]!=sector:continue
			var signature:=""
			for variant in (4 if sector==5 else 3):
				if filters[2]>=0 and filters[2]!=variant:continue
				var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
				var fit:=Entry.row(sector,variant);store.profile.owned_modules=Entry.owned_for(fit)
				var before:Dictionary=store.profile.duplicate(true)
				var route:String=Session.CHAIN[sector];var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[sector]
				var seed:=Seed.derive("%032x"%(19001+mode*100+sector),Domains[mode])
				var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Entry.draft(store,fit)) as Sortie
				check(scene!=null,"Entry-owned selected fit admitted "+str(fit))
				if scene==null:quit(1);return
				if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
				else:scene._expert_foundation._diagnostic_seed=seed
				root.add_child(scene);await quiet(scene)
				var manifest:=scene.private_strategy_manifest()
				check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and scene.run.primary_tier==rank,"Same paid sector and actual entry rank")
				if not manifest.get("ok",false):quit(1);return
				if signature.is_empty():signature=manifest.source_signature
				check(signature==manifest.source_signature and scene._cannon.module_id==fit[0] and scene._secondary==fit[1],"Fit changes neither enemy source nor RNG")
				var spending:=[0,scene.run.missile_charges,0,-1000]
				var on_loadout:=func():
					if scene.run.missile_charges<spending[1]:spending[0]+=spending[1]-scene.run.missile_charges
					spending[1]=scene.run.missile_charges
				scene.run.loadout_changed.connect(on_loadout)
				var observe:=func(s:Sortie,tick:int):
					if tick-spending[3]<90 or s.run.missile_charges<=0:return
					var ship:Vector2=s._ship.position;var opportunity:=false
					if s._secondary=="interceptor_pod":
						opportunity=s._bolts.any(func(b):return b.position.y<ship.y and b.position.distance_to(ship)<130.0 and absf(b.position.x-ship.x)<80.0)
					elif s._terminal!=null:
						for p in s._terminal.hp.size():
							if s._terminal.exposed(p) and absf(s._terminal.target_center(p).x-ship.x)<40.0:opportunity=true;break
					else:
						for e in s._waves.live_enemies:
							if s._waves.can_damage(e) and e.position.y>=0.0 and e.position.y<ship.y-35.0 and absf(e.position.x-ship.x)<36.0:opportunity=true;break
					if opportunity:
						var event:=InputEventAction.new();event.action=s.control_action(&"secondary_fire");event.pressed=true;s._unhandled_input(event)
						spending[2]+=1;spending[3]=tick
				var row:=play_row(scene,sector%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
				scene.run.loadout_changed.disconnect(on_loadout)
				check(store.profile==before and ordinary.profile==untouched and not scene._victory_saved,"No test gear banked")
				row.merge({"mode":ModeNames[mode],"mode_index":mode,"sector_index":sector,"fit_index":variant,"fit":fit,"source_signature":manifest.source_signature,"secondary_attempts":spending[2],"charges_spent":spending[0],"replay_only":variant==3,"model_aim":model_aim,"blocked_wave":String(scene.encounter.waves[mini(scene._waves.wave_index,scene.encounter.waves.size()-1)].id),"remaining":scene._waves.live_enemies.map(func(e):return {"id":String(e.spawn.id),"hp":e.health,"required":e.required,"targetable":scene._waves.can_damage(e),"x":e.position.x,"y":e.position.y})},true)
				print("V16 row "+JSON.stringify(row));count+=1;clears+=int(row.clear)
				await close_scene(scene);store.free()
	print("V16 live rows=%d clears=%d failures=%d"%[count,clears,failures]);quit(int(failures>0))
