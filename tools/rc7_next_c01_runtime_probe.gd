extends "rc7_combat_feedback_capture.gd"
## Optional matched current runtime diagnostic. Actual visible cues, no
## balance adjustment, synthetic attack, or new qualification authority.
const GravityPath := preload("res://combat/encounters/gravity_curve.gd")
const ProfileCatalog := preload("res://profile/sector_catalog.gd")
const ROUTES := ["event_horizon", "final_armada"]
class RouteCandidate extends FlightRoute:
	func position_at(seconds:float)->Vector2:
		var positions:=points
		var count:=positions.size()
		if count==1:return positions[0]
		var progress:=clampf(seconds/travel_seconds,0.0,1.0)*(count-1)
		var segment:=mini(floori(progress),count-2)
		return positions[segment].lerp(positions[segment+1],progress-segment)

class DynamicPreview extends GravityPath:
	var offset:=Vector2.ZERO
	func preview()->PackedVector2Array:
		var points:=super.preview()
		points[0]+=offset
		return points

var curve_rows:Array[Dictionary]=[]
var route_rows:Array[Dictionary]=[]
var memo:Dictionary={}
var curve_checks:=0
var route_checks:=0
var native_candidate:=false

func preview_candidate(cue:GravityPath)->PackedVector2Array:
	if native_candidate:return cue.call("_warning_preview")
	# Diagnostic-only model of one per-cue cosmetic path; never retained
	# beyond actual visible cue lifetime. Public preview remains independent.
	var id:=cue.get_instance_id()
	var cached:Dictionary=memo.get(id,{})
	if cached.is_empty() or cached.origin!=cue.origin or cached.mirror!=cue.mirrored:
		cached={"origin":cue.origin,"mirror":cue.mirrored,"points":cue.preview()}
		memo[id]=cached
	return cached.points.duplicate()

func time_route(route:FlightRoute)->void:
	var candidate:=RouteCandidate.new();candidate.points=route.points.duplicate();candidate.travel_seconds=route.travel_seconds
	# All real 60 Hz samples, including both clamped boundaries. Preserve
	# exact original angle/interpolation arithmetic, not approximate vectors.
	var count:=maxi(1,ceili(route.travel_seconds*60.0))
	var samples:Array[float]=[]
	for i in range(-1,count+2):samples.append(float(i)/60.0)
	var results:Array[PackedVector2Array]=[]
	var times:Array[int]=[]
	for alternate:bool in [false,true,true,false]:
		var tested:FlightRoute=candidate if alternate else route
		var values:=PackedVector2Array();values.resize(samples.size())
		var t:=Time.get_ticks_usec()
		for i in samples.size():values[i]=tested.position_at(samples[i])
		times.append(Time.get_ticks_usec()-t)
		results.append(values)
	check(results[0]==results[1] and results[0]==results[2] and results[0]==results[3],"Exact real route sample parity "+str(route.id))
	route_checks+=samples.size()*2
	route_rows.append({"route":str(route.id),"samples":samples.size(),"times":times})

func observe_curves(scene:Sortie)->void:
	var seen:Dictionary={};var identities:Dictionary={};var hits:=0;var calls:=0;var prior:Dictionary={};var times:Array[int]=[0,0,0,0];var orders:Array[int]=[0,0]
	var committed:Array[Dictionary]=[]
	var on_curve:=func(cue:GravityPath):committed.append({"origin":str(cue.origin),"mirror":cue.mirrored,"position0":str(cue.position_at(0.0)),"position_end":str(cue.position_at(GravityPath.DURATION)),"clock":scene.run.elapsed_time})
	scene._waves.curve_launched.connect(on_curve)
	for tick in 24000:
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		var visible:=scene._waves.visible_curve_warnings()
		var active:Dictionary={}
		for cue:GravityPath in visible:
			var id:=cue.get_instance_id();active[id]=true
			if not seen.has(id):seen[id]=0;identities[id]=[str(cue.origin),cue.mirrored]
			var key:=[cue.origin,cue.mirrored]
			var stable:bool=prior.get(id,[])==key
			if stable:hits+=1
			prior[id]=key
			var order:int=calls%2;var baseline:PackedVector2Array;var candidate:PackedVector2Array
			var t:=Time.get_ticks_usec()
			if order==0:
				baseline=cue.preview();times[0]+=Time.get_ticks_usec()-t;t=Time.get_ticks_usec();candidate=preview_candidate(cue);times[1]+=Time.get_ticks_usec()-t
			else:
				candidate=preview_candidate(cue);times[2]+=Time.get_ticks_usec()-t;t=Time.get_ticks_usec();baseline=cue.preview();times[3]+=Time.get_ticks_usec()-t
			orders[order]+=1;calls+=1;seen[id]+=1;curve_checks+=1
			check(candidate==baseline and baseline.size()==91 and baseline[0]==cue.position_at(0.0) and baseline[-1]==cue.position_at(GravityPath.DURATION),"Live exact visible cue geometry")
			if seen[id]==1:
				# Caller copy must not contaminate the next visual read.
				candidate[0]+=Vector2(1,1)
				check(preview_candidate(cue)==baseline,"Packed path copy retains original cached geometry")
		for id in memo.keys():
			if not active.has(id):memo.erase(id)
		if seen.size()>=4 and hits>=240:break
	release_controls(scene)
	scene._waves.curve_launched.disconnect(on_curve)
	memo.clear();curve_rows.append({"route":scene.sector_id,"calls":calls,"unchanged_key_frames":hits,"distinct_cues":seen.size(),"times_us":times,"orders":orders,"commits":committed,"elapsed":scene.run.elapsed_time,"alive":scene.run.is_alive(),"terminal":scene._terminal!=null,"source":scene.private_strategy_manifest().source_signature})

# Separate original Expert Horizon boss-scene fixture, advanced by its
# actual phase method at 60 Hz. No invented attack or altered phase timing.
# This is a boss fixture, not a second claimed campaign completion.
func observe_boss_fixture()->void:
	var boss:Node2D=(load("res://combat/expert_horizon_warden.tscn") as PackedScene).instantiate()
	var before:Dictionary=root.get_node("LocalProfile").profile.duplicate(true)
	root.add_child(boss)
	var launches:Array[Dictionary]=[]
	boss.curve_launched.connect(func(cue:GravityPath):
		launches.append({"anchor":str(cue.threat_source.launch_anchor),"time":cue.threat_source.committed_at,"path":str(cue.preview()),"mirror":cue.mirrored,"source":str(cue.threat_source.authored_id)}))
	var prior:Dictionary={};var time_rows:Dictionary={"changed":[0,0,0,0],"stable":[0,0,0,0]};var counts:Dictionary={"changed":0,"stable":0};var frames_seen:=0
	for tick in 900:
		boss.run.advance(STEP);boss.advance_pattern(STEP)
		var cue:GravityPath=boss.preview
		if cue!=null:
			var id:=cue.get_instance_id();var key:=[cue.origin,cue.mirrored]
			var bucket:="stable" if prior.get(id,[])==key else "changed"
			var order:int=int(counts[bucket])%2
			var t:=Time.get_ticks_usec();var original:PackedVector2Array;var candidate:PackedVector2Array
			if order==0:
				original=cue.preview();time_rows[bucket][0]+=Time.get_ticks_usec()-t;t=Time.get_ticks_usec();candidate=preview_candidate(cue);time_rows[bucket][1]+=Time.get_ticks_usec()-t
			else:
				candidate=preview_candidate(cue);time_rows[bucket][2]+=Time.get_ticks_usec()-t;t=Time.get_ticks_usec();original=cue.preview();time_rows[bucket][3]+=Time.get_ticks_usec()-t
			counts[bucket]+=1;prior[id]=key;frames_seen+=1
			check(candidate==original and original[0]==cue.position_at(0.0) and original[-1]==cue.position_at(GravityPath.DURATION),"Real moving boss cue geometry through lock")
			for k in memo.keys():
				if k!=id:memo.erase(k)
		if boss.cycles>=2:break
	check(boss.cycles==2 and launches.size()==4 and int(counts.changed)>50 and int(counts.stable)>50,"Both moving mirrored support and independent cue cycles exercised")
	check(root.get_node("LocalProfile").profile==before,"Boss-only diagnostic did not alter live profile")
	print("NEXT RUNTIME BOSS "+JSON.stringify({"frames":frames_seen,"counts":counts,"times_us":time_rows,"launches":launches,"proof":boss.proof(),"failures":failures}))
	memo.clear();boss.queue_free();await process_frame

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected current exact isolated exported PCK"):quit(2);return
	native_candidate=OS.get_cmdline_user_args().has("--candidate")
	if not check(native_candidate==GravityPath.new(false).has_method("_warning_preview"),"Correct baseline/candidate visual path implementation"):quit(2);return
	if OS.get_cmdline_user_args().has("--boss-warning-only"):
		await observe_boss_fixture();quit(int(not failures.is_empty()));return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	root.size=Vector2i(720,960);live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual historical fixture"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true);save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	# Broad exact authored route samples before natural runtime entry.
	for row in ProfileCatalog.new().sectors.values():
		for r:FlightRoute in row.encounter.routes:time_route(r)
	for route:String in ROUTES:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		for r:FlightRoute in scene.encounter.routes:time_route(r)
		observe_curves(scene)
		await leave(scene)
		if not failures.is_empty():break
	check(sources.size()==ROUTES.size(),"Both real routes entered and source roots verified")
	var total_calls:=0
	for row in curve_rows:total_calls+=int(row.calls)
	check(total_calls>100,"Genuine live warning coverage (do not manufacture cues)")
	# Exact visual path parity controls on a mutable independent cue, not a
	# replacement for naturally observed actual source coverage above.
	var changed:=GravityPath.new(false)
	for point:Vector2 in [Vector2(216,220),Vector2(200.125,232.5),Vector2(688,422),Vector2(216,220)]:
		changed.origin=point
		for mirror:bool in [false,true,false]:
			changed.mirrored=mirror
			var expected:=changed.preview();var observed:=preview_candidate(changed)
			check(expected==observed,"Exact path after moving origin or mirroring")
			observed[0]=Vector2.ZERO
			check(preview_candidate(changed)==expected,"Geometry copy cannot stale cached path")
			curve_checks+=2
	if native_candidate:
		var overridden:=DynamicPreview.new(false)
		var initial:PackedVector2Array=overridden.call("_warning_preview")
		overridden.offset=Vector2(7,3)
		check(overridden.call("_warning_preview")==overridden.preview() and overridden.call("_warning_preview")!=initial,"Unknown subclass uses fresh dynamic preview")
		curve_checks+=1
	memo.clear()
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha)
	check(unchanged,"Actual isolated profile/source unchanged")
	print("NEXT RUNTIME CURVES "+JSON.stringify({"sources":sources,"curves":curve_rows,"path_checks":curve_checks,"profile_unchanged":unchanged,"failures":failures}))
	print("NEXT RUNTIME ROUTES "+JSON.stringify({"rows":route_rows,"sample_checks":route_checks,"failures":failures}))
	await finish();quit(int(not failures.is_empty()))
