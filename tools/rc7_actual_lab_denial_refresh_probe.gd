extends "rc7_campaign_tabs_smoke.gd"
## Actual Test Lab selection followed by non-fitting refresh controls. A
## denied selected specialization must retain its visible/accessibility reason.
const LabFit:=preload("res://profile/core_fit_contract.gd")
const PATHS:=["Stock","A","B"]
const DENIALS:=[
	["reflection_lens",0,"Choose A or B to use Focus Lens in Core."],
	["vector_lens",0,"Choose A or B to use Vector Lens in Core."],
	["warden_shield_core",0,"Choose B for easier shield pickup collection. Shield capacity stays at three."],
	["warden_shield_core",1,"Choose B for easier shield pickup collection. Shield capacity stays at three."],
	["induction_coil",0,"Choose A or B to use Induction Coil in Core."],
	["reflection_lens",1,"Focus Lens changes projectile spread. It cannot change Threadbeam’s ray.","threadbeam"],
	["vector_lens",1,"Vector Lens steers projectiles. It cannot change Threadbeam’s ray.","threadbeam"],
	["induction_coil",1,"Induction Coil needs Stock Missile Burst, Warden Rack, Rail Capacitor or Signal Dart.","ranked-burst"]]
var cases:=0
var refreshes:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(lab:Node,button:Button,controller:bool)->void:
	var scroll:ScrollContainer=lab.page.get_parent()
	scroll.ensure_control_visible(button);await frames()
	check(scroll.get_global_rect().encloses(button.get_global_rect()),"Actual action fully in Lab viewport")
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func select_id(lab:Node,picker:OptionButton,id:String,controller:bool)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	check(index>=0 and not picker.is_item_disabled(index),"Actual fitting option admitted: "+id)
	if index<0 or picker.is_item_disabled(index):return
	await action(lab,picker,controller)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual fitting popup opened: "+id)
	if popup.visible:
		popup.set_focused_item(index);await frames()
		if controller:await joy(JOY_BUTTON_A)
		else:await key(KEY_ENTER)
	await frames()
	check(picker.get_selected_metadata()==id,"Actual selected identity: "+id)
func deny(lab:Node,row:Array,tag:String,before:Dictionary,settings:Dictionary,settings_bytes:PackedByteArray)->void:
	var expected:String=row[2]
	var selected:OptionButton=lab.pickers.utility_path
	var button:Button=lab.path_buttons.utility[row[1]]
	var detail:Label=lab.path_effects.utility
	var scroll:ScrollContainer=lab.page.get_parent()
	var proof:=LabFit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
	var truth:bool=detail.text=="Unavailable. "+expected and selected.tooltip_text==detail.text and selected.accessibility_description==detail.text and button.tooltip_text==expected and button.accessibility_description==detail.text
	print("LAB DENIAL REFRESH ",tag," denial_truth=",truth," detail=",detail.text," readiness=",lab.status.text)
	check(not proof.ok and lab.launch.disabled and selected.get_selected_metadata()==PATHS[row[1]] and button.disabled and button.button_pressed,"Original authority and exact denied path retained "+tag)
	check(lab.status.text==expected and lab.launch.accessibility_description==expected and lab.launch.tooltip_text==expected,"Actual readiness and disabled Launch agree with authority "+tag)
	check(truth,"Selected denial remains identical across visible and accessible text "+tag)
	scroll.ensure_control_visible(detail);await frames()
	check(scroll.get_global_rect().encloses(detail.get_global_rect()) and root.get_visible_rect().encloses(detail.get_global_rect()),"Actual selected denial fully visible "+tag)
	var live:=root.get_node("LocalProfile")
	check(lab.store.profile==before and live.profile==settings and FileAccess.get_file_as_bytes(live.save_path)==settings_bytes and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Non-fitting refresh never prepares source or changes profile "+tag)
func retire(scene:Node)->void:
	var witness:WeakRef=weakref(scene)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
	check(witness.get_ref()==null,"Actual final scene retired")
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	var scales:=[100,125,150,175]
	var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated scale fixture saved")
		var saved:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		var title:=current_scene
		if not title.options.has_node("TestLab"):await keyboard_activate(title.options.get_node("Extras"))
		await keyboard_activate(title.options.get_node("TestLab"));await frames()
		var lab:=current_scene
		var before:Dictionary=lab.store.profile.duplicate(true)
		var controller:bool=i%2==1
		await select_id(lab,lab.mode,"Normal",controller)
		await select_id(lab,lab.pickers.secondary,"missile_burst",controller)
		if lab.calibration.button_pressed:await action(lab,lab.calibration,controller)
		for row:Array in DENIALS:
			await select_id(lab,lab.pickers.primary,"pulse_cannon",controller)
			await select_id(lab,lab.pickers.utility,"engine_accelerator",controller)
			await action(lab,lab.path_buttons.secondary[0],controller)
			await action(lab,lab.path_buttons.utility[row[1]],controller)
			await select_id(lab,lab.pickers.utility,row[0],controller)
			if row.size()==4:
				if row[3]=="threadbeam":await select_id(lab,lab.pickers.primary,"threadbeam",controller)
				else:await action(lab,lab.path_buttons.secondary[1],controller)
			var tag:="%d/%s/%s/%s"%[scales[i],row[0],PATHS[row[1]],row[3] if row.size()==4 else "standalone"]
			var draft:Dictionary=lab.draft().duplicate(true)
			await deny(lab,row,tag+"/initial",before,saved,bytes)
			await action(lab,lab.calibration,controller)
			check(lab.calibration.button_pressed and lab.draft()==draft,"Actual calibration-only change preserves fitting "+tag)
			await deny(lab,row,tag+"/calibration-on",before,saved,bytes);refreshes+=1
			await action(lab,lab.isolate,not controller)
			check(lab.isolate.button_pressed and lab.draft()==draft,"Actual isolated disclosure preserves fitting "+tag)
			await deny(lab,row,tag+"/isolated-open",before,saved,bytes);refreshes+=1
			await action(lab,lab.isolate,controller)
			check(not lab.isolate.button_pressed and lab.draft()==draft,"Actual isolated close preserves fitting "+tag)
			await deny(lab,row,tag+"/isolated-close",before,saved,bytes);refreshes+=1
			await action(lab,lab.calibration,not controller)
			check(not lab.calibration.button_pressed and lab.draft()==draft,"Actual calibration-only return preserves fitting "+tag)
			await deny(lab,row,tag+"/calibration-off",before,saved,bytes);refreshes+=1
			await select_id(lab,lab.pickers.primary,"pulse_cannon",controller)
			await select_id(lab,lab.pickers.utility,"engine_accelerator",controller)
			check(not lab.launch.disabled and LabFit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok and not lab.path_effects.utility.text.begins_with("Unavailable."),"Compatible explicit choice restores readiness "+tag)
			cases+=1
		await keyboard_activate(lab.launch.get_parent().get_child(0));await frames()
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==32 and refreshes==128,"Complete denial-transition inventory")
	await retire(current_scene)
	print("ACTUAL LAB DENIAL REFRESH cases=",cases," refreshes=",refreshes," checks=",checks," failures=",failures)
	quit(int(failures!=0))
