extends SceneTree
# Generator must not replace hard source proof; alternating closures are
# solvable only with timed motion, while overlap, early cues, speed and
# reaction mutations must still be rejected by the original validator.
const L:=preload("res://combat/pressure/static_legality.gd")
const F:=Vector2(72,648)
const SPEED:=400.0
const RADIUS:=12.0
func hazard(id:StringName,from:int,to:int,band:Vector2,cue:int,closure:=true)->Dictionary:
	return {"id":id,"kind":&"rail","span":Vector2i(from,to),"band":band,"cue":cue,"independent":true,"closure":closure}
func data(hazards:Array,witnesses:Array)->Dictionary:
	return {"duration":420,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":0,"meaningful":[Vector2i(0,420)],"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]}
func _initialize()->void:
	var hazard_list:=[hazard(&"left",100,170,Vector2(0,390),45),hazard(&"right",275,335,Vector2(330,720),220)]
	var witnesses:=[]
	var failures:=0
	for ingress:float in [72.0,648.0]:
		var w:=L.find_witness(hazard_list,420,F,SPEED,RADIUS,ingress,360.0)
		if w.is_empty():failures+=1
		else:witnesses.append(w)
	if witnesses.size()!=2:printerr("L27 moving witness missing");quit(1);return
	var original:=data(hazard_list,witnesses)
	failures+=int(not L.validate(original,F,SPEED,RADIUS).ok)
	# Search caching is an optimization, not authority. Altering a returned
	# path must not alter another witness or bypass original validation.
	var cached:=L.find_witness(hazard_list,420,F,SPEED,RADIUS,72.0,360.0)
	failures+=int(cached!=L._find_witness_uncached(hazard_list,420,F,SPEED,RADIUS,72.0,360.0,false))
	cached.points.clear()
	failures+=int(L.find_witness(hazard_list,420,F,SPEED,RADIUS,72.0,360.0)!=witnesses[0])
	var changed:=hazard_list.duplicate(true);changed[0].band=Vector2(0,720)
	failures+=int(not L.find_witness(changed,420,F,SPEED,RADIUS,72.0,360.0).is_empty())
	# No possible horizontal fixed slot avoids both closures.
	for x in [72.0,216.0,360.0,504.0,648.0]:
		var stock:Array=[]
		for ingress in [72.0,648.0]:
			var end_tick:=15+ceili(absf(ingress-x)/SPEED*60)
			var points:=[Vector2(0,ingress),Vector2(15,ingress)]
			if end_tick>15:points.append(Vector2(end_tick,x))
			points.append(Vector2(420,x))
			stock.append({"ingress":&"left" if ingress==72.0 else &"right","start_band":Vector2(ingress,ingress),"end_band":Vector2(x,x),"points":points})
		failures+=int(L.validate(data(hazard_list,stock),F,SPEED,RADIUS).ok)
	var early:=original.duplicate(true);early.hazards[0].cue=99
	failures+=int(L.validate(early,F,SPEED,RADIUS).ok)
	var cap:=original.duplicate(true);cap.hazards.append(hazard(&"extra",100,170,Vector2(0,72),45))
	failures+=int(L.validate(cap,F,SPEED,RADIUS).ok)
	var impossible:=[hazard(&"all",100,170,Vector2(0,720),45)]
	failures+=int(not L.find_witness(impossible,420,F,SPEED,RADIUS,72.0,360.0).is_empty())
	var too_fast:=original.duplicate(true);too_fast.witnesses[0].points=[Vector2(0,72),Vector2(15,72),Vector2(16,648),Vector2(420,648)];too_fast.witnesses[0].end_band=Vector2(648,648)
	failures+=int(L.validate(too_fast,F,SPEED,RADIUS).ok)
	var reaction:=original.duplicate(true);reaction.witnesses[0].points=[Vector2(0,72),Vector2(1,78),Vector2(420,78)];reaction.witnesses[0].end_band=Vector2(78,78)
	failures+=int(L.validate(reaction,F,SPEED,RADIUS).ok)
	print("L27 moving witness audit: alternating closure both ingress; fixed lanes, insufficient cues, concurrency, impossible band, speed and reaction rejection; failures=",failures)
	quit(int(failures>0))
