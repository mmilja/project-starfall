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
	check(copy!=null and copy.is_visible_in_tree() and copy.text==button.accessibility_description and root.get_visible_rect().encloses(detail.get_global_rect()) and not detail.get_global_rect().intersects(boss.results.get_global_rect()),"Visible current effect "+tag)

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

func frames()->void:
	await process_frame;await process_frame;await process_frame
func hover(button:Button)->void:
	var p:=button.get_viewport().get_screen_transform()*button.get_global_transform_with_canvas()*(button.size*.5)
	var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
	Input.parse_input_event(motion);await frames()
func mouse_away()->void:
	var p:=root.get_screen_transform()*Vector2(12,12)
	var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
	Input.parse_input_event(motion);await frames()
func confirm_actual(controller:bool)->void:
	for down in [true,false]:
		var e:InputEvent
		if controller:
			e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A
		else:
			e=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER
		e.pressed=down;Input.parse_input_event(e);await process_frame
	await frames()
func geometries(results:VBoxContainer)->Array:
	var rects:Array=[]
	for child in results.get_children():
		if child is Button:rects.append(child.get_global_rect())
	return rects
func verify()->void:
	if not Scope.cyclic_active():printerr("Current exact PCK required");quit(2);return
	root.size=Vector2i(720,960)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(2);return
	var bank:Dictionary=lab.profile.duplicate(true)
	for scale in [100,125,150,175]:
		live.profile.settings["UI scale"]=scale
		for input in ["keyboard","controller","pointer"]:
			var tag:="%d/%s"%[scale,input]
			var scene:=Lab.mount_current(lab,"Normal",Fit.ROUTE,20,Fit.current_draft(lab),true,0)
			check(scene!=null,"Actual boss-only Lab admitted "+tag)
			if scene==null:continue
			root.add_child(scene);await process_frame
			scene.set_physics_process(false);scene._ship.set_physics_process(false)
			for i in 600:
				if scene._terminal!=null:break
				scene._physics_process(STEP)
			var boss:=scene._terminal as Terminal
			if boss==null:check(false,"Missing real terminal "+tag);await dispose_sortie(scene);continue
			boss.damage_part(0,boss.hp[0]);scene._physics_process(STEP);await frames()
			var offered:Array=boss._offered_salvage.duplicate(true)
			check(boss.outcome==Terminal.Outcome.OFFER and boss.results.visible and offered.size()==3 and boss.results.get_child_count()==offered.size()+1,"Actual three intact offers "+tag)
			if offered.size()!=3:await dispose_sortie(scene);continue
			var first:=boss.results.get_child(1) as Button
			var second:=boss.results.get_child(2) as Button
			var third:=boss.results.get_child(3) as Button
			var detail:=boss.get_node_or_null("SalvageEffect") as PanelContainer
			var copy:=detail.get_node("Effect") as Label if detail!=null else null
			if copy==null:check(false,"Actual effect panel missing "+tag);await dispose_sortie(scene);continue
			mouse_away();await frames();first.grab_focus();await frames()
			var fixed:=geometries(boss.results)
			var selected_hp:Array=boss.final_hp.duplicate(true)
			var exact_settings:Dictionary=live.profile.duplicate(true)
			check(first.has_focus() and copy.is_visible_in_tree() and first.accessibility_description in copy.text,"Actual initial keyboard explanation "+tag)
			await hover(second)
			check(first.has_focus() and root.gui_get_hovered_control()==second and second.accessibility_description in copy.text,"Actual distinct physical hover and keyboard focus "+tag)
			print("MIXED SALVAGE ",tag," focused=",first.text," hovered=",second.text," copy=",copy.text.replace("\n"," | "))
			check("Pointer preview: "+second.text in copy.text and "Keyboard/controller confirm: "+first.text in copy.text,"Mixed explanation identifies both actual targets "+tag)
			check(root.get_visible_rect().encloses(detail.get_global_rect()) and not detail.get_global_rect().intersects(boss.results.get_global_rect()) and geometries(boss.results)==fixed,"Mixed copy full bounds and stable original buttons "+tag)
			await hover(third);await direction(input=="controller",true)
			check(second.has_focus() and second.accessibility_description in copy.text and not "Keyboard/controller confirm:" in copy.text,"Actual directional focus restores own explanation "+tag)
			await mouse_away()
			check(second.has_focus() and second.accessibility_description in copy.text,"Pointer exit preserves focused explanation "+tag)
			await direction(input=="controller",false)
			await hover(second)
			check(first.has_focus(),"Physical hover never changes confirm focus "+tag)
			if scale==175:await capture_panel("mixed-salvage-"+input)
			var chosen_part:int=offered[1] if input=="pointer" else offered[0]
			var chosen_id:StringName=boss.salvage_ids()[chosen_part]
			if input=="pointer":await select_actual(second,true)
			else:await confirm_actual(input=="controller")
			check(boss.confirmed_id==chosen_id and boss.confirmed_module==boss.salvage_names()[chosen_part] and scene.run.pending_unlocks.has(chosen_id) and not scene._victory_saved and boss.final_hp==selected_hp and boss._offered_salvage==offered and lab.profile==bank and live.profile==exact_settings and not detail.visible,"Actual original confirm chooses correct physical target and no bank "+tag)
			cases+=1
			await dispose_sortie(scene)
	live.profile=original
	check(cases==12 and lab.profile==bank and live.profile==original,"Twelve actual intact offers, exact profiles restored")
	lab.free()
	var deadline:=Time.get_ticks_msec()+350
	while Time.get_ticks_msec()<deadline:await process_frame
	print("C21 MIXED SALVAGE offers=",cases," failures=",failures)
	quit(int(failures!=0))
