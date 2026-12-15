extends SceneTree
## Explicit source-only manual playtest, isolated data. No scripted controls,
## rank, seeds or unlocks. Opts into the measured hardened Normal candidate.
const Store:=preload("res://profile/local_profile.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const Session:=preload("res://profile/normal_campaign_session.gd")
const Offer:=preload("private_playtest_mode_offer.gd")
var _store:Node
func _initialize()->void:_start.call_deferred()
func _start()->void:
	var args:=OS.get_cmdline_user_args()
	var data:=OS.get_user_data_dir().replace("\\","/").to_lower()
	if "--private-starfall-playtest" not in args or OS.get_environment("STARFALL_PRIVATE_PLAYTEST")!="1" or "/starfall-human-" not in data:
		printerr("Private playtest requires explicit launcher and separate starfall-human-* data directory.")
		quit(2);return
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	_store=Store.new();_store.save_path="user://c16-probe/human-session.save";_store.set_meta("starfall_hardened_pacing",true)
	if _store.load_profile()!=OK or not Session.isolated(_store):
		printerr("Private test profile could not load; refusing private launch.")
		_store.free();quit(1);return
	Route.open_normal_title(self,_store)
	await scene_changed
	if current_scene==null or not current_scene.options.has_node("StartNormalRouteQualification"):
		printerr("Guarded private title unavailable.")
		_store.free();quit(1);return
	print("Private hardened Core playtest ready · isolated profile · live input · no public activation")
	if "--verify-launch-only" in args:
		current_scene.queue_free();await process_frame;_store.free();quit(0);return
	process_frame.connect(_offer_modes)
func _offer_modes()->void:Offer.attach(current_scene,_store)
