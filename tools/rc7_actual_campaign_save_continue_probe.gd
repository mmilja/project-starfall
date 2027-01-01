extends "rc7_l42_four_modes_smoke.gd"
## Genuine full Normal Orbital source, actual bank failure/retry/save and
## physical Continue. Existing careful reference pilot, no fixture victory.
var ui_checks:=0
const SCALES:=[100,125,150,175]
const SIZES:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check_ui(ok:bool,tag:String)->void:
	ui_checks+=1;check(ok,"ACTUAL SAVE CONTINUE "+tag)
func input(controller:bool,accept:bool=true)->void:
	for down in [true,false]:
		var e:InputEvent
		if controller:
			e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A if accept else JOY_BUTTON_DPAD_DOWN
		else:
			e=InputEventKey.new();e.keycode=KEY_ENTER if accept else KEY_TAB;e.physical_keycode=e.keycode
		e.pressed=down;Input.parse_input_event(e);await process_frame
	await frames()
func action(button:Button,controller:bool)->void:
	check_ui(button!=null and button.is_visible_in_tree() and not button.disabled,"Actual action available")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus();await frames();await input(controller)
func caption_fits(button:Button)->bool:
	var n:float=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+button.get_theme_stylebox("normal").get_minimum_size().x
	if button.icon!=null:n+=button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
	return button.size.x>=n-1.0 and root.get_visible_rect().grow(1.0).encloses(button.get_global_rect())
func inspect(scene:Sortie,store:Node,banked:bool,original:Dictionary,bytes:PackedByteArray)->void:
	var title:=scene.get_node("%ResultTitle") as Label
	var copy:=scene.get_node("%FinalScore") as Label
	var save:=scene.get_node("%SaveRetry") as Button
	var next:=scene.get_node("%NextSector") as Button
	var retry:=scene.get_node("%RetryButton") as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	var progress:=copy.get_parent().get_node("ResultsProgress") as ScrollContainer
	var primary:=next if banked else save
	var opposite:=save if banked else next
	var tag:="%d/%s"%[scene.get_node("/root/LocalProfile").profile.settings["UI scale"],"banked" if banked else "pending"]
	check_ui(scene._defeat_menu.visible and title.text=="Sector cleared" and scene._victory_saved==banked and scene._terminal.outcome==Terminal.Outcome.VICTORY,"Successful source result state "+tag)
	check_ui(primary.visible and not opposite.visible and retry.visible==banked and back.visible==banked and primary.has_focus(),"Only appropriate fixed actions and default focus "+tag)
	check_ui(caption_fits(primary) and (not banked or (caption_fits(retry) and caption_fits(back))),"Actual fixed actions fit "+tag)
	check_ui(("Progress saved" if banked else "Not saved yet") in copy.text,"Visible save truth "+tag)
	check_ui(progress.get_global_rect().size.y>0.0 and root.get_visible_rect().grow(1.0).encloses(progress.get_global_rect()),"Actual result detail viewport reachable "+tag)
	check_ui(store.profile==original and FileAccess.get_file_as_bytes(Scope.campaign_path())==bytes,"Reading result preserves exact permanent profile "+tag)
	# Reward disclosure is presentation-only; the actual bank status has no
	# fabricated record, and a pending reward must never be shown as unlocked.
	for id in scene._core_record_probe_snapshot.get("rewards",[]):
		var row:=progress.find_child("Result_"+String(id),true,false)
		check_ui(row!=null,"Actual source reward has result row "+String(id)+" "+tag)
		if row==null:continue
		var label:=row.get_child(1) as Label
		check_ui(("Unlocked" if banked else "Pending save") in label.text or ("Already owned" in label.text and id in scene._core_campaign_owned),"Actual reward status matches bank "+String(id)+" "+tag)
	print("SAVE CONTINUE RESULT ",tag," action=",primary.text," rect=",primary.get_global_rect()," retry=",retry.get_global_rect()," back=",back.get_global_rect()," progress=",progress.get_global_rect()," viewport=",root.get_visible_rect()," focus=",primary.has_focus())
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	var target_scale:=100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scale="):target_scale=int(arg.trim_prefix("--scale="))
	if target_scale not in SCALES:quit(2);return
	var scale_index:=SCALES.find(target_scale)
	root.size=SIZES[scale_index]
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var initial:Dictionary=live.profile.settings.duplicate(true)
	var settings:=initial.duplicate(true);settings["UI scale"]=target_scale
	check_ui(root.get_node("Access").save(settings),"Actual scale saved before entry")
	await frames()
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await action(menu.options.get_node("Campaign"),false)
	await action(menu.options.get_node("StartNormalRouteQualification"),scale_index%2==1)
	var session:Session=current_scene._normal_campaign
	session._diagnostic_seed=Seed.derive("%032x"%1501,Seed.NORMAL)
	await action(current_scene.options.get_node("LaunchLiveRoute"),scale_index%2==0)
	var scene:=current_scene as Sortie
	await quiet(scene)
	check_ui(proof(scene,Dynamic.NormalRecipes[Session.CHAIN[0]]) and scene._normal_campaign==session and scene.run.primary_tier==3,"Actual Normal source and rank")
	var prior:Dictionary=store.profile.duplicate(true)
	var valid_path:String=store.save_path
	var prior_bytes:=FileAccess.get_file_as_bytes(valid_path)
	# Actual invalid destination, inside the existing isolated candidate
	# identity. No grant, receipt editing, fake clear or injected save failure.
	store.save_path="user://c16-probe/rc2/nonexistent-cycle08-folder/result.save"
	var row:=await actual(scene,false)
	await frames()
	print("ACTUAL SOURCE FINISH ",JSON.stringify(row))
	check_ui(row.clear and row.seconds>=120 and scene.run.is_alive() and not scene._victory_saved and row.source_q==row.settled_q and not scene._core_record_probe_snapshot.is_empty() and not Session.unlocked(store,Session.CHAIN[1]),"Genuine full paid source finished, persistence did not bank unlock")
	if not row.clear or scene._core_record_probe_snapshot.is_empty():
		quit(1);return
	var snapshot:Dictionary=scene._core_record_probe_snapshot
	var frozen:Array=[scene.run.elapsed_time,scene.run.primary_tier,scene.run.score,scene.run.passive_shields,scene.run.missile_charges]
	await inspect(scene,store,false,prior,prior_bytes)
	check_ui(scene._core_record_probe_snapshot==snapshot and [scene.run.elapsed_time,scene.run.primary_tier,scene.run.score,scene.run.passive_shields,scene.run.missile_charges]==frozen,"Pending result stays frozen")
	# Actual acceptance while still invalid must remain pending with no bank.
	await input(scale_index%2==1)
	check_ui(scene.get_node("%SaveRetry").has_focus() and not scene._victory_saved and store.profile==prior and FileAccess.get_file_as_bytes(valid_path)==prior_bytes,"Controller Retry Save failure remains pending")
	store.save_path=valid_path
	await input(scale_index%2==0)
	check_ui(scene._victory_saved and Session.unlocked(store,Session.CHAIN[1]) and scene.get_node("%NextSector").has_focus(),"Keyboard Retry Save banks authentic result and unlocks next sector")
	var banked:Dictionary=store.profile.duplicate(true)
	var banked_bytes:=FileAccess.get_file_as_bytes(valid_path)
	var receipt:Dictionary=banked.get(Records.KEY,{}).get("modes",{}).get("normal",{}).get("campaign",{}).get(Session.CHAIN[0],{})
	var strategy:Dictionary=scene.private_strategy_manifest()
	check_ui(not receipt.is_empty() and receipt.get("strategy_source",{}).get("source")==strategy.source_signature and receipt.get("strategy_source",{}).get("total_q")==strategy.total_q and banked_bytes!=prior_bytes,"Actual persisted exact source receipt")
	await inspect(scene,store,true,banked,banked_bytes)
	check_ui([scene.run.elapsed_time,scene.run.primary_tier,scene.run.score,scene.run.passive_shields,scene.run.missile_charges]==frozen,"Saved result stays frozen")
	var expected:int=maxi(6,row.end_tier)
	var witness:WeakRef=weakref(scene)
	await input(scale_index%2==1)
	var next:=current_scene
	check_ui(witness.get_ref()==null and next!=null and next._normal_campaign==session and next._core_campaign_route==Session.CHAIN[1],"Actual Controller Continue retires old sortie and opens same-session next Hangar")
	if next!=null and next.has_method("_normal_title"):
		var launch:=next.options.get_node("LaunchLiveRoute") as Button
		var preview:=next.options.find_child("PreviewWeaponTier",true,false) as SpinBox
		var source:=next.find_child("FitSource",true,false) as OptionButton
		check_ui(source.has_focus() and caption_fits(launch) and not launch.disabled and int(preview.value)==expected and "entry T%d / 20"%expected in next.options.get_node("FitStatus").text,"Next actual Hangar has truthful carried entry, normal source focus and visible launch, no auto-start")
	check_ui(store.profile==banked and FileAccess.get_file_as_bytes(valid_path)==banked_bytes and not Session.unlocked(store,Session.CHAIN[2]),"Continue alone banks nothing further")
	check_ui(root.get_node("Access").save(initial),"Restore only generated isolated settings")
	check_ui(live.profile==untouched,"Live settings/profile restored")
	await close_scene(current_scene);store.free()
	print("ACTUAL CAMPAIGN SAVE CONTINUE scale=",target_scale," ui_checks=",ui_checks," failures=",failures," full_source_q=",row.source_q," seconds=",row.seconds," carried_tier=",expected)
	quit(int(failures>0))
