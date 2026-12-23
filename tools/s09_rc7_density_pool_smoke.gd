extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Expected:=preload("rc7_density_pool_manifest.gd")
func _initialize()->void:
	var seen:Dictionary={};var failures:=0
	for route in D.NormalRecipes:
		for spec in D.recipe_for(route,D.NormalRecipes[route]):
			var variants:Array=spec.get("variants",[spec.get("variant","")])
			var key:=B.group_key(spec.template,variants)
			if seen.has(key):continue
			seen[key]=true
			for table in [B.NORMAL_PROFILES,B.EXPERT_PROFILES]:
				if not table.has(key):
					failures+=1;printerr("Missing authored profile ",key);continue
				var profile:Dictionary=table[key]
				var verified:=B.verify_profile(spec.template,variants,profile.wings)
				if not verified.ok or verified.total!=profile.q or verified.overlap_delta!=profile.delta:
					failures+=1;printerr("Failed exact source price, legality or overlap ",key," ",verified)
	if not Expected.matches(seen):failures+=1;printerr("Explicit source inventory mismatch")
	print("RC7 density pools=%d proofs=%d failures=%d"%[seen.size(),seen.size()*2,failures]);quit(int(failures>0))
