extends SceneTree
const Budget:=preload("res://combat/pressure/budget_run.gd")
func _initialize()->void:
	var rows:Array[Dictionary]=[
		{"id":&"a","wave":&"a","kind":"packet","debit_q":8,"start_q":0,"end_q":8,"variant":"a"},
		{"id":&"b","wave":&"b","kind":"packet","debit_q":6,"start_q":8,"end_q":14,"variant":"b"},
		{"id":&"c","wave":&"c","kind":"gate","debit_q":10,"start_q":14,"end_q":24,"variant":"c"},
		{"id":&"d","wave":&"d","kind":"terminal","debit_q":0,"start_q":24,"end_q":24,"variant":"d"}]
	var single:=Budget.new(rows,24)
	if not single.begin_lab_window(1) or not single.commit(1,&"b") or not single.settle(1,false) or single.commit(2,&"c"):printerr("Legacy single receipt bypass");quit(1);return
	var chain:=Budget.new(rows,24)
	if chain.begin_lab_window(1,3) or not chain.begin_lab_window(1,2) or chain.commit(2,&"c") or not chain.commit(1,&"b") or not chain.settle(1,false) or not chain.commit(2,&"c") or chain.settle(2,true) or not chain.settle(2,false) or chain.commit(3,&"d") or chain.ended or chain.events().size()!=4 or chain.resolved_q!=24:printerr("Chain receipt authority failed");quit(1);return
	var death:=Budget.new(rows,24)
	if not death.begin_lab_window(1,2) or not death.commit(1,&"b"):quit(1);return
	death.stop()
	if not death.failed or not death.ended or death.commit(2,&"c") or death.events().back().event!="loss":quit(1);return
	print("L25 exact chain budget checks=3 failures=0");quit()
