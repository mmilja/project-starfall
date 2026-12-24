extends SceneTree
# Identify every actual Expert density failure without stopping at the first
# packet. Do not remove an existing mode wing or weaken proof admission.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var count:=0;var failed:=0
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		var attempt:=S.derive("%032x"%240001,S.EXPERT)
		var base:=D.compile(route,"%016x"%attempt.enemy,"r38_expert",false,false,8)
		if not base.ok:printerr("L28 expert base "+route+" "+base.reason);quit(1);return
		for id in base.added:
			var meta:Dictionary=base.added[id]
			if route=="final_armada" and meta.template=="fleet_orders" and String(id).get_slice("_",2).to_int()%2==1:continue
			var variants:Array=base.pools[id].prices.keys() if base.pools.has(id) else [meta.variant]
			var stock:=B.profile_for(B.group_key(meta.template,variants),true,id,true,false)
			var proof:=B.derive_profile(base,meta,variants,id,stock,false)
			count+=1;failed+=int(proof.is_empty())
			print("L28 expert density "+JSON.stringify({"route":route,"wave":id,"ok":not proof.is_empty(),"profile":proof}))
	print("L28 Expert density checked=%d rejected=%d"%[count,failed]);quit()
