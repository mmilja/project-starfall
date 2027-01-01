extends "rc7_campaign_tabs_smoke.gd"
## Real native popup acceptance and filtered rows: exercise fresh Normal and
## authenticated generated-history four mode Hangars, including empty states.
const Normal:=preload("res://profile/normal_campaign_session.gd")
const FILTERS:=[1,2,3,0]
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
var cases:=0
var filters:=0
var empty_cases:=0
var row_visits:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func move(down:bool,controller:bool)->void:
	if controller:await joy(JOY_BUTTON_DPAD_DOWN if down else JOY_BUTTON_DPAD_UP)
	else:await key(KEY_DOWN if down else KEY_UP)
	await frames()
func restore_profile(settings:Dictionary)->bool:return root.get_node("Access").save(settings)
func retire(scene:Node)->void:
	var witness:WeakRef=weakref(scene)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
	check(witness.get_ref()==null,"Actual completed scene retired")
func visible_state(panel:VBoxContainer,index:int)->Array[Control]:
	var expected_ids:Array[String]=[]
	var owned:Array=store.profile.owned_modules
	var groups:=[["starter",store.STARTERS.values()]]
	for route in Normal.CHAIN:
		groups.append([route,FitView.RECOVERY_ROUTES[route]])
	for group in groups:
		var available:bool=group[0]=="starter" or Normal.unlocked(store,group[0])
		for id in group[1]:
			var status:=2 if id in owned else (1 if available else 3)
			if index==0 or status==index:expected_ids.append(String(id))
	var rows:Array[Control]=[]
	var visible_ids:Array[String]=[]
	for child in panel.get_children():
		if child is HBoxContainer and String(child.name).begins_with("Recovery_") and child.is_visible_in_tree():
			rows.append(child);visible_ids.append(String(child.name).trim_prefix("Recovery_"))
	check(visible_ids==expected_ids,"Actual filtered row identities match independent ownership/unlock order")
	var empty:=panel.get_node("RecoveryEmpty") as Label
	check(empty.visible==(expected_ids.is_empty() and index!=0),"Actual filter empty state agrees with ownership/unlock count")
	if empty.visible:
		check(not empty.text.is_empty() and empty.accessibility_name==empty.text,"Empty state supplies actual readable explanation")
		rows.append(empty);empty_cases+=1
	return rows
func filter_accept(filter:OptionButton,index:int,controller:bool,scroll:ScrollContainer)->void:
	scroll.ensure_control_visible(filter);await frames()
	check(scroll.get_global_rect().grow(1.0).encloses(filter.get_global_rect()),"Actual filter fully visible before popup input")
	await action(filter,controller)
	var popup:=filter.get_popup()
	check(popup.visible,"Actual native filter popup opened")
	if not popup.visible:return
	# Select the actual native highlight with real directional input. Wrap
	# support is native; exercise the exact requested target, not a signal.
	for n in range(filter.item_count+2):
		if popup.get_focused_item()==index:break
		await move(true,controller)
	check(popup.get_focused_item()==index,"Actual native popup highlight reached requested filter")
	if popup.get_focused_item()!=index:popup.hide();await frames();return
	await action_accept(controller);await frames()
	check(not popup.visible and filter.selected==index and filter.has_focus(),"Native popup acceptance restores filter focus and selection")
func action_accept(controller:bool)->void:
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
func shell_facts(shell:Node,normal:bool)->Array:
	var prefix:="Fit" if normal else "ExpertFit"
	var result:Array=[]
	for slot in ["Primary","Secondary","Utility","SecondaryPath","UtilityPath"]:
		var picker:=shell.find_child(prefix+slot,true,false) as OptionButton
		result.append(picker.get_selected_metadata() if picker!=null else null)
	result.append((shell.find_child("PreviewWeaponTier",true,false) as SpinBox).value)
	return result
func inspect_mode(index:int,scale:int,fresh:bool,controller:bool)->void:
	var title:=await title_for()
	var tab:=title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()) as Button
	await action(tab,controller)
	var opener:=title.options.get_node(OPENER_IDS[index]) as Button
	await action(opener,controller)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual Hangar opened for selected mode")
	if not is_instance_valid(shell):return
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var back:=shell.find_child("BackToCampaign" if index==0 else "Back",true,false) as Button
	var roadmap:=shell.find_child("RecoveryRoadmap",true,false) as Button
	var panel:=shell.find_child("RecoveryRoadmapPanel",true,false) as VBoxContainer
	var scroll:ScrollContainer=shell._menu_scroll if index==0 else shell.find_child("HangarBodyScroll",true,false)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var career:Dictionary=store.profile.duplicate(true)
	var fitting:=shell_facts(shell,index==0)
	var fixed:Array=[launch.get_global_rect(),back.get_global_rect()]
	var tag:="%d/%s/%s/%s"%[scale,MODE_IDS[index],"fresh" if fresh else "history","controller" if controller else "keyboard"]
	check(not panel.visible and panel.get_child_count()==0,"Roadmap remains lazy before user requests details "+tag)
	scroll.ensure_control_visible(roadmap);await frames();await action(roadmap,controller)
	var filter:=panel.find_child("RecoveryFilter",true,false) as OptionButton
	check(panel.visible and filter!=null and roadmap.has_focus(),"Actual roadmap opened and focus preserved "+tag)
	if filter==null:return
	for selection:int in FILTERS:
		await filter_accept(filter,selection,controller,scroll)
		var rows:=visible_state(panel,selection)
		var reached:=true
		var fully_visible:=true
		var descriptions:=true
		for row in rows:
			await move(true,controller)
			reached=reached and row.has_focus()
			fully_visible=fully_visible and scroll.get_global_rect().grow(1.0).encloses(row.get_global_rect())
			descriptions=descriptions and not row.accessibility_name.is_empty()
			row_visits+=1
		var reversed:=true
		for n in range(rows.size()-2,-1,-1):
			await move(false,controller)
			reversed=reversed and rows[n].has_focus()
		await move(false,controller)
		reversed=reversed and filter.has_focus()
		print("RECOVERY FILTER NAV ",tag," filter=",selection," rows=",rows.size()," reached=",reached," reverse=",reversed," visible=",fully_visible," desc=",descriptions)
		check(reached and reversed,"Actual directional path reads every selected row and returns to filter "+tag)
		check(fully_visible and descriptions,"Every focused row is completely visible and read-only accessible "+tag)
		# Optional modal underlay cannot receive focus while the actual Hangar
		# is active; profile bytes and direct fitting facts must remain exact.
		check(root.gui_get_focus_owner()==filter and filter.selected==selection and shell_facts(shell,index==0)==fitting and store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and [launch.get_global_rect(),back.get_global_rect()]==fixed,"Actual filtered navigation preserves fitting, fixed controls and both profiles "+tag)
		filters+=1
	scroll.ensure_control_visible(roadmap);await frames();await action(roadmap,controller)
	check(not panel.visible and roadmap.has_focus(),"Collapsing actual roadmap restores compact opener focus "+tag)
	var returned:Node
	await action(back,controller)
	returned=current_scene
	var restored:=returned.options.get_node_or_null(OPENER_IDS[index]) as Button
	check(restored!=null and restored.has_focus() and restored.is_visible_in_tree() and restored.focus_mode!=Control.FOCUS_NONE and not restored.disabled,"Actual Back restored selected campaign mode opener "+tag)
	if index>0:
		check(not is_instance_valid(shell) and returned==title and title.panel.is_visible_in_tree(),"Actual modal Hangar retired and underlying title restored "+tag)
	else:
		check(returned!=shell and not is_instance_valid(shell),"Actual Normal Hangar retired through Back "+tag)
	check(store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Back changed no actual career/profile bytes "+tag)
	await retire(returned)
	cases+=1
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	var fresh:Dictionary=store.fresh_profile()
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175]
	var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(restore_profile(fixture),"Isolated scale fixture saved")
		store.profile=fresh.duplicate(true)
		await inspect_mode(0,scales[i],true,i%2==1)
		store.profile=history.duplicate(true)
		for index in 4:
			await inspect_mode(index,scales[i],false,(i+index)%2==1)
	check(restore_profile(original),"Restore isolated original settings")
	check(cases==20 and filters==80,"Complete mode/window/filter inventory")
	store.free();await frames()
	print("ACTUAL RECOVERY FILTER NAVIGATION cases=",cases," filters=",filters," empty=",empty_cases," row_visits=",row_visits," checks=",checks," failures=",failures)
	quit(int(failures!=0))
