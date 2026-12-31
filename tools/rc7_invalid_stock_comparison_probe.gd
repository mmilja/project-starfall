extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Console:=preload("res://rc/console_theme.gd")
var store:Node
var failed:=0
func _initialize()->void:call_deferred("verify")
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func key_event(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func joy_event(code:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=0;e.button_index=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:BaseButton)->void:
	b.grab_focus();await frames();await key_event(KEY_ENTER)
func check(ok:bool,tag:String)->void:
	print("C18 CHECK ",ok," ",tag)
	if not ok:failed+=1
func open_hangar(mode:int)->Dictionary:
	var tabs:=["Normal","Expert","BulletCampaign","ExpertBulletCampaign"]
	var starts:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await activate(menu.options.get_node("Campaign"))
	if mode>0:await activate(menu.campaign_tabs_control().get_node("CampaignTab"+tabs[mode]))
	await activate(menu.options.get_node(starts[mode]))
	var shell:Node=current_scene if mode==0 else menu.get_node_or_null("ExpertJourneyBriefing" if mode==1 else "FullBulletBriefing")
	if not is_instance_valid(shell):return {}
	var launch:=shell.find_child("LaunchLiveRoute" if mode==0 else ("LaunchExpertStage" if mode==1 else "LaunchFullBulletStage"),true,false) as Button
	var prefix:="Fit" if mode==0 else "ExpertFit"
	var gear:Dictionary={}
	for slot in ["primary","secondary","utility"]:
		gear[slot]=(shell.find_child(prefix+slot.capitalize(),true,false) as OptionButton).get_selected_metadata()
	return {"shell":shell,"menu":menu,"launch":launch,"gear":gear}


func select_id(picker:OptionButton,id:String,scroll:ScrollContainer)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	check(index>=0 and not picker.is_item_disabled(index),"Owned actual choice "+id)
	if index<0 or picker.is_item_disabled(index):return
	scroll.ensure_control_visible(picker);await frames()
	await activate(picker)
	var popup:=picker.get_popup()
	check(popup.visible,"Real picker opens "+id)
	if popup.visible:popup.set_focused_item(index);await frames();await key_event(KEY_ENTER)
	check(picker.get_selected_metadata()==id,"Actual selected choice "+id)
func path_press(shell:Node,prefix:String,path:String,scroll:ScrollContainer)->void:
	var cards:=shell.find_child(prefix+"UtilityPathCards",true,false)
	var btn:=cards.get_node("Choice"+path+"/Select"+path) as Button
	check(not btn.disabled,"Actual admitted path enabled "+path)
	scroll.ensure_control_visible(btn);await frames();await activate(btn)
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	# Generated fitting-only witness; recorded campaign eligibility remains
	# exactly from the pinned history. Never grant ownership in a live save.
	if "warden_shield_core" not in store.profile.owned_modules:store.profile.owned_modules.append("warden_shield_core")
	check(store._valid(store.profile),"Generated comparison-only owned Shield fixture valid")
	var fixture:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var settings:=original.duplicate(true);settings["UI scale"]=175
	check(root.get_node("Access").save(settings),"Save isolated UI fixture")
	for id in ["standard_shield","warden_shield_core","reflection_lens","engine_accelerator","pulse_cannon"]:check(id in fixture.owned_modules,"Isolated generated comparison fixture owns "+id)
	for mode in 4:
		var row:=await open_hangar(mode)
		if row.is_empty():check(false,"Missing real Hangar");continue
		var shell:Node=row.shell
		var before:Dictionary=store.profile.duplicate(true)
		var primary_prefix:="Fit" if mode==0 else "ExpertFit"
		var path_prefix:="Fit" if mode==0 else "Expert"
		var scroll:ScrollContainer=shell._menu_scroll if mode==0 else shell.find_child("HangarBodyScroll",true,false)
		var utility:=shell.find_child(primary_prefix+"Utility",true,false) as OptionButton
		var primary:=shell.find_child(primary_prefix+"Primary",true,false) as OptionButton
		var path:=shell.find_child(path_prefix+"UtilityPath",true,false) as OptionButton
		var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
		var detail:=shell.find_child("FitComparison",true,false) as Label
		await select_id(primary,"pulse_cannon",scroll)
		await select_id(utility,"standard_shield",scroll)
		await path_press(shell,path_prefix,"Stock",scroll)
		scroll.ensure_control_visible(compare);await frames();await activate(compare)
		check(detail.visible and "Standard Rig Stock" in detail.text and not row.launch.disabled,"Actual admitted Rig stock visible")
		await select_id(utility,"warden_shield_core",scroll)
		check(path.get_selected_metadata()=="Stock" and path.is_item_disabled(0) and row.launch.disabled,"Actual Shield Stock selected, disabled, launch denied")
		var bad_shield:bool="Shield Carrier Core Stock (unavailable)" in detail.text
		check(bad_shield,"Actual comparison labels inadmissible Shield Stock")
		print("C18 STOCK mode=",mode," utility=Shield unavailable=",bad_shield)
		await path_press(shell,path_prefix,"B",scroll)
		check(path.get_selected_metadata()=="B" and not row.launch.disabled and "Shield Carrier Core B (+8px shield reach)" in detail.text and "Shield Carrier Core Stock (unavailable)" not in detail.text,"Actual B restores precise legal comparison")
		await select_id(utility,"engine_accelerator",scroll)
		await path_press(shell,path_prefix,"Stock",scroll)
		check("125% steering" in detail.text and not row.launch.disabled,"Actual Engine Stock retains numerical steering")
		await select_id(utility,"reflection_lens",scroll)
		check(path.get_selected_metadata()=="Stock" and path.is_item_disabled(0) and row.launch.disabled,"Actual Focus Stock selected, disabled, launch denied")
		var bad_focus:bool="Focus Lens Stock (unavailable)" in detail.text
		check(bad_focus,"Actual comparison labels inadmissible Focus Stock")
		print("C18 STOCK mode=",mode," utility=Focus unavailable=",bad_focus)
		await path_press(shell,path_prefix,"A",scroll)
		check(path.get_selected_metadata()=="A" and not row.launch.disabled and "Focus Lens A (" in detail.text and "Focus Lens Stock (unavailable)" not in detail.text,"Actual A restores legal precise comparison")
		check(store.profile==before,"Actual selected fitting and comparison never change career")
		if is_instance_valid(current_scene):current_scene.queue_free()
		await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	print("RC7 INVALID STOCK COMPARISON failures=",failed)
	store.free();quit(failed)
