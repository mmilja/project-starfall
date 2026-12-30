extends SceneTree
# Current and legacy actual backdrop branches; exact decoded artwork and layout.
const Console=preload("res://rc/console_theme.gd")
const LEGACY="res://rc/art/flight_console.svg"
const CURRENT="res://rc/art/ceramic_console.svg"
var failures:=0
func _initialize()->void:
	call_deferred("verify")
func check(ok:bool,detail:String)->void:
	if not ok:failures+=1;printerr(detail)
func hash_texture(texture:Texture2D)->String:
	var img:=texture.get_image()
	check(img.get_size()==Vector2i(720,960),"Authentic artwork dimensions")
	img.convert(Image.FORMAT_RGBA8)
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(img.get_data())
	return hash.finish().hex_encode()
func verify()->void:
	var frame:=Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(frame)
	check(not ResourceLoader.has_cached(LEGACY),"Loading actual console theme does not load unused legacy artwork")
	Console.backdrop(frame,true)
	await process_frame
	var current:=frame.get_node("PrivateConsoleBackdrop") as TextureRect
	check(current.texture.resource_path==CURRENT and not ResourceLoader.has_cached(LEGACY),"Current branch loads only actual current artwork")
	check(hash_texture(current.texture)=="08e39582f8e7b454e11765c7849673b04ba0a4baf0cb2957bff1b1021edbef6f","Current decoded artwork exact")
	var props:=[current.anchor_left,current.anchor_top,current.anchor_right,current.anchor_bottom,current.expand_mode,current.stretch_mode,current.mouse_filter]
	check(props==[0.0,0.0,1.0,1.0,TextureRect.EXPAND_IGNORE_SIZE,TextureRect.STRETCH_KEEP_ASPECT_COVERED,Control.MOUSE_FILTER_IGNORE],"Current layout and pointer transparency exact")
	current.free()
	Console.backdrop(frame,false)
	await process_frame
	var legacy:=frame.get_node("PrivateConsoleBackdrop") as TextureRect
	check(legacy.texture.resource_path==LEGACY and ResourceLoader.has_cached(LEGACY),"Legacy actual branch loads its artwork on demand")
	check(hash_texture(legacy.texture)=="9cac2b8ac52c23755997fabe5ac042b35d29da29c9ece787b409b8afd9cd31b6","Legacy decoded artwork exact")
	check([legacy.anchor_left,legacy.anchor_top,legacy.anchor_right,legacy.anchor_bottom,legacy.expand_mode,legacy.stretch_mode,legacy.mouse_filter]==props,"Both branches retain exact same layout and pointer behavior")
	frame.queue_free();await process_frame
	print("RC7 CONSOLE BACKDROP branches=2 failures=",failures)
	quit(int(failures>0))
