extends SceneTree
## Optional consolidated current fitting presentation witness. Actual Lab
## controls and independent literal expectations; never a balance or save test.
const EXPECTED_CHECKS:=1410
const Scope:=preload("res://rc/private_scope.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
var failed:=0
var checks:=0
func _initialize()->void:call_deferred("verify")
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func key_event(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:BaseButton)->void:
	b.grab_focus();await frames();await key_event(KEY_ENTER)
func check(ok:bool,tag:String)->void:
	checks+=1
	print("C25 MATRIX CHECK ",ok," ",tag)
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
const SECONDARIES:Dictionary={
	"missile_burst":["Three missiles in a fan. · 2 charges","Missile Burst Stock (±6°, 680px/s center) · 680px/s outer","Missile Burst A (±3°, 800px/s center) · 700px/s outer","Missile Burst B (±14°, 720px/s center) · 720px/s outer"],
	"sweep_disc":["A disc cuts out and swings back. · 1 charge","Sweep Disc Stock (510px reach) · 740px/s travel","Sweep Disc A (420px reach) · 840px/s travel","Sweep Disc B (570px reach) · 740px/s travel"],
	"warden_missile_rack":["A missile locks onto one visible target. · 1 charge","Warden Missile Rack Stock (±90° lock, immediate guidance) · 680px/s · uncapped turn","Warden Missile Rack A (±20° lock, immediate guidance) · 840px/s · uncapped turn","Warden Missile Rack B (±90° lock, 0.16s guidance delay) · 840px/s · 360°/s turn cap"],
	"relay_pod":["Deploys ahead, then fires three pulses. · 2 charges","Relay Pod Stock (44px ahead, 0.55s delay) · ±3.2° fan","Relay Pod A (22px ahead, 0.30s delay) · ±2.6° fan","Relay Pod B (84px ahead, 0.70s delay) · ±7.4° fan"],
	"rail_capacitor":["Pierces one ordinary enemy, stops on bosses. · 1 charge","Rail Capacitor Stock (680px/s, 0.00s delay)","Rail Capacitor A (960px/s, 0.00s delay)","Rail Capacitor B (1080px/s, 0.12s delay) · position and aim fixed on press"],
	"interceptor_pod":["Clears nearby bolts in front of you. · 1 charge","Interceptor Pod Stock (160px, ±45°, up to 4 bolts)","Interceptor Pod A (225px, ±25°, up to 4 bolts)","Interceptor Pod B (140px, ±75°, up to 4 bolts)"],
	"signal_dart":["Marks one enemy or boss part for one eligible primary follow-up. Dart deals no damage. · 2 charges","Signal Dart Stock (2.0s mark, 680px/s) · 0 impact damage · +3 next eligible primary hit","Signal Dart A (1.6s mark, 960px/s) · 0 impact damage · +3 next eligible primary hit","Signal Dart B (2.8s mark, 660px/s) · 0 impact damage · +3 next eligible primary hit"],
	"anchor_shot":["An armed line catches the first enemy crossing. · 2 charges","Anchor Shot Stock (510px ahead, 0.30s arm) · 2.10s active · 152px line","Anchor Shot A (340px ahead, 0.16s arm) · 1.60s active · up to 108px line","Anchor Shot B (620px ahead, 0.45s arm) · 2.50s active · up to 200px line"]}
const SHIELD_DENIAL:="Choose B for easier shield pickup collection. Shield capacity stays at three."
const UTILITIES:Dictionary={
	"standard_shield":["Standard Rig improves physical pickup reach as utility rank grows.","Neutral fit. No utility bonus; shields come from pickups.","Reach weapon upgrades from farther away.\nRank 5 preview: (+8px weapon, +2px ammo/score) · weapon fall 140px/s","Reach ammo and score pickups from farther away.\nRank 5 preview: (+2px weapon, +8px ammo/score) · ammo fall 245px/s"],
	"engine_accelerator":["25% faster steering at stock rank; earned paths tune movement.","Fixed 25% faster steering; no rank specialization.","Faster steering even while firing.\nRank 5 preview: (135% transit, 135% firing)","Faster transit after firing recovery; slower steering during fire.\nRank 5 preview: (145% transit, 110% firing)"],
	"reflection_lens":["Focus Lens adjusts primary spread without increasing damage or cadence.",null,"Tighten your projectile spread.\nRank 5 preview: (80% pattern-width factor)","Widen projectile spread as the utility ranks up.\nRank 5 preview: (115% pattern-width factor)"],
	"vector_lens":["Vector Lens alters heading according to actual lateral movement.",null,"Bias projectiles with your sideways motion.\nRank 5 preview: (+6° heading at right steering)","Bias projectiles against your motion at higher utility ranks.\nRank 5 preview: (-6° heading at right steering)"],
	"warden_shield_core":["Shield Carrier Core improves passive shield pickup reach; maximum three charges.",null,null,"Collect shield pickups from farther away. No extra slot.\nRank 5 preview: (+8px shield reach)"],
	"induction_coil":["Induction Coil adjusts eligible paid secondary projectile travel.",null,"At higher utility ranks, fast Stock shots have a shorter travel cap than B.\nRank 5 preview: (816px/s, 544px travel cap)","At higher utility ranks, slower Stock shots have a longer travel cap than A.\nRank 5 preview: (612px/s, 736px travel cap)"]}
const INVALID:Dictionary={
	"reflection_lens":{0:"Choose A or B to use Focus Lens in Core."},
	"vector_lens":{0:"Choose A or B to use Vector Lens in Core."},
	"warden_shield_core":{0:SHIELD_DENIAL,1:SHIELD_DENIAL},
	"induction_coil":{0:"Choose A or B to use Induction Coil in Core."}}
const PATHS:=["Stock","A","B"]
var secondary_rows:=0
var utility_rows:=0
var role_rows:=0
var denied_rows:=0
var incompatible_rows:=0
var selected_denials:=0
func id_list(picker:OptionButton)->Array:
	var ids:Array=[]
	for i in picker.item_count:ids.append(picker.get_item_metadata(i))
	return ids
func choose_path(lab:Node,slot:String,index:int,scroll:ScrollContainer)->void:
	var button:Button=lab.path_buttons[slot][index]
	scroll.ensure_control_visible(button);await frames()
	check(not button.disabled and scroll.get_global_rect().encloses(button.get_global_rect()),"Actual path action available and visible "+slot+"/"+PATHS[index])
	if not button.disabled:await activate(button)
func unchanged(lab:Node,before:Dictionary)->bool:
	return lab.store.profile==before and not lab._packet_load_pending and lab.packet_preview.is_empty()
func role(lab:Node,slot:String,expected:String,scroll:ScrollContainer,tag:String)->void:
	var detail:Label=lab.gear_effects[slot]
	var picker:OptionButton=lab.pickers[slot]
	var truth:bool=detail.text==expected and picker.tooltip_text==expected and picker.accessibility_description==expected
	check(truth,"Role literal "+tag+" actual="+detail.text)
	scroll.ensure_control_visible(detail);await frames()
	check(scroll.get_global_rect().encloses(detail.get_global_rect()),"Role fully visible "+tag)
	role_rows+=1
	print("C25 ROLE ",tag," truthful=",truth)
func valid_path(lab:Node,slot:String,index:int,expected:String,scroll:ScrollContainer,tag:String,before:Dictionary)->void:
	await choose_path(lab,slot,index,scroll)
	var picker:OptionButton=lab.pickers[slot+"_path"]
	var button:Button=lab.path_buttons[slot][index]
	var detail:Label=lab.path_effects[slot]
	var proof:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
	check(proof.ok and not lab.launch.disabled and picker.get_selected_metadata()==PATHS[index] and button.button_pressed,"Actual valid path selected/admitted "+tag)
	var truth:bool=detail.text==expected and picker.tooltip_text==expected and picker.accessibility_description==expected and button.tooltip_text==expected and button.accessibility_description==expected
	check(truth,"Actual path literal "+tag+" actual="+detail.text)
	scroll.ensure_control_visible(detail);await frames()
	check(scroll.get_global_rect().encloses(detail.get_global_rect()),"Path text fully visible "+tag)
	check(unchanged(lab,before),"No preparation/banking "+tag)
	if slot=="secondary":secondary_rows+=1
	else:utility_rows+=1
	print("C25 PATH ",tag," truthful=",truth)
func denied_path(lab:Node,index:int,expected:String,tag:String)->void:
	var button:Button=lab.path_buttons.utility[index]
	var draft:Dictionary=lab.draft().duplicate(true);draft.utility_path=PATHS[index]
	var proof:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),draft,true)
	var truth:bool=not proof.ok and button.disabled and button.tooltip_text==expected and button.accessibility_description=="Unavailable. "+expected
	check(truth,"Unavailable button and original authority "+tag+" actual="+button.accessibility_description)
	denied_rows+=1
	print("C25 DENIED ",tag," truthful=",truth)
func selected_denial(lab:Node,index:int,expected:String,tag:String,before:Dictionary,scroll:ScrollContainer)->void:
	var picker:OptionButton=lab.pickers.utility_path
	var button:Button=lab.path_buttons.utility[index]
	var detail:Label=lab.path_effects.utility
	var proof:=Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
	var truth:bool=not proof.ok and lab.launch.disabled and picker.get_selected_metadata()==PATHS[index] and button.disabled and button.button_pressed and detail.text=="Unavailable. "+expected and picker.tooltip_text==detail.text and picker.accessibility_description==detail.text
	check(truth,"Selected invalid path retained, explained, denied "+tag+" actual="+detail.text)
	scroll.ensure_control_visible(detail);await frames()
	check(scroll.get_global_rect().encloses(detail.get_global_rect()),"Selected denial fully visible "+tag)
	check(unchanged(lab,before),"Selected denial unchanged profile "+tag)
	selected_denials+=1
	print("C25 SELECTED DENIAL ",tag," truthful=",truth)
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
		check(id_list(lab.pickers.secondary)==SECONDARIES.keys(),"Exactly eight secondary IDs in actual picker")
		var actual_utilities:=id_list(lab.pickers.utility);actual_utilities.sort()
		var expected_utilities:=UTILITIES.keys();expected_utilities.sort()
		check(actual_utilities==expected_utilities and "flux_regulator" in lab.store.profile.owned_modules and "quick_charge_cell" in lab.store.profile.owned_modules,"Exactly six active utility bodies and both recovered Rig timing parts loaned")
		await select_id(lab.pickers.primary,"pulse_cannon",scroll)
		await select_id(lab.pickers.utility,"standard_shield",scroll)
		await choose_path(lab,"utility",0,scroll)
		for module_id:String in SECONDARIES:
			await select_id(lab.pickers.secondary,module_id,scroll)
			await role(lab,"secondary",SECONDARIES[module_id][0],scroll,"%d/%s"%[scale,module_id])
			for index in [0,1,2]:await valid_path(lab,"secondary",index,SECONDARIES[module_id][index+1],scroll,"%d/%s/%s"%[scale,module_id,PATHS[index]],before)
		await select_id(lab.pickers.secondary,"missile_burst",scroll)
		await choose_path(lab,"secondary",0,scroll)
		for module_id:String in UTILITIES:
			if INVALID.has(module_id):
				await select_id(lab.pickers.utility,"engine_accelerator",scroll)
				await choose_path(lab,"utility",0,scroll)
			await select_id(lab.pickers.utility,module_id,scroll)
			await role(lab,"utility",UTILITIES[module_id][0],scroll,"%d/%s"%[scale,module_id])
			for index in [0,1,2]:
				var tag:="%d/%s/%s"%[scale,module_id,PATHS[index]]
				if UTILITIES[module_id][index+1]==null:
					denied_path(lab,index,INVALID[module_id][index],tag)
					if index==0:await selected_denial(lab,index,INVALID[module_id][index],tag,before,scroll)
				else:await valid_path(lab,"utility",index,UTILITIES[module_id][index+1],scroll,tag,before)
		# Every inadmissible route combination keeps the exact chosen path.
		for module_id in ["reflection_lens","vector_lens"]:
			await select_id(lab.pickers.utility,module_id,scroll)
			await choose_path(lab,"utility",1,scroll)
			await select_id(lab.pickers.primary,"threadbeam",scroll)
			var expected:="Focus Lens changes projectile spread. It cannot change Threadbeam’s ray." if module_id=="reflection_lens" else "Vector Lens steers projectiles. It cannot change Threadbeam’s ray."
			await selected_denial(lab,1,expected,"%d/%s/threadbeam"%[scale,module_id],before,scroll)
			incompatible_rows+=1
			await select_id(lab.pickers.primary,"pulse_cannon",scroll)
			check(not lab.launch.disabled and Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok,"Restoring compatible primary reenables actual path")
		await select_id(lab.pickers.utility,"induction_coil",scroll)
		await choose_path(lab,"utility",1,scroll)
		await choose_path(lab,"secondary",1,scroll)
		await selected_denial(lab,1,"Induction Coil needs Stock Missile Burst, Warden Rack, Rail Capacitor or Signal Dart.","%d/induction/ranked-burst"%scale,before,scroll)
		incompatible_rows+=1
		await choose_path(lab,"secondary",0,scroll)
		check(not lab.launch.disabled and Fit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok,"Restoring Stock secondary reenables induction")
		await select_id(lab.pickers.utility,"engine_accelerator",scroll)
		await choose_path(lab,"utility",1,scroll)
		await select_id(lab.pickers.utility,"warden_shield_core",scroll)
		await selected_denial(lab,1,SHIELD_DENIAL,"%d/shield/A"%scale,before,scroll)
		await choose_path(lab,"utility",2,scroll)
		check(not lab.launch.disabled and unchanged(lab,before),"Final actual B restores admission without progression or source writes")
		await activate(lab.launch.get_parent().get_child(0));await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	check(secondary_rows==96 and utility_rows==52 and role_rows==56 and denied_rows==20 and incompatible_rows==12 and selected_denials==32,"Full literal matrix exact row inventory")
	if checks!=EXPECTED_CHECKS:
		failed+=1
		printerr("C25 FITTING MATRIX assertion inventory mismatch expected=",EXPECTED_CHECKS," actual=",checks)
	print("RC7 FITTING MATRIX secondary=",secondary_rows," utility=",utility_rows," roles=",role_rows," denied=",denied_rows," incompatible=",incompatible_rows," selected_denials=",selected_denials," checks=",checks," failures=",failed)
	quit(failed)
