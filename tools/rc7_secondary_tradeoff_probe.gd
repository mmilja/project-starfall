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
	print("C21 SECONDARY CHECK ",ok," ",tag)
	if not ok:failed+=1

func select_id(picker:OptionButton,id:String,scroll:ScrollContainer)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	check(index>=0 and not picker.is_item_disabled(index),"Actual loaner option "+id)
	if index<0 or picker.is_item_disabled(index):return
	scroll.ensure_control_visible(picker);await frames()
	await activate(picker)
	var popup:=picker.get_popup()
	check(popup.visible,"Real loaner picker open "+id)
	if popup.visible:popup.set_focused_item(index);await frames();await key_event(KEY_ENTER)
	check(picker.get_selected_metadata()==id,"Actual loaner selected "+id)
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	for scale in [100,125,150,175]:
		var settings:=original.duplicate(true);settings["UI scale"]=scale
		check(root.get_node("Access").save(settings),"Save isolated UI fixture")
		var title:=current_scene
		if not title.options.has_node("TestLab"):await activate(title.options.get_node("Extras"))
		await activate(title.options.get_node("TestLab"));await frames()
		var lab:=current_scene
		var scroll:ScrollContainer=lab.page.get_parent()
		var before:Dictionary=lab.store.profile.duplicate(true)
		await select_id(lab.pickers.utility,"standard_shield",scroll)
		var rig:Button=lab.path_buttons.utility[0];scroll.ensure_control_visible(rig);await frames();await activate(rig)
		var expected_by_id:Dictionary={
			"anchor_shot":["Anchor Shot Stock (510px ahead, 0.30s arm) · 2.10s active · 152px line","Anchor Shot A (340px ahead, 0.16s arm) · 1.60s active · up to 108px line","Anchor Shot B (620px ahead, 0.45s arm) · 2.50s active · up to 200px line"],
			"sweep_disc":["Sweep Disc Stock (510px reach) · 740px/s travel","Sweep Disc A (420px reach) · 840px/s travel","Sweep Disc B (570px reach) · 740px/s travel"]}
		for module_id:String in expected_by_id:
			await select_id(lab.pickers.secondary,module_id,scroll)
			for index in [0,1,2]:
				var button:Button=lab.path_buttons.secondary[index]
				scroll.ensure_control_visible(button);await frames();await activate(button)
				var path:String=lab.pickers.secondary_path.get_selected_metadata()
				var expected:String=expected_by_id[module_id][index]
				var detail:Label=lab.path_effects.secondary
				var proof:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
				check(proof.ok and not lab.launch.disabled and path==["Stock","A","B"][index] and button.button_pressed,"Actual compatible secondary path admitted")
				var truthful:bool=detail.text==expected and lab.pickers.secondary_path.tooltip_text==expected and lab.pickers.secondary_path.accessibility_description==expected and button.accessibility_description==expected
				check(truthful,"Actual secondary tradeoff "+str(scale)+"/"+path+" actual="+detail.text)
				scroll.ensure_control_visible(detail);await frames()
				check(scroll.get_global_rect().encloses(detail.get_global_rect()),"Actual secondary numerical information visible")
				check(lab.store.profile==before and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Actual preview remains unbanked and does not prepare source")
				print("C21 SECONDARY scale=",scale," module=",module_id," path=",path," truthful=",truthful)
		await activate(lab.launch.get_parent().get_child(0));await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	print("RC7 SECONDARY TRADEOFF failures=",failed)
	quit(failed)
