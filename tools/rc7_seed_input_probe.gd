extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const EXPECTED_HEADLESS_SEED_CHECKS:=7
const EXPECTED_NATIVE_SEED_CHECKS:=9
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("verify")
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("LAB SEED INPUT FAIL ",what)
func key(code:Key,unicode:=0,ctrl:=false)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.unicode=unicode if down else 0;e.ctrl_pressed=ctrl;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:BaseButton)->void:
	b.grab_focus();await frames();await key(KEY_ENTER)
func enter_digits(field:LineEdit,value:String)->void:
	field.grab_focus();await frames()
	# Enter submits and exits LineEdit edit mode on Godot 4.7; a focused
	# editor must be re-entered before subsequent real typing.
	if not field.is_editing():await key(KEY_ENTER)
	field.select_all()
	for digit in value:
		await key((KEY_0+int(digit)) as Key,digit.unicode_at(0))
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	var live:=root.get_node("LocalProfile");live.profile.settings["UI scale"]=175
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot)
	await scene_changed;await frames()
	var store:Node=boot._store;var career:Dictionary=store.profile.duplicate(true)
	var title:=current_scene
	if title.options.has_node("Extras"):await activate(title.options.get_node("Extras"))
	await activate(title.options.get_node("TestLab"))
	await frames();var lab:=current_scene
	if lab==title:quit(2);return
	var before:Dictionary=lab.store.profile.duplicate(true)
	await activate(lab.isolate)
	check(lab.isolate.button_pressed and lab.seed_text.is_visible_in_tree(),"Actual isolated encounter input visible")
	var field:LineEdit=lab.seed_text
	await enter_digits(field,"1234567890")
	print("LAB SEED TYPED text=",field.text," valid=",lab._seed_valid()," load_disabled=",lab.load_packets.disabled," launch_disabled=",lab.launch.disabled)
	check(field.has_focus() and not lab._seed_valid() and lab.load_packets.disabled and lab.launch.disabled and lab.packet_preview.is_empty(),"Overlong actual typing cannot silently admit a different seed")
	if not lab._seed_valid():
		var generation:int=lab._packet_load_generation
		await key(KEY_ENTER)
		check(lab._packet_load_generation==generation and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Invalid actual Enter never prepares an encounter")
	await enter_digits(field,"123456789012345")
	check(field.text.length()==10 and not lab._seed_valid() and lab.load_packets.disabled and lab.launch.disabled and lab.packet_preview.is_empty(),"Much longer actual input retains an invalid overflow sentinel")
	await enter_digits(field,"999999999")
	check(field.text=="999999999" and lab._seed_valid() and not lab.load_packets.disabled,"Exact maximum remains valid")
	await enter_digits(field,"1")
	check(field.text=="1" and lab._seed_valid() and not lab.load_packets.disabled,"Exact minimum remains valid")
	var native_paste:=false
	if DisplayServer.get_name()!="headless":
		var old:=DisplayServer.clipboard_get()
		DisplayServer.clipboard_set("1234567890")
		if DisplayServer.clipboard_get()=="1234567890":
			native_paste=true
			field.grab_focus();await frames();field.select_all()
			await key(KEY_V,118,true)
			print("LAB SEED PASTED text=",field.text," valid=",lab._seed_valid())
			check(not lab._seed_valid() and lab.load_packets.disabled and lab.launch.disabled and lab.packet_preview.is_empty(),"Actual oversized native paste stays invalid")
		DisplayServer.clipboard_set(old)
		check(native_paste,"Actual native clipboard backend exercised")
	check(store.profile==career and lab.store.profile==before,"Isolated typed and clipboard controls preserve profile")
	var expected:=EXPECTED_HEADLESS_SEED_CHECKS if DisplayServer.get_name()=="headless" else EXPECTED_NATIVE_SEED_CHECKS
	if checks!=expected:
		failures+=1
		printerr("LAB SEED INPUT FAIL exact assertion inventory expected=",expected," actual=",checks)
	print("LAB SEED INPUT native_paste=",native_paste," checks=",checks," failures=",failures)
	lab.queue_free();await frames();boot.queue_free();await frames();quit(failures)
