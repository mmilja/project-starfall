extends "c29r_horizon_qualification_smoke.gd"
const Scope := preload("res://rc/private_scope.gd")

func verify() -> void:
	root.size = Vector2i(720,960)
	node_added.connect(func(node: Node):
		if node is AudioStreamPlayer: node.stream = null)
	check(Scope.editor_requested(), "Private source session")
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var seeds := horizon_roots()
	var count := 0
	for shape in ["original","mirror"]:
		var paired: Array[Dictionary] = []
		for reduced in [false,true]:
			live.profile.settings["Reduced flash"] = reduced
			live.profile.settings["Reduced shake"] = reduced
			live.profile.settings["High contrast"] = reduced
			live.profile.settings["Warning outlines"] = reduced
			var store := horizon_store("user://c16-probe/r09-%d.save" % count)
			var scene := mount_horizon(store,seeds[shape])
			if scene == null: quit(1);return
			check(scene.private_core_ui(),"Actual Core private visual scope")
			var seen: Array[Dictionary] = []
			scene._waves.curve_launched.connect(func(curve: Gravity):
				var source := curve.position_at(0)
				check(curve.preview()[0] == source and curve.preview()[-1] == curve.position_at(Gravity.DURATION),"Physical muzzle matches immutable trajectory")
				var owner := scene._waves._member(curve.visual_source_owner,scene.run.elapsed_time)
				check(curve.visual_source_owner.is_empty() or owner != null,"No new authored launch from dead linked owner")
				seen.append({"origin":source,"owner":curve.visual_source_owner,"mirror":curve.mirrored}))
			var row := fly_horizon(scene,false,9,false,"late")
			check(row.complete and row.banked and row.bridge_margin > 0 and not row.bad_tail and seen.size() >= 5,"Actual sector, active rail safe gap, all tails settled")
			check(scene._terminal.core_threat_sources,"Actual boss uses physical emitter presentation")
			check(seen.any(func(item):return not item.owner.is_empty()) and seen.any(func(item):return item.owner.is_empty()),"Both linked and independent environmental sources witnessed")
			paired.append({"source":seen,"curve":row.launched,"samples":row.samples,"rail":row.rail_contacts,"contacts":row.contacts,"duration":row.seconds,"boss":row.boss_shots,"ledger":row.resolved_q})
			count += 1
			scene.queue_free()
			await process_frame
			store.free()
		check(paired[0] == paired[1],"Reduced flash/high contrast preserve actual attack timing, path, damage and budget")
	live.profile.settings = untouched.settings.duplicate(true)
	check(live.profile == untouched,"Ordinary profile unchanged")
	print("R09 actual source provenance, rail escape and effect parity rows=%d failures=%d" % [count,failures])
	quit(int(failures > 0))
