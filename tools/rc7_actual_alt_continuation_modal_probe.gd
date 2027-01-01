extends "rc7_l42_four_modes_smoke.gd"
## Genuine full first stage in each alternate campaign; native Continue,
## carried draft, local edit/cancel/reopen and actual next-stage launch.
## The existing pre-completion deterministic-seed setup is not a completed
## Restart test. No campaign records are fabricated or prematurely banked.
const MODE_IDS:=["expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
const PANELS:=["ExpertJourneyBriefing","FullBulletBriefing","FullBulletBriefing"]
const LAUNCHES:=["LaunchExpertStage","LaunchFullBulletStage","LaunchFullBulletStage"]
const Carry:=preload("res://profile/campaign_rank_carry.gd")
var ui_checks:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check_ui(ok:bool,tag:String)->void:
	ui_checks+=1;check(ok,"ACTUAL ALT CONTINUATION "+tag)
func input(controller:bool,accept:bool=true)->void:
	for down in [true,false]:
		var e:InputEvent
		if controller:
			e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A if accept else JOY_BUTTON_B
		else:
			e=InputEventKey.new();e.keycode=KEY_ENTER if accept else KEY_ESCAPE;e.physical_keycode=e.keycode
		e.pressed=down;Input.parse_input_event(e);await process_frame
	await frames()
func action(button:Button,controller:bool)->void:
	check_ui(button!=null and button.is_visible_in_tree() and not button.disabled,"Actual action available")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus();await frames();await input(controller)
func key(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func choose_id(panel:Node,picker:OptionButton,id:String,controller:bool)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	check_ui(index>=0 and not picker.is_item_disabled(index),"Actual requested owned fitting admitted "+id)
	if index<0 or picker.is_item_disabled(index):return
	var scroll:=panel.find_child("HangarBodyScroll",true,false) as ScrollContainer
	scroll.ensure_control_visible(picker);await frames()
	await action(picker,controller)
	var popup:=picker.get_popup()
	check_ui(popup.visible,"Actual fitting popup opened")
	for step in range(picker.item_count+2):
		if popup.get_focused_item()==index:break
		if controller:
			for down in [true,false]:
				var e:=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_DPAD_DOWN;e.pressed=down
				Input.parse_input_event(e);await process_frame
		else:await key(KEY_DOWN)
	check_ui(popup.get_focused_item()==index,"Actual native popup highlight reached fitting")
	if popup.get_focused_item()!=index:return
	await input(controller)
	check_ui(not popup.visible and picker.get_selected_metadata()==id and picker.has_focus(),"Actual native fitting selection and focus")
func path_choice(panel:Node,path:String,controller:bool)->void:
	var picker:=panel.find_child("ExpertSecondaryPath",true,false) as OptionButton
	var card:VBoxContainer=picker.get_meta("path_cards")
	var action_button:=card.get_node("Choice"+path+"/Select"+path) as Button
	var scroll:=panel.find_child("HangarBodyScroll",true,false) as ScrollContainer
	scroll.ensure_control_visible(action_button);await frames()
	await action(action_button,controller)
	check_ui(picker.get_selected_metadata()==path,"Actual direct path card selects "+path)
func caption_fits(button:Button)->bool:
	var n:float=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+button.get_theme_stylebox("normal").get_minimum_size().x
	if button.icon!=null:n+=button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
	return button.size.x>=n-1.0 and root.get_visible_rect().grow(1.0).encloses(button.get_global_rect())
func actual_gear(panel:Node)->Dictionary:
	var result:Dictionary={}
	for slot in ["primary","secondary","utility"]:
		result[slot]=panel.find_child("ExpertFit"+slot.capitalize(),true,false).get_selected_metadata()
	return result
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	var index:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):index=MODE_IDS.find(arg.trim_prefix("--mode="))
	if index<0:quit(2);return
	var scales:=[125,150,175];var sizes:=[Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	root.size=sizes[index]
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var initial:Dictionary=live.profile.settings.duplicate(true)
	var settings:=initial.duplicate(true);settings["UI scale"]=scales[index]
	check_ui(root.get_node("Access").save(settings),"Actual scale saved before entry")
	await frames()
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	check_ui(store.save_profile(history)==OK,"Persist only generated validated historical profile")
	var career:Dictionary=store.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(store.save_path)
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await action(menu.options.get_node("Campaign"),false)
	await action(menu.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),index%2==1)
	await action(menu.options.get_node(OPENER_IDS[index]),index%2==0)
	var panel:Node=menu.get_node_or_null(PANELS[index])
	check_ui(panel!=null,"Actual mode Hangar opens")
	if panel==null:quit(1);return
	await choose_id(panel,panel.find_child("ExpertFitPrimary",true,false),"pulse_cannon",false)
	await choose_id(panel,panel.find_child("ExpertFitSecondary",true,false),"missile_burst",true)
	await choose_id(panel,panel.find_child("ExpertFitUtility",true,false),"engine_accelerator",false)
	# Intentionally choose a different secondary path than Equipped, so the
	# carried source is unambiguous in the actual next-stage Hangar.
	var selected_path:String="B" if Fit.current_draft(store).secondary_path=="A" else "A"
	await path_choice(panel,selected_path,true)
	await action(panel.find_child(LAUNCHES[index],true,false),index%2==1)
	var scene:=current_scene as Sortie;await quiet(scene)
	var journey:RefCounted=scene._expert_journey
	var origin:Dictionary=journey.origin()
	var mode:StringName=Seed.EXPERT if index==0 else (Seed.BULLET_CAMPAIGN if index==1 else Seed.EXPERT_BULLET_CAMPAIGN)
	var rank_offset:=1600 if index==0 else (1800 if index==1 else 1700)
	# Existing full-mode reference harness establishes the exact seeded
	# first attempt before any stage is completed. This is not a retry of
	# a completed stage or the blocked completed-Restart correction.
	scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%rank_offset,mode)
	scene.retry();await quiet(scene)
	var initial_fit:Dictionary=scene._expert_foundation._entry.fitting
	check_ui(scene.sector_id==Session.CHAIN[0] and origin.kind=="campaign" and origin.mode==MODE_IDS[index] and initial_fit.secondary_path==selected_path,"Actual same-mode current admitted source and changed fitting")
	var row:=await actual(scene,index%2==1);await frames()
	check_ui(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed() and journey.next_route(scene)==Session.CHAIN[1] and not journey.settled() and not scene._victory_saved,"Actual complete same-mode source yields next stage, no full campaign bank")
	if not scene.expert_diagnostic_completed():quit(1);return
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var rank:int=maxi((Carry.NORMAL_BASE if index==1 else Carry.EXPERT_BASE)[1],row.end_tier)
	var carried_draft:Dictionary=initial_fit.duplicate()
	for k in ["route","version","status"]:carried_draft.erase(k)
	var expected_next:Dictionary=Fit.inspect(store,Session.CHAIN[1],carried_draft,true).fit
	var cap:int=20 if index==1 else 30
	var onward:=scene.get_node("%NextSector") as Button
	var return_meta:Array=[store.get_meta("rc2_return_page",""),store.get_meta("rc2_return_focus","")]
	var result_copy:String=scene.get_node("%FinalScore").text
	check_ui(onward.has_focus() and caption_fits(onward) and onward.text=="Continue to Dead Colony" and not scene.get_node("%SaveRetry").visible and "save the full run" in result_copy,"Actual truthful first stage Result action")
	check_ui(store.profile==career and FileAccess.get_file_as_bytes(store.save_path)==bytes,"First stage result alone does not bank")
	for repeat in 2:
		await input(index%2==1)
		panel=scene.get_node_or_null(PANELS[index])
		check_ui(panel!=null and onward.focus_mode==Control.FOCUS_NONE and not scene.is_processing_unhandled_input(),"Actual native Continue opens modal and suspends completed underlay")
		if panel==null:quit(1);return
		var launch:=panel.find_child(LAUNCHES[index],true,false) as Button
		var back:=panel.find_child("Back",true,false) as Button
		var source:=panel.find_child("FitSource",true,false) as OptionButton
		var preview:=panel.find_child("PreviewWeaponTier",true,false) as SpinBox
		var status:=panel.find_child("FitStatus",true,false) as Label
		check_ui(source.has_focus() and source.get_selected_metadata()==-2 and actual_gear(panel)==initial_fit.gear and panel.find_child("ExpertSecondaryPath",true,false).get_selected_metadata()==selected_path,"Actual next Hangar defaults to exact carried fit")
		check_ui(caption_fits(launch) and caption_fits(back) and not launch.disabled and back.text=="Back to results" and int(preview.value)==rank and "entry T%d / %d"%[rank,cap] in status.text,"Actual next Hangar carried entry truth and fixed actions")
		if repeat==0:
			await path_choice(panel,"B" if selected_path=="A" else "A",false)
			var compare:=panel.find_child("CompareEquippedFit",true,false) as Button
			var scroll:=panel.find_child("HangarBodyScroll",true,false) as ScrollContainer
			scroll.ensure_control_visible(compare);await frames();await action(compare,true)
			check_ui(panel.find_child("FitComparison",true,false).visible,"Actual local draft edit has open comparison")
			await input(index%2==0,false)
			check_ui(not is_instance_valid(panel) and onward.has_focus() and onward.focus_mode!=Control.FOCUS_NONE and scene.is_processing_unhandled_input() and journey.origin()==origin and scene._expert_foundation.stage_receipt()==receipt and scene.get_node("%FinalScore").text==result_copy and [store.get_meta("rc2_return_page",""),store.get_meta("rc2_return_focus","")]==return_meta,"Actual modal cancel restores exact prior result, focus, receipt and return metadata")
			check_ui(store.profile==career and FileAccess.get_file_as_bytes(store.save_path)==bytes,"Local edit and cancel never bank or equip")
		else:
			var witness:WeakRef=weakref(scene)
			await action(launch,index%2==0)
			scene=current_scene as Sortie;await quiet(scene)
			check_ui(witness.get_ref()==null and scene.sector_id==Session.CHAIN[1] and scene._expert_journey==journey and journey.origin()==origin and scene.run.primary_tier==rank and scene.run.primary_tier_cap==cap and scene._expert_foundation._entry.fitting==expected_next and scene._expert_foundation._prior_stages.size()==1 and scene._expert_foundation._prior_stages[0]==receipt,"Actual next launch consumes exact same prior receipt and carried fit only once")
	check_ui(store.profile==career and FileAccess.get_file_as_bytes(store.save_path)==bytes,"Actual next launch still cannot bank partial campaign")
	await key(KEY_ESCAPE);await frames()
	var nav:=scene.get_node("Navigation")
	var back:=nav.options.get_node("BackToCampaign") as Button
	await action(back,true)
	menu=current_scene
	check_ui(menu.options.get_node(OPENER_IDS[index]).has_focus() and store.profile==career and FileAccess.get_file_as_bytes(store.save_path)==bytes,"Actual unfinished campaign exit restores same mode, no progress bank")
	check_ui(root.get_node("Access").save(initial),"Restore only generated isolated settings")
	check_ui(live.profile==untouched,"Live settings/profile restored")
	await close_scene(current_scene);store.free()
	print("ACTUAL ALT CONTINUATION mode=",MODE_IDS[index]," ui_checks=",ui_checks," failures=",failures," full_source_q=",row.source_q," seconds=",row.seconds," carried_tier=",rank)
	quit(int(failures>0))
