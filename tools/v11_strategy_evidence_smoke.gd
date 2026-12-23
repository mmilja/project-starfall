extends SceneTree
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var digest:="a".repeat(64);var history:=0;var current:=0;var mutated:=0
	for mode in Evidence.MODES:
		for index in Evidence.ROUTES.size():
			var old_q:=Evidence.expected(mode,index,1)
			var old:={"version":1,"total_q":old_q,"source":digest}
			require(Evidence.valid(old,mode,index),"Released historical receipt survives")
			history+=1
			var prior_q:=Evidence.expected(mode,index,2)
			if prior_q>0:require(Evidence.valid({"version":2,"total_q":prior_q,"source":digest},mode,index),"Released V2 price retained")
			var version:int=Evidence.current_version(mode,index);var q:=Evidence.expected(mode,index,version)
			var source:={"ok":true,"mode":mode,"route":Evidence.ROUTES[index],"total_q":q,"source_signature":digest}
			var actual:=Evidence.capture(source)
			require(actual.get("version")==version and actual.get("total_q")==q and actual.is_read_only() and Evidence.valid(actual,mode,index),"New live source receipt uses exact released route price")
			current+=1
			source.total_q=q+1;require(Evidence.capture(source).is_empty(),"Forged new source price rejected before banking");mutated+=1
			var forged:=actual.duplicate();forged.version=999;require(not Evidence.valid(forged,mode,index),"Unknown receipt revision refused")
			forged=actual.duplicate();forged.source="z".repeat(64);require(not Evidence.valid(forged,mode,index),"Non-hex signature refused")
			if version>=2:
				forged=actual.duplicate();forged.total_q=q+1;require(not Evidence.valid(forged,mode,index),"Revised receipt debit forgery refused")
				if q!=old_q and mode!="normal":forged=actual.duplicate();forged.version=1;require(not Evidence.valid(forged,mode,index),"Revised q cannot pretend historical version")
	print("V11 source receipts history=%d current=%d forged=%d failures=%d"%[history,current,mutated,failures]);quit(int(failures>0))
