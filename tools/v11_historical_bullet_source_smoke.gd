extends SceneTree
const D:=preload("res://combat/pressure/bullet_campaign_library.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
const R:=preload("res://profile/full_bullet_records.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var rows:=0
	for mode in [0,1]:
		for i in 6:
			var route:String=R.Normal.CHAIN[i]
			var seed:=S.derive("%032x"%(900+i+100*mode),R.domain(R.MODES[mode]))
			var historic:=D.compile(route,"%016x"%seed.enemy,mode==1,false,mode==0)
			require(historic.get("ok",false) and D.verify(historic) and historic.total_q==R.QUARTERS[mode][i] and historic.get("historical_normal",false)==(mode==0),"Exact released unstrategic density price "+route)
			if mode==0:
				var active:=D.compile(route,"%016x"%seed.enemy,false,false)
				require(active.get("ok",false) and D.verify(active) and not active.has("historical_normal"),"Current dense source remains independently verified "+route)
				if i==1:require(active.total_q>historic.total_q and active.base.source_signature!=historic.base.source_signature,"Historical Dead Colony cannot inherit current industrial models")
			rows+=1
	require(not D.compile("orbital_defense","0000000000000001",true,false,true).get("ok",false),"Historical Normal cannot admit Expert")
	print("V11 historical Bullet rows=%d failures=%d"%[rows,failures]);quit(int(failures>0))
