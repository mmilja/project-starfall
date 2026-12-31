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
	print("C17 CHECK ",ok," ",tag)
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

func capture(name:String)->void:
	var folder:=OS.get_environment("RC7_UI_CAPTURE_DIR")
	if folder.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image!=null and not image.is_empty() and image.save_png(folder.path_join(name+".png"))==OK,"Actual native capture "+name)
func source_pick(shell:Node,metadata:int)->void:
	var source:=shell.find_child("FitSource",true,false) as OptionButton
	var index:=-1
	for i in source.item_count:
		if source.get_item_metadata(i)==metadata:index=i
	check(index>=0,"Actual fit source metadata "+str(metadata))
	if index<0:return
	var scroll:=shell.find_child("HangarBodyScroll",true,false) as ScrollContainer
	scroll.ensure_control_visible(source);await frames()
	check(scroll.get_global_rect().encloses(source.get_global_rect()),"Actual preset picker fully visible")
	await activate(source)
	var popup:=source.get_popup()
	check(popup.visible,"Physical keyboard opens actual source picker")
	if popup.visible:popup.set_focused_item(index);await frames();await key_event(KEY_ENTER)
	check(source.get_selected_metadata()==metadata,"Actual preset source selected "+str(metadata))
func result_reader(actual:Node,tag:String,normal:bool,practice:bool)->void:
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=actual._core_record_probe_store.profile.duplicate(true)
	var rank:int=actual.run.primary_tier
	var gear:Dictionary=actual._visual_gear.duplicate(true)
	var authority:Dictionary=actual.private_strategy_manifest().duplicate()
	for scale in [100,125,150,175]:
		live.profile.settings["UI scale"]=scale;actual.apply_ui_scale()
		if practice and not actual._lab_packet_spec.is_empty():actual._show_lab_packet_result(false)
		else:actual._show_results()
		await frames()
		var retry:=actual.get_node("%RetryButton") as Button
		var back:=actual.get_node("%DefeatReturnButton") as Button
		var detail:=actual.get_node("%FinalScore").get_parent().get_node("ResultsProgress") as ScrollContainer
		var expected:="Run resources and permanent recovery" if normal and not practice else "Run resources"
		var labels:=PackedStringArray()
		for l in detail.find_children("*","Label",true,false):labels.append(l.text)
		var before:=retry.get_global_rect()
		var label_ok:bool="Run resources" in labels and ("Permanent recovery" in labels)==normal and (not practice or "Practice only · no permanent rewards" in labels) and (practice or normal or "Gear recovery belongs to Normal campaign" in labels)
		check(label_ok,"Actual visible information agrees with mode "+tag)
		var reader_name:bool=detail.accessibility_name==expected
		check(reader_name,"Actual accessible reader name "+tag+" scale="+str(scale)+" actual="+detail.accessibility_name)
		if not normal:
			retry.grab_focus();await frames()
			for i in 8:
				if detail.has_focus():break
				await key_event(KEY_TAB)
			check(detail.has_focus(),"Actual Tab reaches nonbanking reader "+tag)
			var bar:=detail.get_v_scroll_bar()
			for i in 30:
				if detail.scroll_vertical>=bar.max_value-bar.page-1:break
				if scale in [100,150]:await key_event(KEY_DOWN)
				else:await joy_event(JOY_BUTTON_DPAD_DOWN)
			var end_ok:bool=detail.scroll_vertical>=bar.max_value-bar.page-1
			check(end_ok,"Actual Down reaches end "+tag)
			for i in 30:
				if detail.scroll_vertical==0:break
				if scale in [100,150]:await key_event(KEY_UP)
				else:await joy_event(JOY_BUTTON_DPAD_UP)
			if scale in [100,150]:await key_event(KEY_UP)
			else:await joy_event(JOY_BUTTON_DPAD_UP)
			check(detail.scroll_vertical==0 and (retry.has_focus() or back.has_focus()),"Actual Up leaves reader "+tag)
			check(retry.get_global_rect()==before and root.get_visible_rect().encloses(back.get_global_rect()),"Pinned actions unchanged "+tag)
		check(actual._core_record_probe_store.profile==profile and actual.run.primary_tier==rank and actual._visual_gear==gear and actual.private_strategy_manifest()==authority,"Actual result preserves profile, rank, gear and authority "+tag)
		print("C17 RESULT mode=",tag," scale=",scale," name_ok=",reader_name)
		if scale==175 and not normal:await capture("c17-"+tag+"-result-175")
# Retire only the completed exercise's real audio players. In graphical
# fixed-fps runs the mixer may still own streams beyond the final process frame.
# Keep the witnessed result/selection state intact until every assertion and
# capture has run, then let the mixer acknowledge stop before clearing streams.
func drain_completed_audio(scene:Node)->void:
	var players:Array[Node]=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:
		(p as AudioStreamPlayer).stop()
	await frames()
	OS.delay_msec(75)
	await frames()
	for p in players:
		(p as AudioStreamPlayer).stream=null
	players.clear()

func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var settings:=original.duplicate(true);settings["UI scale"]=175
	check(root.get_node("Access").save(settings),"Save isolated UI fixture")
	var template:=Fit.current_draft(store)
	var stale_gear:Dictionary=template.gear.duplicate(true);stale_gear.primary="retired_primary_fixture"
	store.profile.preset_slots[2]={"name":"Retired module fixture","gear":stale_gear,"style":template.style,"choices":template.choices.duplicate(true)}
	check(store._valid(store.profile) and "retired_primary_fixture" not in store.profile.owned_modules,"Valid generated stale preset with preserved historical eligibility")
	for mode in 4:
		live.profile.settings["UI scale"]=175
		var row:=await open_hangar(mode)
		if row.is_empty():check(false,"Missing real Hangar");continue
		var before:Dictionary=store.profile.duplicate(true)
		if mode>0:
			var shell:Node=row.shell
			var launch:Button=row.launch
			var status:=shell.find_child("FitStatus",true,false) as Label
			var primary:=shell.find_child("ExpertFitPrimary",true,false) as OptionButton
			check("ready" in status.text and not launch.disabled,"Actual initial alternate ready")
			await source_pick(shell,2)
			var denial:=Fit.inspect(store,"orbital_defense",Fit.preset_draft(store,2),true)
			var expected:="Unavailable or unowned primary: retired_primary_fixture. Select explicitly."
			check(not denial.ok and denial.reason==expected,"Actual first raw fitting denial")
			check(primary.get_selected_metadata()=="retired_primary_fixture" and primary.is_item_disabled(primary.selected) and launch.disabled,"Actual stale choices remain locked")
			var truthful:bool=status.text==expected and status.get_theme_color("font_color")==Console.AMBER and status.is_visible_in_tree() and root.get_visible_rect().encloses(status.get_global_rect())
			check(truthful,"Actual stale fit status agrees with first ownership denial "+str(mode))
			print("C17 STALE mode=",mode," truthful=",truthful," status=",status.text)
			await capture("c17-alt-"+str(mode)+"-locked-175")
			check(store.profile==before,"Locked preset selection preserves profile")
			await source_pick(shell,-1)
			check(not launch.disabled and "ready" in status.text and primary.get_selected_metadata()==template.gear.primary and store.profile==before,"Actual equipped restores readiness")
		await activate(row.launch);await frames()
		var actual:=current_scene
		check(actual.has_method("_show_results") and not actual.is_private_lab(),"Actual campaign sortie")
		if actual.has_method("_show_results"):
			await result_reader(actual,["Normal","Expert","BH","EBH"][mode],mode==0,false)
		check(store.profile==before,"Actual result doesn't mutate career")
		if is_instance_valid(current_scene):
			await drain_completed_audio(current_scene)
			current_scene.queue_free()
		await frames()
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	for kind in ["ordinary","isolated"]:
		var title:=current_scene
		if not title.options.has_node("TestLab"):await activate(title.options.get_node("Extras"))
		await activate(title.options.get_node("TestLab"));await frames()
		var lab:=current_scene
		var profile:Dictionary=lab.store.profile.duplicate(true)
		if kind=="isolated":
			if not lab.isolate.button_pressed:await activate(lab.isolate)
			if lab.packet_preview.is_empty():await activate(lab.load_packets)
		else:
			if lab.isolate.button_pressed:await activate(lab.isolate)
		check(not lab.launch.disabled,"Actual Lab ready "+kind)
		await activate(lab.launch);await frames()
		var actual:=current_scene
		check(actual.has_method("is_private_lab") and actual.is_private_lab(),"Actual nonbanking Lab "+kind)
		if actual.has_method("is_private_lab") and actual.is_private_lab():
			await result_reader(actual,kind,false,true)
			check(actual._core_record_probe_store.profile==profile,"Actual practice does not bank")
		await drain_completed_audio(current_scene)
		boot.return_to_extras();await scene_changed;await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	# Retire the last actual Extras title and the test-created boot explicitly,
	# following the existing campaign/Lab smoke lifecycle rather than quitting
	# while the graphical score is still playing.
	var last_scene:WeakRef=weakref(current_scene)
	await drain_completed_audio(current_scene)
	current_scene.queue_free()
	await frames()
	check(last_scene.get_ref()==null,"Actual final Extras title retired")
	var last_boot:WeakRef=weakref(boot)
	boot.free()
	await frames()
	check(last_boot.get_ref()==null,"Actual test-created campaign boot retired")
	store.free()
	await frames()
	print("RC7 RESULT AND PRESET failures=",failed)
	quit(failed)
