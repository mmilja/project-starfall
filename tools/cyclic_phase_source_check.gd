extends SceneTree
# Diagnostic cross-check: actual reconstructed source envelopes use the same
# typed Godot verifier as synthetic contracts. This does not grant campaign
# selection or claim geometry for un-reconstructed source rows.
const Proof:=preload("res://combat/strategy/cyclic_pressure_proof.gd")

func option(name:String,default_value:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="):return arg.trim_prefix(name+"=")
	return default_value

func source_for(row:Dictionary,h:Dictionary,actors:Dictionary)->StringName:
	var id:=String(h.id)
	if id.begins_with("rail:"):return StringName(row.rails[int(id.get_slice(":",1))])
	if id.begins_with("curve:"):return StringName(row.curves[int(id.get_slice(":",1))])
	if id.begins_with("tether:"):return StringName(row.tethers.get(id.get_slice(":",1),""))
	var best:=""
	for actor in actors:
		if (id==actor or id.begins_with(String(actor)+":")) and String(actor).length()>best.length():best=actor
	return StringName(best)

func _initialize()->void:
	var requested:PackedStringArray=option("--waves","r18_entry_sweep,r18_crossfire,r21_2_2").split(",")
	var path:=option("--source","")
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:quit(1);return
	var count:=0;var failures:=0
	while not file.eof_reached():
		var line:=file.get_line()
		if not line.begins_with("CYCLE CENSUS {"):continue
		var row:Dictionary=JSON.parse_string(line.trim_prefix("CYCLE CENSUS "))
		if not row.finite_geometry or (requested.size()>0 and requested[0]!="all" and row.wave not in requested):continue
		var actors:={};var minima:={};var hazards:Array=[]
		for actor in row.actors:
			actors[actor.id]=actor
			if not actor.returns.is_empty():
				minima[StringName(actor.id)]={"minimum":int(actor.returns.period_ticks),"first_completed":ceili(float(actor.start)*60)+int(actor.returns.period_ticks)-int(actor.returns.return_ticks)}
		for h in row.hazards:
			var id:=source_for(row,h,actors)
			if not id.is_empty() and not actors.has(String(id)):
				failures+=1;printerr("CYCLE PHASE no actual source ",row.wave," ",h.id);continue
			if id.is_empty() and not String(h.id).begins_with("rail:") and not String(h.id).begins_with("curve:"):
				failures+=1;printerr("CYCLE PHASE unmapped hazard ",row.wave," ",h.id);continue
			hazards.append({"id":StringName(h.id),"channel":StringName(h.channel),"span":Vector2i(int(h.span[0]),int(h.span[1])),"band":Vector2(float(h.band[0]),float(h.band[1])),"cue":int(h.cue),"closure":bool(h.closure),"independent":bool(h.independent),"source":id if minima.has(id) else &""})
		var result:=Proof.choose(hazards,minima)
		if not result.ok:failures+=1
		print("CYCLE PHASE ACTUAL "+JSON.stringify({"route":row.route,"wave":row.wave,"mode":row.mode,"result":result}))
		count+=1
	print("CYCLE PHASE SUMMARY count=",count," failures=",failures)
	quit(int(failures>0 or count==0))
