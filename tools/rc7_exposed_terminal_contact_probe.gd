extends SceneTree
## Real mounted current boss-only Lab encounter. The controlled one-pixel
## swept shot witnesses a projectile already overlapping an opening part.
## This is a collision fixture, not a balance or campaign completion result.
const Lab=preload("res://rc/test_lab.gd")
const Fit=preload("res://profile/core_fit_contract.gd")
const Seed=preload("res://combat/core_attempt_seed.gd")
const Scope=preload("res://rc/private_scope.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("measure")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("TERMINAL CONTACT FAIL ",what)
func measure()->void:
	root.size=Vector2i(720,960)
	var args:=OS.get_cmdline_user_args()
	if not Scope.cyclic_active() or args.size()!=1 or args[0] not in ["orbital_defense","dead_colony","the_hive"]:quit(2);return
	var route:=args[0]
	var lab:=Lab.fresh();var profile:Dictionary=lab.profile.duplicate(true)
	var s:=Lab.mount_current(lab,"Expert",route,14,Fit.current_draft(lab),true)
	if s==null:quit(2);return
	s._expert_foundation._diagnostic_seed=Seed.derive("%032x"%31231,Seed.EXPERT)
	change_scene_to_node(s);await scene_changed
	var deadline:=Time.get_ticks_msec()+30000
	while not is_instance_valid(s._terminal) and Time.get_ticks_msec()<deadline:await process_frame
	if not is_instance_valid(s._terminal):quit(2);return
	var boss:Node=s._terminal
	check(boss.core_threat_sources and not boss.rc2_redesign and boss.rc2_old_centers.is_empty(),"Actual stationary current Expert terminal uses fallback")
	check(not boss.exposed(0),"Actual initial sealed phase")
	var sealed:Vector2=boss.target_center(0);var closed_hp:int=boss.hp[0]
	check(boss.first_moving_contact(sealed,sealed+Vector2.UP).x<0 and not s._range.hit_target(sealed,sealed+Vector2.UP,1,boss,true) and boss.hp[0]==closed_hp,"Sealed core retains original immunity")
	while not boss.exposed(0) and s.run.is_alive() and Time.get_ticks_msec()<deadline:await process_frame
	if not boss.exposed(0) or not s.run.is_alive():quit(2);return
	paused=true
	var center:Vector2=boss.target_center(0);var radius:float=boss.target_radius(0)
	var h:int=boss.hp[0]
	var inside:Vector2=boss.first_contact(center,center+Vector2.UP)
	var swept:Vector2=boss.first_moving_contact(center,center+Vector2.UP)
	var cross:Vector2=boss.first_moving_contact(center+Vector2.DOWN*(radius+2),center)
	check(cross.x==0 and is_equal_approx(cross.y,2.0/(radius+2)),"Outside crossing retains physical fraction")
	check(boss.first_moving_contact(center+Vector2.DOWN*(radius+10),center+Vector2.DOWN*(radius+9)).x<0,"Outside miss remains a miss")
	var accepted:bool=s._range.hit_target(center,center+Vector2.UP,1,boss,true)
	check(inside==Vector2(0,0) and swept==Vector2(0,0),"Exposed initial overlap starts at zero contact fraction")
	check(accepted and boss.hp[0]==h-1,"Actual primary resolver accepts one damage at open core")
	check(lab.profile==profile,"Nonbanking profile unchanged")
	print("TERMINAL CONTACT ",route," scene=",boss.scene_file_path," run_time=",s.run.elapsed_time," inside=",inside," swept=",swept," cross=",cross," accepted=",accepted," hp=",h,"->",boss.hp[0]," checks=",checks," failures=",failures)
	boss=null;paused=false;s.queue_free();s=null
	await process_frame;await process_frame;lab.free();await process_frame;await process_frame
	quit(failures)
