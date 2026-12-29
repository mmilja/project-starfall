extends SceneTree
## Verify settings from the actual final export, not the staging .godot text.
## Independent of runtime graph admission; no session, scene or banking use.
func _initialize()->void:call_deferred("measure")
func fail(why:String)->void:
 printerr("RC7 CERTIFIED PACKAGE BINDING FAIL ",why);quit(1)
func measure()->void:
 if OS.get_environment("RC7_CERTIFIED_GENERATOR")!="isolated-exact-build":fail("Expected isolated build probe");return
 var args:=OS.get_cmdline_user_args()
 if args.size()!=6:fail("Expected index/source/build/engine/bank identities");return
 var index_hash:String=args[0]
 var path:="res://rc/certified_sources/index.json"
 if not OS.has_feature("starfall_rc7_certified_sources") or not OS.has_feature("starfall_rc7_l42_cyclic") or not OS.has_feature("starfall_private_rc"):fail("Missing exact export features");return
 if FileAccess.get_sha256(path)!=index_hash:fail("Actual packed index digest");return
 var keys:=["index_sha256","commit","tree","game_tree","engine","bank_sha256"]
 for i in keys.size():
  if ProjectSettings.get_setting("starfall_certified/"+keys[i],"")!=args[i]:fail("Actual export binding "+keys[i]);return
 if ProjectSettings.get_setting("starfall_certified/feature","")!="starfall_rc7_certified_sources" or ProjectSettings.get_setting("starfall_certified/schema",0)!=1 or ProjectSettings.get_setting("starfall_certified/codec",0)!=1 or ProjectSettings.get_setting("starfall_certified/pressure_revision",0)!=20:fail("Actual export schema/codec/revision");return
 print("RC7 CERTIFIED PACKAGE BINDING VERIFIED ",index_hash)
 quit()
