extends SceneTree
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
func _initialize()->void:
	var choice:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v22-shard="):choice=int(arg.get_slice("=",1))
	var keys:=Density.EXPERT_PROFILES.keys();keys.sort()
	for i in keys.size():
		if choice>=0 and i%4!=choice:continue
		var key:String=keys[i];var old:Dictionary=Density.EXPERT_PROFILES[key];var template:=key.get_slice(":",0);var variants:Array=Array(key.get_slice(":",1).split(","))
		for cadence in [2,3]:
			var best:Dictionary={};var rejected:=""
			for wing in [0,1]:
				for first in [.8,.9,1.0,1.15,1.3,1.5]:
					var wings:Array=old.wings.duplicate(true);wings[wing][2]=first;wings[wing].append(cadence)
					var proof:=Density.verify_profile(template,variants,wings)
					if not proof.ok:rejected=proof.get("reason","");continue
					if best.is_empty() or proof.overlap_delta>best.delta:best={"key":key,"cadence":cadence,"layout":wings,"old_q":old.q,"old_delta":old.delta,"ok":true,"q":proof.total,"delta":proof.overlap_delta,"wing":wing,"reason":""}
			if best.is_empty():best={"key":key,"cadence":cadence,"ok":false,"reason":rejected}
			print("V22 candidate "+JSON.stringify(best))
	quit()
