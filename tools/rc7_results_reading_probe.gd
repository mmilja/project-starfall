extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var failures:=0
var checks:=0
# Original 71 reading assertions plus six controlled pending/banked controls.
const EXPECTED_RESULT_READING_CHECKS := 77
func _initialize()->void:call_deferred("verify")
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check(ok:bool,tag:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("RESULT READING FAIL ",tag)
func input_action(controller:bool,kind:String)->void:
	for down in [true,false]:
		var e:InputEvent
		if controller:
			e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A if kind=="accept" else (JOY_BUTTON_DPAD_DOWN if kind=="down" else JOY_BUTTON_DPAD_UP)
		else:
			e=InputEventKey.new();e.keycode=KEY_ENTER if kind=="accept" else (KEY_DOWN if kind=="down" else KEY_UP);e.physical_keycode=e.keycode
		e.pressed=down;Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:BaseButton)->void:
	b.grab_focus();await frames();await input_action(false,"accept")
func facts(scene:Node)->Array:
	return [scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score,scene.run.core_unshielded_contacts]
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var title:=current_scene
	if title.options.has_node("Campaign"):await activate(title.options.get_node("Campaign"))
	await activate(title.options.get_node("StartNormalRouteQualification"))
	var hangar:=current_scene
	await activate(hangar.options.get_node("LaunchLiveRoute"))
	var scene:=current_scene
	check(scene!=hangar and scene.has_method("_show_results"),"Actual fresh Normal launched")
	if scene==hangar:quit(2);return
	scene.set_physics_process(false);scene._ship.set_physics_process(false);await frames()
	var frozen:=facts(scene)
	for scale in [100,125,150,175]:
		for controller in [false,true]:
			live.profile.settings["UI scale"]=scale
			scene.apply_ui_scale();scene._show_results();await frames()
			var retry:=scene.get_node("%RetryButton") as Button
			var back:=scene.get_node("%DefeatReturnButton") as Button
			var scroll:=scene.get_node("%FinalScore").get_parent().get_node("ResultsProgress") as ScrollContainer
			var more:=scroll.find_child("RemainingRecovery",true,false) as Button
			var rows:=scroll.find_child("RemainingRecoveryItems",true,false) as VBoxContainer
			if more==null or rows==null:printerr("Missing actual fresh recovery disclosure");quit(2);return
			var tag:="%d%% %s"%[scale,"controller" if controller else "keyboard"]
			var settings:Dictionary=live.profile.settings.duplicate(true)
			var fixed:Array=[retry.get_global_rect(),back.get_global_rect()]
			check(retry.has_focus() and not rows.visible,"Actual default result focus and collapsed disclosure "+tag)
			for i in 16:
				if more.has_focus():break
				await input_action(controller,"down")
				print("RESULT DOWN ",tag," step=",i," focus=",root.gui_get_focus_owner()," scroll=",scroll.scroll_vertical," max=",scroll.get_v_scroll_bar().max_value-scroll.get_v_scroll_bar().page)
			check(more.has_focus(),"Actual Down navigation reaches recovery disclosure "+tag)
			if not more.has_focus():more.grab_focus();await frames()
			await input_action(controller,"accept")
			check(rows.visible and rows.get_child_count()==7,"Actual disclosure expands seven unrecovered artifacts "+tag)
			var bar:=scroll.get_v_scroll_bar()
			if bar.max_value-bar.page-scroll.scroll_vertical>1:
				for i in 20:
					if bar.max_value-bar.page-scroll.scroll_vertical<=1:break
					await input_action(controller,"down")
				check(scroll.scroll_vertical>=bar.max_value-bar.page-1,"Actual expanded end reachable "+tag)
				await input_action(controller,"down")
				check(more.has_focus(),"Down at expanded end returns to actual disclosure "+tag)
			if not more.has_focus():more.grab_focus();await frames()
			await input_action(controller,"accept")
			check(not rows.visible and more.has_focus(),"Actual collapse remains focused "+tag)
			if scroll.scroll_vertical>1:
				var before:=scroll.scroll_vertical
				await input_action(controller,"up")
				check(scroll.has_focus() and scroll.scroll_vertical<before,"Actual Up from disclosure allows reading earlier resources "+tag)
			more.grab_focus();await frames();scroll.ensure_control_visible(more);await frames()
			var original_scroll:=scroll.scroll_vertical
			more.button_pressed=true
			retry.grab_focus();await frames()
			print("RESULT STALE ",tag," scroll=",original_scroll,"->",scroll.scroll_vertical," opener=",more.get_global_rect()," first=",rows.get_child(0).get_global_rect()," body=",scroll.get_global_rect())
			check(retry.has_focus() and scroll.scroll_vertical==original_scroll,"Deferred reveal does not move after user chooses fixed focus "+tag)
			check([retry.get_global_rect(),back.get_global_rect()]==fixed and store.profile==career and live.profile.settings==settings and facts(scene)==frozen,"Result reading preserves pinned actions, profile, frozen run "+tag)
			more.button_pressed=false;await frames()
	# Controlled presentation boundary: pending rewards overlap the unowned
	# roadmap on failed saves. Render the actual current Results component,
	# separately from the natural fresh campaign launch above.
	var fixture:=VBoxContainer.new()
	root.add_child(fixture)
	var presentation:=preload("res://rc/results_progress.gd")
	var pending:="flux_regulator"
	var other:="rail_capacitor"
	var stats:={"tier":7,"peak":9,"ammo":1,"ammo_cap":2,"shield":0,"shield_cap":3,"spent":2}
	var rewards:Array=[pending];var remaining:Array=[pending,other]
	presentation.render(fixture,stats,rewards,[],[],remaining,true,false,false,175,true,220)
	var result:=fixture.get_node("ResultsProgress")
	var pending_row:=result.find_child("Result_"+pending,true,false)
	var disclosure:=result.find_child("RemainingRecovery",true,false) as Button
	check(pending_row!=null and "Pending save" in pending_row.get_child(1).text,"Pending result explicitly remains unsaved")
	check(disclosure!=null and disclosure.text=="Show 1 remaining recovery","Pending reward excluded from remaining count")
	if disclosure!=null:
		disclosure.button_pressed=true;await frames()
		check(result.find_child("Remaining_"+pending,true,false)==null and result.find_child("Remaining_"+other,true,false)!=null,"Expanded list excludes pending reward and retains real missing gear")
	check(rewards==[pending] and remaining==[pending,other],"Presentation never mutates reward or remaining input")
	presentation.render(fixture,stats,rewards,[],[],[pending],true,false,false,175,true,220)
	result=fixture.get_node("ResultsProgress")
	check(result.find_child("RemainingRecovery",true,false)==null and result.find_child("Result_"+pending,true,false)!=null,"Pending-only result has no contradictory remaining disclosure")
	presentation.render(fixture,stats,rewards,[],[pending],[other],true,true,false,175,true,220)
	result=fixture.get_node("ResultsProgress");pending_row=result.find_child("Result_"+pending,true,false)
	check(pending_row!=null and "Unlocked" in pending_row.get_child(1).text and result.find_child("RemainingRecovery",true,false).text=="Show 1 remaining recovery","Authenticated ownership distinct after bank")
	fixture.queue_free();await frames()
	scene.queue_free();await frames();store.free()
	if checks!=EXPECTED_RESULT_READING_CHECKS:
		failures+=1
		printerr("RESULT READING FAIL exact assertion inventory expected=",EXPECTED_RESULT_READING_CHECKS," actual=",checks)
	print("RESULT READING checks=",checks," failures=",failures)
	quit(failures)
