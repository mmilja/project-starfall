extends "rc7_campaign_tabs_smoke.gd"
## Same actual native source selection (allow_reselect) after changing a
## fitting restores the original starting draft without changing a profile.
const Fit:=preload("res://profile/core_fit_contract.gd")
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
var cases:=0
var rounds:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func select_popup(picker:OptionButton,index:int,controller:bool,scroll:ScrollContainer)->void:
	scroll.ensure_control_visible(picker);await frames()
	check(scroll.get_global_rect().grow(1.0).encloses(picker.get_global_rect()),"Actual choice fully in viewport")
	await action(picker,controller)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual popup opened")
	if not popup.visible:return
	# Highlight the authored target via actual native navigation, with no
	# direct selection signal, then perform real acceptance.
	for n in range(picker.item_count+2):
		if popup.get_focused_item()==index:break
		if controller:await joy(JOY_BUTTON_DPAD_DOWN)
		else:await key(KEY_DOWN)
		await frames()
	check(popup.get_focused_item()==index,"Actual native popup highlight reached choice")
	if popup.get_focused_item()!=index:popup.hide();await frames();return
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
	check(not popup.visible and picker.selected==index and picker.has_focus(),"Actual chosen source/gear and focus restored")
func retire(scene:Node)->void:
	var witness:WeakRef=weakref(scene)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
	check(witness.get_ref()==null,"Actual completed scene retired")
func extract(shell:Node,index:int)->Dictionary:
	var prefix:="Fit" if index==0 else "ExpertFit"
	var answer:Dictionary={"gear":{}}
	for slot in ["Primary","Secondary","Utility"]:
		var picker:=shell.find_child(prefix+slot,true,false) as OptionButton
		answer.gear[slot.to_lower()]=picker.get_selected_metadata()
	for path in ["SecondaryPath","UtilityPath"]:
		var picker:=shell.find_child(("Fit" if index==0 else "Expert")+path,true,false) as OptionButton
		answer["secondary_path" if path=="SecondaryPath" else "utility_path"]=picker.get_selected_metadata()
	return answer
func projection(draft:Dictionary)->Dictionary:return {"gear":draft.gear,"secondary_path":draft.secondary_path,"utility_path":draft.utility_path}
func inspect_mode(index:int,scale:int,controller:bool)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),controller)
	await action(title.options.get_node(OPENER_IDS[index]),controller)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual mode Hangar opened")
	if not is_instance_valid(shell):return
	var scroll:ScrollContainer=shell._menu_scroll if index==0 else shell.find_child("HangarBodyScroll",true,false)
	var source:=shell.find_child("FitSource",true,false) as OptionButton
	var primary:=shell.find_child("FitPrimary" if index==0 else "ExpertFitPrimary",true,false) as OptionButton
	var secondary_path:=shell.find_child("FitSecondaryPath" if index==0 else "ExpertSecondaryPath",true,false) as OptionButton
	var path_cards:VBoxContainer=secondary_path.get_meta("path_cards")
	var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
	var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
	var detail:=shell.find_child("FitComparison",true,false) as Label
	var status:=shell.find_child("FitStatus",true,false) as Label
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var back:=shell.find_child("BackToCampaign" if index==0 else "Back",true,false) as Button
	# The alternate mode's comparison/status have equivalent behavior, but
	# different node names. Only the exact visible comparison is used.
	if detail==null:detail=shell.find_child("ExpertFitComparison",true,false) as Label
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var career:Dictionary=store.profile.duplicate(true)
	var fixed:Array=[launch.get_global_rect(),back.get_global_rect()]
	var rank_before:float=rank.value
	var tag:="%d/%s/%s"%[scale,MODE_IDS[index],"controller" if controller else "keyboard"]
	check(source.allow_reselect and primary.item_count>1,"Authored starting source permits same native reselection "+tag)
	scroll.ensure_control_visible(compare);await frames();await action(compare,controller)
	check(detail!=null and detail.visible,"Actual comparison opened "+tag)
	for source_id in [0,-1]:
		var source_index:=-1
		for i in source.item_count:
			if source.get_item_metadata(i)==source_id:source_index=i
		check(source_index>=0,"Actual generated preset or equipped source available")
		if source_index<0:return
		var initial_draft:=Fit.preset_draft(store,source_id) if source_id>=0 else Fit.current_draft(store)
		var initial:=projection(initial_draft)
		await select_popup(source,source_index,controller,scroll)
		check(extract(shell,index)==initial and not launch.disabled,"Actual source yields original starting fit "+tag)
		var alternative:=-1
		for i in primary.item_count:
			if i!=primary.selected and not primary.is_item_disabled(i):alternative=i;break
		check(alternative>=0,"An actual different owned primary is admitted "+tag)
		if alternative<0:return
		await select_popup(primary,alternative,controller,scroll)
		var chosen:=path_cards.get_node("ChoiceA/SelectA") as Button
		scroll.ensure_control_visible(chosen);await frames()
		check(not chosen.disabled and scroll.get_global_rect().grow(1.0).encloses(chosen.get_global_rect()),"Actual altered secondary path reachable "+tag)
		await action(chosen,controller)
		var changed:=extract(shell,index)
		check(changed.gear.primary!=initial.gear.primary and changed.secondary_path=="A" and changed!=initial and source.get_selected_metadata()==source_id,"Actual local gear and path both changed, source identity retained "+tag)
		await select_popup(source,source_index,controller,scroll)
		var restored:=extract(shell,index)
		var actual_copy:bool=detail!=null and detail.visible and detail.text==FitView.compare_at_rank(Fit.current_draft(store),initial_draft,int(rank.value),store.profile.owned_modules)
		print("FIT SOURCE RESELECT ",tag," source=",source_id," restored=",restored==initial," compare=",actual_copy," rank=",rank.value)
		check(restored==initial and not launch.disabled and source.get_selected_metadata()==source_id,"Actual selecting the same source resets both independent edits "+tag)
		check(actual_copy and rank.value==rank_before,"Open comparison refreshes and artwork-only rank remains unchanged "+tag)
		check(store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and [launch.get_global_rect(),back.get_global_rect()]==fixed,"Actual reselection changes no permanent profile, preference or pinned layout "+tag)
		rounds+=1
	await action(back,controller)
	var returned:=current_scene
	check(returned.options.get_node(OPENER_IDS[index]).has_focus(),"Back restores exact campaign opener "+tag)
	await retire(returned)
	cases+=1
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	history.preset_slots[0]={"name":"Long Range Recovery Formation A","gear":history.equipment.duplicate(true),"style":history.equipped_style,"choices":history.appearance_choices.duplicate(true)}
	if not store._valid(history):quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated UI scale saved")
		for index in 4:
			await inspect_mode(index,scales[i],(i+index)%2==1)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==16 and rounds==32 and store.profile==history,"Complete source reselection matrix and permanent profile untouched")
	store.free();await frames()
	print("ACTUAL FIT SOURCE RESELECTION cases=",cases," rounds=",rounds," checks=",checks," failures=",failures)
	quit(int(failures!=0))
