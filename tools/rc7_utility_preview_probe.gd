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
	print("C22 UTILITY CHECK ",ok," ",tag)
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
		await select_id(lab.pickers.primary,"pulse_cannon",scroll)
		await select_id(lab.pickers.secondary,"missile_burst",scroll)
		var stock:Button=lab.path_buttons.secondary[0];scroll.ensure_control_visible(stock);await frames();await activate(stock)
		var expected_by_id:Dictionary={
			"engine_accelerator":{1:"Faster steering even while firing.\nRank 5 preview: (135% transit, 135% firing)",2:"Faster transit after firing recovery; slower steering during fire.\nRank 5 preview: (145% transit, 110% firing)"},
			"reflection_lens":{1:"Tighten your projectile spread.\nRank 5 preview: (80% pattern-width factor)",2:"Widen projectile spread as the utility ranks up.\nRank 5 preview: (115% pattern-width factor)"},
			"vector_lens":{1:"Bias projectiles with your sideways motion.\nRank 5 preview: (+6° heading at right steering)",2:"Bias projectiles against your motion at higher utility ranks.\nRank 5 preview: (-6° heading at right steering)"},
			"warden_shield_core":{2:"Collect shield pickups from farther away. No extra slot.\nRank 5 preview: (+8px shield reach)"}}
		for module_id:String in expected_by_id:
			await select_id(lab.pickers.utility,module_id,scroll)
			for index:int in expected_by_id[module_id]:
				var button:Button=lab.path_buttons.utility[index]
				scroll.ensure_control_visible(button);await frames();await activate(button)
				var path:String=lab.pickers.utility_path.get_selected_metadata()
				var expected:String=expected_by_id[module_id][index]
				var detail:Label=lab.path_effects.utility
				var proof:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
				check(proof.ok and not lab.launch.disabled and path==["Stock","A","B"][index] and button.button_pressed,"Actual compatible utility path admitted")
				var truthful:bool=detail.text==expected and lab.pickers.utility_path.tooltip_text==expected and lab.pickers.utility_path.accessibility_description==expected and button.tooltip_text==expected and button.accessibility_description==expected
				check(truthful,"Actual utility rank-five numerical help "+str(scale)+"/"+path+" actual="+detail.text)
				scroll.ensure_control_visible(detail);await frames()
				check(scroll.get_global_rect().encloses(detail.get_global_rect()),"Actual utility numerical information visible")
				check(lab.store.profile==before and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Actual preview remains unbanked and does not prepare source")
				print("C22 UTILITY scale=",scale," module=",module_id," path=",path," truthful=",truthful)
		var denied_stock:Button=lab.path_buttons.utility[0]
		var denied_a:Button=lab.path_buttons.utility[1]
		check(denied_stock.disabled and denied_a.disabled and "Choose B" in denied_stock.tooltip_text and "Choose B" in denied_a.tooltip_text and not "Rank 5" in denied_stock.accessibility_description and not "Rank 5" in denied_a.accessibility_description,"Actual inadmissible Shield paths never advertise numerical effects")
		await select_id(lab.pickers.utility,"reflection_lens",scroll)
		await select_id(lab.pickers.primary,"threadbeam",scroll)
		var denial:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
		check(not denial.ok and denial.reason=="Focus Lens cannot alter Threadbeam's actual ray" and lab.launch.disabled and lab.path_buttons.utility[1].disabled and lab.path_buttons.utility[2].disabled and lab.path_effects.utility.text=="Unavailable. Focus Lens changes projectile spread. It cannot change Threadbeam’s ray.","Actual incompatible Lens retains authoritative reason instead of numerical effects")
		await select_id(lab.pickers.primary,"pulse_cannon",scroll)
		check(not lab.launch.disabled and Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok and lab.store.profile==before,"Actual compatible Lens restoration keeps profile and selection authority")
		await activate(lab.launch.get_parent().get_child(0));await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	print("RC7 UTILITY PREVIEW failures=",failed)
	quit(failed)
