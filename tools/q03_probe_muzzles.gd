extends "s19_strategy_rank_matrix_smoke.gd"

func q01_play(scene:Sortie, mouse:bool, rank:int)->Dictionary:
	var named:Dictionary={}
	var scoped:Dictionary={}
	var lanes:=func(_at:Vector2):
		var source:=scene._threats.emitting_source
		if source==null:return
		var id:=String(source.authored_id)
		var wave:=String(scene.encounter.waves[scene._waves.wave_index].id)
		if id.begins_with(wave):
			var key:=wave+"/"+id
			named[key]=int(named.get(key,0))+1
	var linked:=func(id:StringName,_at:Vector2,_time:float):
		var wave:=String(scene.encounter.waves[scene._waves.wave_index].id)
		scoped[wave+"/"+String(id)]=int(scoped.get(wave+"/"+String(id),0))+1
	scene._threats.lane_fired.connect(lanes)
	scene._waves.linked_fired.connect(linked)
	var row:=super.q01_play(scene,mouse,rank)
	row["q03_muzzles"]=named
	row["q03_linked"]=scoped
	scene._threats.lane_fired.disconnect(lanes)
	scene._waves.linked_fired.disconnect(linked)
	return row
