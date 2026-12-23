extends SceneTree
const D:=preload("res://combat/pressure/bullet_campaign_library.gd")
func _initialize()->void:
 for family in [D.NORMAL_CADENCE_PROFILES,D.EXPERT_CADENCE_PROFILES]:
  for key in family:
   var profile:Dictionary=family[key]
   for i in profile.wings.size():
    var wing:Array=profile.wings[i]
    if wing.size()!=5 or wing[2]!=1.5 or wing[3]!=4.0:continue
    for first in [1.3,1.15,1.0,.9,.8]:
     var changed:Array=profile.wings.duplicate(true);changed[i][2]=first
     var r:=D.verify_profile(key.get_slice(":",0),Array(key.get_slice(":",1).split(",")),changed)
     if r.ok:print("V22 visible "+JSON.stringify({"family":"normal" if is_same(family,D.NORMAL_CADENCE_PROFILES) else "expert","key":key,"layout":changed,"q":r.total,"delta":r.overlap_delta}))
 quit()
