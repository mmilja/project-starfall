extends SceneTree
const D:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
const R:=preload("res://profile/full_bullet_records.gd")
const E:=preload("res://profile/expert_campaign_records.gd")
const N:=preload("res://profile/normal_campaign_session.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var rows:=0
	for i in 6:
		var route:String=N.CHAIN[i]
		var seed:=S.derive("%032x"%(1501+i),S.EXPERT)
		var historical:=Dynamic.compile(route,"%016x"%seed.enemy,"r38_expert",false,true)
		var current:=Dynamic.compile(route,"%016x"%seed.enemy,"r38_expert")
		require(historical.get("ok",false) and historical.get("historical_paced",false) and Dynamic.verify(historical) and historical.total_q==E.PACED_QUARTERS[i],"Exact released paced Expert debit "+route+str(historical.get("total_q",-1)))
		require(current.get("ok",false) and Dynamic.verify(current) and not current.has("historical_paced"),"Exact current Expert remains independently authored "+route)
		rows+=1
		var dense:=D.compile(route,"%016x"%seed.enemy,true,true,false,true)
		var active:=D.compile(route,"%016x"%seed.enemy,true,true)
		require(dense.get("ok",false) and dense.get("historical_paced",false) and D.verify(dense) and dense.total_q==R.PACED_EXPERT_QUARTERS[i],"Exact released paced Expert Bullet debit "+route+str(dense.get("total_q",-1)))
		require(active.get("ok",false) and D.verify(active) and not active.has("historical_paced"),"Exact current dense remains independently verified "+route)
		rows+=1
	require(not D.compile("orbital_defense","0000000000000001",false,false,false,true).get("ok",false),"Historical Expert pace cannot mint Normal")
	print("V12 historical paced sources=%d failures=%d"%[rows,failures]);quit(int(failures>0))
