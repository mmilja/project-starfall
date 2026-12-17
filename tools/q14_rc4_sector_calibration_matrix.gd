extends "s19_strategy_rank_matrix_smoke.gd"

## Optional, six independent sector shards. The release workflow retains
## its contiguous campaign and cold-save assertions; this Lab matrix does
## not exercise or replace career authority.
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var sector:=-1
	var single_mode:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q14-sector="):sector=int(arg.get_slice("=",1))
		if arg.begins_with("--q14-mode="):single_mode=int(arg.get_slice("=",1))
	check(sector>=0 and sector<Session.CHAIN.size() and single_mode in [-1,0,1,2,3], "Select an actual authored sector shard")
	if failures>0:
		quit(1)
		return
	var route:String=Session.CHAIN[sector]
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var rows:=0
	var clears:=0
	var low_clears:=0
	var max_quiet:=0.0
	for mode in 4:
		if single_mode>=0 and single_mode!=mode:continue
		var expert:=mode in [1,3]
		var expected:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[sector]
		var ranks:=[maxi(1,expected-2),expected,maxi(expected+2,15 if expert else 10)]
		var seed:=Seed.derive("%032x"%(19001+mode*100+sector),Domains[mode])
		var signature:=""
		var alternate_input:bool=(mode+sector)%2==1
		for band in 3:
			var rank:int=ranks[band]
			var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
			check(scene!=null,"Current tagged Lab route")
			if scene==null:continue
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene)
			await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and scene.run.primary_tier==rank,"Authentic paid source at controlled entry tier")
			if not manifest.get("ok",false):
				await close_scene(scene)
				continue
			if signature.is_empty():signature=manifest.source_signature
			check(signature==manifest.source_signature,"Mode shard retains the same authored source across ranks")
			var row:=q01_play(scene,alternate_input,rank)
			var paid:bool=row.source_q==manifest.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(manifest.return_certificate)
			check(row.clear and paid and row.seconds>=120 and row.quiet<=4.0,"Actual route clear, complete paid pacing, and no extended quiet tail")
			check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"Rank diagnostic retains zero banking")
			rows+=1
			clears+=int(row.clear)
			low_clears+=int(band==0 and row.clear)
			max_quiet=maxf(max_quiet,row.quiet)
			row.merge({"mode": ModeNames[mode], "band": ["low","expected","high"][band], "manifest_seed":seed, "signature":signature, "paid":paid, "banked":scene._victory_saved})
			print("Q14 row ",JSON.stringify(row))
			await close_scene(scene)
	var modes:=4 if single_mode<0 else 1
	check(rows==modes*3 and clears==rows and low_clears==modes,"Complete observed rank bands and all required clears")
	print("Q14 actual sector=%s rows=%d clears=%d low=%d worst_quiet=%.3f failures=%d"%[route,rows,clears,low_clears,max_quiet,failures])
	store.free()
	quit(int(failures>0))
