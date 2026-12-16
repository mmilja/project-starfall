extends SceneTree

const Profile:=preload("res://combat/recovery_profile.gd")
const Drop:=preload("res://combat/adaptive_recovery.gd")
var failures:=0
func _initialize()->void:verify.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr(label)

func verify()->void:
	# The independent Python arbitrary-precision oracle fixes this digest
	# of 2,760 ordered chance values, not the implementation's own output.
	var values:=PackedStringArray()
	for cap in [10,15,20,30]:
		for expected in [100,101,300,599,600,799,800,1000,1100,1500,1999,2000,2500,2999,3000]:
			if expected>cap*100:continue
			for rank in range(1,cap+1):
				for base in [100,2500,8500]:
					values.append(str(Drop.base_chance(expected,rank,cap,base)))
	check(values.size()==2760 and ",".join(values).sha256_text()=="79175469fd4c03a1ece742aa497cea7026df69ef000363908f6acaf83a7ea6e1","Unbounded rational independent oracle")
	var count:=0
	for cap in [10,15,20,30]:
		for expected in range(100,cap*100+1):
			var previous:=Drop.SCALE
			for rank in range(1,cap+1):
				var chance:=Drop.base_chance(expected,rank,cap)
				check(chance<=previous and ((chance==0) if rank==cap else (chance>0)),"Monotonic and no below-cap cutoff")
				if cap>15 and rank*100>=expected:
					check(Drop.threshold(expected,rank,cap,100)==chance,"No surplus pity")
				previous=chance
				count+=1
	check(Drop.base_chance(1000,10,20)==2500 and Drop.base_chance(1500,15,30)==2500,"Expected rank is not the supported cap")
	check(Drop.sample_uint32(0,&"fixture")==0x55d64af6,"Existing independent seeded loot vector unchanged")
	var p:=Profile.create(Profile.VERSION,30,[Vector2i(0,800),Vector2i(40,1500)],[{"id":&"entry","source":&"actor","branch":&"kill","progress_quarters":0}]) as Profile
	check(p!=null and p.rank_cap()==30 and p.expected_rank_centi(40)==1500,"Cap and expected rank independently validated")
	var invalid:=Profile.create(Profile.VERSION,31,[Vector2i(0,800),Vector2i(40,1500)],[])
	check(invalid==null,"Unsupported cap rejected")
	check(Drop.base_chance(100,29,30)==1 and Drop.base_chance(3000,1,30)==8500,"Extreme rational saturation without overflow")
	print("T02 integer recovery oracle=%d monotonic_cases=%d failures=%d"%[values.size(),count,failures])
	quit(1 if failures>0 else 0)
