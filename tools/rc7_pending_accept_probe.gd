extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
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
func physical(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func physical_b()->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_B;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events()
func check(ok:bool,tag:String)->void:
	print("ENTER CHECK ",ok," ",tag)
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
func trigger_pending(button:Button,caption:String,tag:String)->bool:
	button.grab_focus();await frames()
	physical(KEY_ENTER,true);physical(KEY_ENTER,false)
	var pending:=is_instance_valid(button) and button.disabled and button.text==caption
	print("ENTER FIRST ",tag," pending=",pending," focus=",root.gui_get_focus_owner()," scene=",current_scene)
	check(pending,"Physical first Enter enters actual preparing state "+tag)
	return pending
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
	var settings:=original.duplicate(true);settings["drill_pause"]={"key":KEY_ENTER};settings["UI scale"]=175
	check(root.get_node("Access").save(settings),"Save isolated Enter setting")
	for mode in 4:
		for explicit_cancel in [false,true]:
			var tag:="%d cancel=%s"%[mode,explicit_cancel]
			var row:=await open_hangar(mode)
			if row.is_empty():check(false,"Missing real Hangar "+tag);continue
			var state:={"changes":0};var listener:=func():state.changes+=1
			scene_changed.connect(listener)
			var before:Dictionary=store.profile.duplicate(true)
			if await trigger_pending(row.launch,"Preparing sector…",tag):
				if explicit_cancel:
					if mode in [0,2]:physical(KEY_ESCAPE,true);physical(KEY_ESCAPE,false)
					else:physical_b()
				else:physical(KEY_ENTER,true);physical(KEY_ENTER,false)
			print("ENTER AFTER ",tag," scene=",current_scene," queued=",is_instance_valid(row.shell) and row.shell.is_queued_for_deletion())
			for i in 12:await process_frame
			scene_changed.disconnect(listener)
			var actual:=current_scene
			var admitted:bool=actual!=null and actual.has_method("is_private_lab") and not actual.is_private_lab()
			print("ENTER RESULT ",tag," admitted=",admitted," changes=",state.changes," career=",store.profile==before)
			check(admitted!=explicit_cancel,"One actual launch after repeat, none after explicit cancel "+tag)
			if admitted:check(state.changes==1 and actual.sector_id=="orbital_defense" and actual.run.primary_tier>=1 and actual._visual_gear==row.gear and actual._core_record_probe_store.profile==before and actual.private_strategy_manifest().get("ok",false),"Actual source and rank admitted once "+tag)
			check(store.profile==before,"Career unchanged "+tag)
			if is_instance_valid(current_scene):current_scene.queue_free()
			await frames()
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	for kind in ["load","launch","isolated"]:
		for explicit_cancel in [false,true]:
			var title:=current_scene
			if not title.options.has_node("TestLab"):
				await activate(title.options.get_node("Extras"))
			await activate(title.options.get_node("TestLab"));await frames()
			var lab:=current_scene
			var tag:String="Lab "+kind+" cancel="+str(explicit_cancel)
			var before:Dictionary=lab.store.profile.duplicate(true)
			var draft:Dictionary=lab.draft()
			var rank:int=int(lab.rank.value)
			var route:String=lab.sector.get_selected_metadata()
			var mode:String=lab.mode.get_selected_metadata()
			var expected_packet:Dictionary={}
			if kind in ["load","isolated"] and not lab.isolate.button_pressed:await activate(lab.isolate)
			if kind=="isolated":
				if lab.packet_preview.is_empty():await activate(lab.load_packets)
				check(not lab.packet_preview.is_empty() and not lab.launch.disabled,"Real isolated packet prepared "+tag)
				expected_packet=lab.packet.get_selected_metadata().duplicate(true)
			var b:Button=lab.load_packets if kind=="load" else lab.launch
			var caption:="Preparing encounters…" if kind=="load" else "Preparing test…"
			if await trigger_pending(b,caption,tag):
				if explicit_cancel:physical(KEY_ESCAPE,true);physical(KEY_ESCAPE,false)
				else:physical(KEY_ENTER,true);physical(KEY_ENTER,false)
			for i in 12:await process_frame
			var actual:=current_scene
			var admitted:bool=actual!=null and actual.has_method("is_private_lab") and actual.is_private_lab()
			var loaded:bool=is_instance_valid(lab) and actual==lab and not lab.packet_preview.is_empty() and not lab._packet_load_pending
			print("ENTER LAB RESULT ",tag," loaded=",loaded," sortie=",admitted)
			check((loaded if kind=="load" else admitted)!=explicit_cancel,"Actual Lab pending repeat/cancel "+tag)
			if loaded:check(lab.store.profile==before and lab.draft()==draft and int(lab.rank.value)==rank and lab.sector.get_selected_metadata()==route and lab.mode.get_selected_metadata()==mode and lab.packet.get_selected_metadata()==lab.packet_preview.rows[lab.packet.selected],"Actual loaded packet preserves profile, draft and selected source "+tag)
			if admitted:
				check(actual.run.primary_tier==rank and actual.sector_id==route and actual._private_lab_mode_label==mode and actual._core_record_probe_store.profile==before and actual._visual_gear==draft.gear,"Actual admitted Lab rank, route, mode, fitting and profile "+tag)
				if kind=="isolated":check(actual._lab_packet_draft==draft and actual._lab_packet_spec.row==expected_packet,"Actual isolated source and draft exact "+tag)
			if actual.has_method("draft") or admitted:
				boot.return_to_extras();await scene_changed;await frames()
	check(root.get_node("Access").save(original),"Restore isolated Enter setting")
	print("RC7 PENDING ACCEPT failures=",failed)
	store.free();quit(failed)
