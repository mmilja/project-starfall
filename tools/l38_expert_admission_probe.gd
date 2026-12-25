extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		for spec in D.recipe_for(route,"r38_expert"):
			var v:Array=spec.get("variants",[spec.get("variant","")])
			var old:=B.profile_for(B.group_key(spec.template,v),true,StringName(spec.id),true)
			if old.is_empty():continue
			var base:={"pressure_revision":18,"route":route}
			var p:=B.derive_profile(base,{"template":spec.template},v,StringName(spec.id),old,false)
			if p.is_empty():print("ADMISSION_FAIL ",spec.id," ",p.get("reason"));continue
			for rate in [false]:
				var proof:=B.verify_profile(spec.template,v,p.wings,route,spec.id,18,rate)
				if not proof.ok:print("FAIL ",spec.id," rate=",rate," wings=",p.wings," ",proof.get("reason"))
	quit()
