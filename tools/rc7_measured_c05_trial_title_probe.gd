extends SceneTree
## Optional matched resident-title and historical fixture construction witness.
## Do not infer native startup performance from this headless measurement.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const FIXTURE_SHA:="183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
const TRIAL_PATH:="res://combat/encounters/thread_core_fixture.tres"
func _initialize()->void:call_deferred("run")
func run()->void:
	var t:=Time.get_ticks_usec()
	var store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not Scope.cyclic_active() or FileAccess.get_sha256(fixture)!=FIXTURE_SHA:
		printerr("Exact exported cyclic pack and pinned fixture required");store.free();quit(2);return
	store.profile=store._read_valid(fixture)
	if store.profile.is_empty():
		printerr("Valid generated profile required");store.free();quit(2);return
	var live:=root.get_node("LocalProfile")
	var live_before:Dictionary=live.profile.duplicate(true)
	var save_existed:=FileAccess.file_exists(store.save_path)
	var save_sha:=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var profile:Dictionary=store.profile.duplicate(true)
	Route.open_normal_title(self,store);await scene_changed
	for i in 4:await process_frame
	var mem:=Performance.get_monitor(Performance.MEMORY_STATIC)
	var objects:=Performance.get_monitor(Performance.OBJECT_COUNT)
	var resources:=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	var cached:=ResourceLoader.has_cached(TRIAL_PATH)
	var title_usec:=Time.get_ticks_usec()-t
	var trials:Script=load("res://combat/trial_catalog.gd")
	var sig:Script=load("res://combat/pressure/hardening_pacing.gd")
	var invalid:Variant=trials.encounter_for("not_a_trial")
	var after_invalid:=ResourceLoader.has_cached(TRIAL_PATH)
	var first:CombatEncounter=trials.encounter_for("thread_the_gap")
	var second:CombatEncounter=trials.encounter_for("thread_the_gap")
	var hash:String=sig.signature(first)
	var second_hash:String=sig.signature(second)
	first.waves[0].spawns[0].mine_duration=42.0
	var third:CombatEncounter=trials.encounter_for("thread_the_gap")
	var third_hash:String=sig.signature(third)
	var lazy:bool="--deferred-trial" in OS.get_cmdline_user_args()
	var unchanged:bool=store.profile==profile and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	var valid:bool=cached!=lazy and after_invalid!=lazy and ResourceLoader.has_cached(TRIAL_PATH) and invalid==null and not is_same(first,second) and not is_same(first.waves[0],second.waves[0]) and second.waves[0].spawns[0].mine_duration==0.8 and hash==second_hash and hash==third_hash and hash=="51a083880decbd14d517f4e8d0c48bee3ecb7c978e8eb56c53fe32594fa0c36b" and unchanged
	print("TRIAL TITLE "+JSON.stringify({"static_bytes":mem,"objects":objects,"resources":resources,"cached":cached,"after_invalid":after_invalid,"after_trial":ResourceLoader.has_cached(TRIAL_PATH),"title_usec":title_usec,"trial_hash":hash,"profile_unchanged":unchanged,"valid":valid}))
	current_scene.queue_free();await process_frame;store.free();quit(int(not valid))
