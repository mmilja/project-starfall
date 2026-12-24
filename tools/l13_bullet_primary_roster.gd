extends "n04_pilot_comparison.gd"
## Weapon roster attrition control, reusing the frozen full-route pilot.
## The source, entry rank, stock fitting, root and mouse/keyboard route
## match matched Bullet Hell cases. No forced damage or nerfs.
## All six families use the same legal stock support equipment, not
## necessarily their individually optimal fittings. No secondary is fired
## by the frozen full-route pilot; report this limitation explicitly.
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var group:=-1;var primary_filter:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):group=int(arg.trim_prefix("--group="))
		if arg.begins_with("--primary="):primary_filter=arg.trim_prefix("--primary=")
		if arg=="--geometry-aware":roster_geometry_aim=true
	if group<0 or group>=18:quit(1);return
	var primaries:Array=Fit.Modules.SLOT_MODULES.primary
	if not primary_filter.is_empty():
		if primary_filter not in primaries:quit(1);return
		primaries=[primary_filter]
	var sector:=group%6;var root_index:=group/6
	var route:String=Session.CHAIN[sector];var rank:int=Carry.NORMAL_BASE[sector]
	var seed:=Seed.derive("%032x"%(19001+root_index*10000+200+sector),Seed.BULLET_CAMPAIGN)
	var mouse:bool=(2+sector+root_index)%2==1
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var source_signature:="";var rows:=0
	for primary in primaries:
		for policy in ["careful","n04_priority"]:
			for mode in ["Bullet Hell",CurrentLab.STRESS_MODE]:
				var draft:=Fit.current_draft(store);draft.gear.primary=primary;draft.gear.secondary="missile_burst";draft.gear.utility="standard_shield"
				var scene:=CurrentLab.mount_current(store,mode,route,rank,draft) as Sortie
				if scene==null:quit(1);return
				scene._normal_campaign._diagnostic_seed=seed
				root.add_child(scene);await quiet(scene)
				var manifest:=scene.private_strategy_manifest()
				if not manifest.get("ok",false) or not Grammar.verify(manifest) or manifest.seed!=seed:quit(1);return
				if source_signature.is_empty():source_signature=manifest.source_signature
				check(source_signature==manifest.source_signature,"Same authored threat source")
				var emissions:=[0,0]
				var committed:=func(_bolt):emissions[0 if scene._terminal==null else 1]+=1
				var counts:Array[int]=[]
				var observe:=func(s:Sortie,_tick:int):if s._terminal==null:counts.append(s._bolts.size())
				scene.hostile_bolt_committed.connect(committed)
				var row:=play_row(scene,mouse,rank,policy,33000,false,false,false,true,&"",observe)
				scene.hostile_bolt_committed.disconnect(committed)
				counts.sort()
				check(row.source_q==manifest.total_q and row.settled_q<=row.source_q and not scene._victory_saved,"Valid paid source")
				row.merge({"aim_policy":"geometry" if roster_geometry_aim else "frozen_direct","fit_primary":primary,"fit_secondary":draft.gear.secondary,"fit_utility":draft.gear.utility,"mode":mode,"policy":policy,"root_index":root_index,"source_signature":source_signature,"preboss_bolt_commits":emissions[0],"boss_bolt_commits":emissions[1],"preboss_active_bolts_p90":percentile(counts,.9)})
				print("L13 roster "+JSON.stringify(row));rows+=1
				await close_scene(scene)
	check(store.profile==lab_before and live.profile==live_before and not FileAccess.file_exists(store.save_path),"No banking")
	check(rows==primaries.size()*4,"Complete primary roster shard")
	store.free();print("L13 roster group=%d rows=%d failures=%d"%[group,rows,failures]);quit(int(failures>0))
