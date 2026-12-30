extends SceneTree
## Separate deterministic actual-route teardown witness. The existing S09
## mandatory test remains unchanged. This uses a real nonbanking packet
## admission to lock source identity between immediate and drained runs.
const Scope:=preload("res://rc/private_scope.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Encounter:=preload("res://rc/encounter_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Sortie:=preload("res://combat/sortie.gd")
const ROUTE:="orbital_defense"
const SEED:=7
var failures:=0
var rows:Array[Dictionary]=[]
var drained:=false

func _initialize()->void:
	drained="--drained" in OS.get_cmdline_user_args()
	call_deferred("verify")

func check(ok:bool,label:String)->bool:
	if not ok:
		failures+=1
		printerr("C06 MATCHED FAIL ",label)
	return ok

func disk_facts(live:Node)->Dictionary:
	var facts:Dictionary={}
	for p:String in [live.save_path,Scope.settings_path(),Scope.campaign_path()]:
		facts[p]={"exists":FileAccess.file_exists(p),"sha":FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""}
	return facts

func route(mode:String)->void:
	var lab:Node=Lab.fresh()
	if not check(lab!=null,"Actual isolated Lab "+mode):return
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var profile:Dictionary=lab.profile.duplicate(true)
	var offer:Dictionary=Encounter.preview(mode,ROUTE,SEED)
	if not check(not offer.is_empty() and not offer.rows.is_empty(),"Actual deterministic source preview "+mode):lab.free();return
	var selected:Dictionary=offer.rows[0]
	var spec:Dictionary=Encounter.choose_preview(offer,mode,ROUTE,SEED,selected.wave)
	var rank:int=8 if "Expert" in mode else 3
	var scene:Sortie=Lab.mount_encounter_spec(lab,rank,Fit.current_draft(lab),spec) as Sortie
	if not check(scene!=null,"Actual mounted exact Lab packet "+mode):lab.free();return
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var manifest:Dictionary=scene.private_strategy_manifest()
	check(manifest.get("ok",false) and manifest.get("source_signature","")==spec.signature and scene._waves.budget!=null and scene._manifest_recovery!=null,"Actual deterministic source and migrated recovery "+mode)
	check(scene.is_private_lab() and lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual isolated nonbanking profile "+mode)
	var slots:Array[Dictionary]=[]
	var weak_players:Array[WeakRef]=[]
	for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		slots.append({"node":String(player.name),"playing":player.playing,"bus":String(player.bus),
			"volume_db":player.volume_db,"stream":player.stream.resource_path if player.stream!=null else "",
			"stream_type":player.stream.get_class() if player.stream!=null else ""})
		weak_players.append(weakref(player) as WeakRef)
	var row:Dictionary={"mode":mode,"route":ROUTE,"seed":spec.seed,"packet":selected.wave,"receipt":selected,
		"source":manifest.get("source_signature",""),"total_q":manifest.get("total_q",0),
		"profile":Pacing.signature(lab.profile),"rank":rank,"audio_slots":slots}
	# Actual reproduction uses the same immediate ordering as S09.
	# Candidate modifies only the test's cleanup, after all real assertions.
	if drained:
		for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			player.stop()
		for i in 3:await process_frame
		OS.delay_msec(75)
		for i in 2:await process_frame
		for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			player.stream=null
	else:
		for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			player.stop();player.stream=null
	var weak:WeakRef=weakref(scene)
	scene.queue_free();await process_frame
	check(weak.get_ref()==null and weak_players.all(func(ref:WeakRef)->bool:return ref.get_ref()==null),"Actual scene and players retired "+mode)
	check(lab.profile==profile and not FileAccess.file_exists(lab.save_path),"No Lab save or profile mutation during audio retirement "+mode)
	lab.free()
	rows.append(row)

# An explicit source scene starts deferred PrivateCoreBoot after SceneTree
# _initialize. Wait for the ordinary fresh campaign file and real title
# before measuring nonbanking practice; never include startup in the
# before/after witness. Retire only that title's own audio in both variants
# so title mixer activity cannot masquerade as an encounter teardown leak.
func settle_explicit_source_boot()->bool:
	if not Scope.editor_requested():return true
	for i in 120:
		await process_frame
		if FileAccess.file_exists(Scope.campaign_path()) and is_instance_valid(current_scene) and current_scene.has_method("_private_open"):break
	var title:Node=current_scene
	if not check(FileAccess.file_exists(Scope.campaign_path()) and is_instance_valid(title) and title.has_method("_private_open") and is_instance_valid(root.get_node_or_null("PrivateCoreBoot")),"Actual deferred source title/campaign boot settled"):return false
	var players:Array[Node]=title.find_children("*","AudioStreamPlayer",true,false)
	for p:Node in players:
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for p:Node in players:
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stream=null
	players.clear()
	var weak:WeakRef=weakref(title)
	title.queue_free()
	await process_frame
	await process_frame
	return check(weak.get_ref()==null,"Only ordinary source title retired before audio witness")

func verify()->void:
	if not check(Scope.valid(),"Explicit isolated source scope"):quit(1);return
	var live:Node=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true)
	var startup_before:Dictionary=disk_facts(live)
	if not await settle_explicit_source_boot():quit(1);return
	var before:Dictionary=disk_facts(live)
	check(live.profile==profile and before[live.save_path]==startup_before[live.save_path] and before[Scope.settings_path()]==startup_before[Scope.settings_path()],"Deferred source boot leaves live profile/settings bytes unchanged")
	for mode:String in Lab.DISPLAY_MODES:
		await route(mode)
	var unchanged:bool=live.profile==profile and disk_facts(live)==before
	check(unchanged and rows.size()==4,"Live profile and save bytes unchanged; all four actual routes")
	print("RC7 AUDIO C06 MATCHED ",JSON.stringify({"drained":drained,"routes":rows,
		"startup_before":startup_before,"profile_before":before,"profile_after":disk_facts(live),"profile_unchanged":unchanged,"failures":failures}))
	quit(int(failures>0))
