extends SceneTree
## Current UI fixture: real boss-only Lab mount, accepted terminal outcome,
## original direct choice controls. Core damage is injected to isolate the
## presentation contract; this is not a full boss combat benchmark.
const Scope:=preload("res://rc/private_scope.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const View:=preload("res://rc/campaign_fit_view.gd")
const Terminal:=preload("res://combat/terminal_encounter.gd")
const STEP:=1.0/60.0
var failures:=0
var cases:=0

func _initialize()->void:verify.call_deferred()

func check(ok:bool,detail:String)->void:
	if not ok:
		failures+=1
		printerr("SALVAGE UI FAIL ",detail)

func select_actual(button:Button,pointer:bool)->void:
	if pointer:
		var point:=button.get_viewport().get_screen_transform()*button.get_global_transform_with_canvas()*(button.size*0.5)
		var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
		Input.parse_input_event(motion);await process_frame
		var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.position=point;mouse.global_position=point;mouse.pressed=true
		Input.parse_input_event(mouse);await process_frame
		mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.position=point;mouse.global_position=point;mouse.pressed=false
		Input.parse_input_event(mouse)
	else:
		button.grab_focus()
		var key:=InputEventKey.new();key.keycode=KEY_ENTER;key.physical_keycode=KEY_ENTER;key.pressed=true
		Input.parse_input_event(key);await process_frame
		key=InputEventKey.new();key.keycode=KEY_ENTER;key.physical_keycode=KEY_ENTER;key.pressed=false
		Input.parse_input_event(key)
	await process_frame;await process_frame

func direction(controller:bool,down:bool)->void:
	for pressed in [true,false]:
		var event:InputEvent
		if controller:
			event=InputEventJoypadButton.new();event.device=0;event.button_index=JOY_BUTTON_DPAD_DOWN if down else JOY_BUTTON_DPAD_UP
		else:
			event=InputEventKey.new();event.keycode=KEY_DOWN if down else KEY_UP;event.physical_keycode=event.keycode
		event.pressed=pressed;Input.parse_input_event(event);await process_frame
	await process_frame;await process_frame

func visible_effect(boss:Node,button:Button,tag:String)->void:
	var detail:=boss.get_node_or_null("SalvageEffect") as PanelContainer
	var copy:=detail.find_child("Effect",true,false) as Label if detail!=null else null
	check(copy!=null and copy.is_visible_in_tree() and (button.text+"\n"+button.accessibility_description) in copy.text and root.get_visible_rect().encloses(detail.get_global_rect()) and not detail.get_global_rect().intersects(boss.results.get_global_rect()),"Visible current effect "+tag)

func capture_panel(name:String)->void:
	var folder:=OS.get_environment("RC7_UI_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(DirAccess.make_dir_recursive_absolute(folder)==OK and image!=null and not image.is_empty() and image.save_png(folder.path_join(name+".png"))==OK,"Native "+name)

# This is a fixed-step presentation test, so process frames may finish
# before the native mixer has retired the short victory/warning voices.
# Stop running audio only after each real choice has been checked, let the
# mixer acknowledge the stop before dropping streams, then free the scene.
func dispose_sortie(scene:Node)->void:
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for player in players:
		player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in players:
		if is_instance_valid(player):player.stream=null
	scene.queue_free()
	await process_frame;await process_frame

func verify()->void:
	if not Scope.cyclic_active():
		printerr("Current RC7 PCK required");quit(2);return
	root.size=Vector2i(720,960)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var before:Dictionary=lab.profile.duplicate(true)
	for percent in [100,125,150,175]:
		live.profile.settings["UI scale"]=percent
		for row in [[Fit.ROUTE,"warden_shield_core"],[Fit.HORIZON,"flux_regulator"]]:
			var route:String=row[0]
			var target:String=row[1]
			var scene:=Lab.mount_current(lab,"Normal",route,20,Fit.current_draft(lab),true,0)
			check(scene!=null,"Admit real boss-only Lab "+route)
			if scene==null:continue
			root.add_child(scene);await process_frame
			scene.set_physics_process(false);scene._ship.set_physics_process(false)
			for i in 600:
				if scene._terminal!=null:break
				scene._physics_process(STEP)
			var boss:=scene._terminal as Terminal
			check(boss!=null and scene.is_private_lab(),"Real terminal mounted "+route)
			if boss==null:
				await dispose_sortie(scene);continue
			boss.damage_part(0,boss.hp[0])
			scene._physics_process(STEP)
			await process_frame;await process_frame
			check(boss.outcome==Terminal.Outcome.OFFER and boss.results.visible and not boss.survivors.is_empty(),"Intact actual offer "+route)
			var offered:Array=boss._offered_salvage
			check(boss.results.get_child_count()==offered.size()+1,"Existing direct choice count")
			check("Practice salvage" in boss.results.get_node("Title").text,"Lab explicitly practice-only")
			for controller in [false,true]:
				var first:=boss.results.get_child(1) as Button
				first.grab_focus();await process_frame;await process_frame
				for i in offered.size():
					var item:=boss.results.get_child(i+1) as Button
					check(item.has_focus(),"Actual directional focus "+route+" "+str(percent))
					visible_effect(boss,item,route+" "+str(percent)+" "+str(i)+" "+str(controller))
					if i+1<offered.size():await direction(controller,true)
				for i in range(offered.size()-1,0,-1):
					await direction(controller,false)
					var item:=boss.results.get_child(i) as Button
					check(item.has_focus(),"Actual reverse directional focus "+route)
					visible_effect(boss,item,route+" reverse "+str(percent))
			var chosen:Button=null
			var chosen_part:=-1
			for i in offered.size():
				var part:int=offered[i]
				var id:=String(boss.salvage_ids()[part])
				var upgrade:=Fit.Modules.rig_upgrade_label(id)
				var expected:=upgrade if not upgrade.is_empty() else View.module_label(id)
				var button:=boss.results.get_child(i+1) as Button
				check(button!=null and button.text==expected and button.icon==View._equipment_icon(id) and not button.accessibility_description.is_empty(),"Canonical direct actual option "+id)
				if button==null:continue
				check(root.get_visible_rect().encloses(button.get_global_rect()),"Option bounds "+id)
				var min_width:=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+button.get_theme_stylebox("normal").get_minimum_size().x+button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
				check(button.size.x>=min_width-1.0,"Full caption "+id)
				if id==target:chosen=button;chosen_part=part
			check(chosen!=null and boss.final_hp[chosen_part]>0 and lab.profile==before,"Eligible exact target and no pre-selection bank")
			if chosen!=null:
				var actual_panel:=boss.get_node_or_null("SalvageEffect") as PanelContainer
				var before_buttons:Array=[]
				for i in offered.size():before_buttons.append(boss.results.get_child(i+1).get_global_rect())
				for i in offered.size():
					var item:=boss.results.get_child(i+1) as Button
					var point:=item.get_viewport().get_screen_transform()*item.get_global_transform_with_canvas()*(item.size*0.5)
					var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
					Input.parse_input_event(motion);await process_frame;await process_frame
					visible_effect(boss,item,route+" hover "+str(percent))
					check(item.get_global_rect()==before_buttons[i],"Pointer hover does not move original choice")
				chosen.grab_focus();await process_frame;await process_frame
				await capture_panel("salvage-effect-%s-%d"%[route,percent])
				await select_actual(chosen,percent==175)
				check(boss.confirmed_id==StringName(target) and boss.confirmed_module==boss.salvage_names()[chosen_part] and scene.run.pending_unlocks.has(StringName(target)) and not scene._victory_saved and lab.profile==before,"Original real confirmation and no bank "+target)
				check(actual_panel!=null and not actual_panel.visible,"Confirmed result hides noninteractive effect")
				cases+=1
			await dispose_sortie(scene)
	live.profile=untouched
	check(cases==8 and lab.profile==before and live.profile==untouched,"Eight exact choice fixtures and profiles unchanged")
	lab.free()
	# Match other fixed-step sortie fixtures: give the mixer actual wall
	# time after all scenes are freed, not just two simulated frames.
	var deadline:=Time.get_ticks_msec()+350
	while Time.get_ticks_msec()<deadline:
		await process_frame
	print("RC7 SALVAGE EFFECT UI offers=%d failures=%d"%[cases,failures])
	quit(int(failures!=0))
