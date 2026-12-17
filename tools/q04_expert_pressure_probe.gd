extends "s19_strategy_rank_matrix_smoke.gd"
## Local Q04 scouting probe; does not change sources.
func q01_play(scene:Sortie, mouse:bool, rank:int)->Dictionary:
	var waves:=scene._waves
	var measurements:Dictionary={}
	var observe:=func(_scene:Sortie,_tick:int):
		for a in waves.live_enemies:
			var armored:bool=a.spawn.expert_defense_cycles>0
			var evasive:=String(a.route.get("variant_id") if a.route.get("variant_id")!=null else "").begins_with("rook_")
			var commanded:bool=a.command_first_at>=0.0
			if not armored and not evasive and not commanded:continue
			var id:String="%d:%s"%[a.serial,a.spawn.id]
			if not measurements.has(id):
				measurements[id]={"wave":scene.encounter.waves[waves.wave_index].id,"actor":a.spawn.id,"armored":armored,"lateral":evasive,"commanded":commanded,"cycles":0,"open_ticks":0,"closed_ticks":0,"hits_in_open":0,"hits":0}
			var row:Dictionary=measurements[id]
			row.commanded=row.commanded or commanded
			row.cycles=maxi(a.expert_defense_commits,row.cycles)
			if armored and a.position.y>=0.0:
				if waves.core_is_open(a):row.open_ticks+=1
				else:row.closed_ticks+=1
	var hit:=func(_wave:int,id:StringName,serial:int):
		var key:="%d:%s"%[serial,id]
		if not measurements.has(key):return
		var m:Dictionary=measurements[key]
		m.hits+=1
		if m.armored and waves.live_enemies.any(func(a):return a.serial==serial and waves.core_is_open(a)):m.hits_in_open+=1
	waves.authored_enemy_hit.connect(hit)
	var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,&"",observe)
	waves.authored_enemy_hit.disconnect(hit)
	row["q04_actors"]=measurements.values()
	return row
