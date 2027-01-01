extends "measured_cycle03_natural_terminal_probe.gd"
## Additional diagnostic policy only: hold the already-approved boss fire
## command and maintain geometry-aware aim through a sealed core once both
## supports have naturally been destroyed. Do not modify the ordinary pilot.
func curve_safe_target(scene:Sortie,desired:float)->float:
	var boss:=scene._terminal
	if boss!=null and scene._cannon.module_id=="crossline_cannon" and boss.hp.size()==3 and boss.hp[1]==0 and boss.hp[2]==0 and not boss.exposed(0):
		desired=primary_target_x(scene,boss.target_center(0))
	return super.curve_safe_target(scene,desired)
