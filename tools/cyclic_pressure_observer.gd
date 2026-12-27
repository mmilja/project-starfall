extends RefCounted
## Read-only fixed-step crowd/pressure observation. Actual physical sources
## are not the conservative admission proof's independently priced channels:
## report each metric separately, never infer cap utilization from bullets.
var waves:={}
var total:={"ticks":0,"visible_ship_ticks":0,"live_ship_ticks":0,"visible_bolt_ticks":0,"source_ticks":0,"peak_visible_ships":0,"peak_living_ships":0,"peak_visible_bolts":0,"peak_live_hazard_sources":0,"max_allowance":0}
func _source(sources:Dictionary,threat)->void:
	if threat==null:return
	sources["%s/%s/%s"%[threat.kind,threat.authored_id,threat.instance_serial]]=true
func _record(row:Dictionary,visible:int,live:int,bolts:int,sources:int,allowance:int)->void:
	for item in [["ticks",1],["visible_ship_ticks",visible],["live_ship_ticks",live],["visible_bolt_ticks",bolts],["source_ticks",sources]]:row[item[0]]=int(row.get(item[0],0))+int(item[1])
	for item in [["peak_visible_ships",visible],["peak_living_ships",live],["peak_visible_bolts",bolts],["peak_live_hazard_sources",sources],["max_allowance",allowance]]:row[item[0]]=maxi(int(row.get(item[0],0)),int(item[1]))
func sample(scene,_tick:int)->void:
	if scene._terminal!=null:return
	var d=scene._waves
	if d.wave_index>=d._encounter.waves.size():return
	var id:StringName=d._encounter.waves[d.wave_index].id
	var live:=0
	var visible:=0
	for actor in d.live_enemies:
		if actor.health<=0:continue
		live+=1
		if actor.visibility>0.0 and scene.field_rect.grow(actor.radius).has_point(actor.position):visible+=1
	var sources:={}
	var bolts:=0
	for bolt in scene._bolts:
		if scene.field_rect.grow(bolt.radius).has_point(bolt.position):
			bolts+=1
			_source(sources,bolt.threat_source)
	for mine in d.mines:
		if mine.active:_source(sources,mine.threat_source)
	var rail=d.current_rail()
	if rail!=null and d.rail_active(rail):sources["rail/%s"%d.rail_contact_slot(rail)]=true
	var age:float=scene.run.elapsed_time-d.belt.wave_started
	for tether in d.belt.tethers:
		if tether.committed and age>=tether.event.active_at() and age<tether.event.ends_at():sources["tether/%s"%tether.event.id]=true
	for beam in scene._demo_beams:
		if not beam.spent:_source(sources,beam.source)
	for obj in scene._demo_secondaries:
		if not obj.spent:_source(sources,obj.source)
	# Body contact sources already near the player line: this is a measured
	# contact opportunity, not a prediction of intent or a global ship cap.
	for actor in d.live_enemies:
		var sweep:bool=actor.definition.behavior==EnemyDefinition.Behavior.WRAITH
		var dive:bool=actor.definition.behavior==EnemyDefinition.Behavior.NEEDLE and scene.run.elapsed_time>=actor.next_attack_at and scene.run.elapsed_time<=actor.next_attack_at+actor.spawn.dive_seconds
		if (sweep or dive) and not actor.dive_contact and not actor.returning() and actor.health>0 and actor.visibility>=1.0 and absf(actor.position.y-scene._ship.position.y)<=actor.radius+12.0 and scene.field_rect.grow(actor.radius).has_point(actor.position):
			sources["body/%d"%actor.serial]=true
	if not waves.has(id):waves[id]={}
	var allowance:int=d.cycle_pressure_allowance if d._cyclic_flights else 0
	_record(waves[id],visible,live,bolts,sources.size(),allowance)
	_record(total,visible,live,bolts,sources.size(),allowance)
func report()->Dictionary:
	return {"metric":"observed physical sources, not certified hazard channel count","total":total,"waves":waves}
