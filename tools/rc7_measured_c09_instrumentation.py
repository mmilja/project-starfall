"""Optional LOCAL-only instrumentation for the exact C8 cumulative game tree.
Never publish the patched game files; create a disposable checkout/pack only.
"""
import argparse
import pathlib
import subprocess

GAME = "9603c620880fcefcf998a6c32e22f8cbf8f869f4"

def replace_once(text, old, new):
    assert text.count(old) == 1, f"Unexpected source anchor {old!r}"
    return text.replace(old, new, 1)

def instrument(root):
    assert subprocess.check_output(["git", "rev-parse", "HEAD:game"], cwd=root, text=True).strip() == GAME
    assert not subprocess.check_output(["git", "status", "--porcelain", "--", "game"], cwd=root, text=True)
    file = root / "game/combat/sortie.gd"
    src = file.read_text()
    def r(old, new):
        nonlocal src
        src = replace_once(src, old, new)
    r("\t\t_terminal = _waves.terminal_scene().instantiate()\n",
      "\t\tvar c9_t:=Time.get_ticks_usec()\n\t\tvar c9_mount:Dictionary={}\n\t\t_terminal = _waves.terminal_scene().instantiate()\n\t\tc9_mount.instantiate=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n")
    r("\t\tif not TerminalCalibration.apply(_terminal,strategy_source):\n",
      "\t\tc9_mount.configure=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n\t\tif not TerminalCalibration.apply(_terminal,strategy_source):\n")
    r("\t\tadd_child(_terminal)\n\t\t_terminal.set_physics_process(false)\n",
      "\t\tc9_mount.calibration=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n\t\tadd_child(_terminal)\n\t\tc9_mount.add_child=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n\t\t_terminal.set_physics_process(false)\n")
    r("\t\t_terminal.apply_ui_scale(get_node(\"/root/LocalProfile\").profile.settings.get(\"UI scale\", 100))\n",
      "\t\tc9_mount.post_attach=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n\t\t_terminal.apply_ui_scale(get_node(\"/root/LocalProfile\").profile.settings.get(\"UI scale\", 100))\n\t\tc9_mount.ui_scale=Time.get_ticks_usec()-c9_t\n\t\tc9_t=Time.get_ticks_usec()\n")
    r('\t\t_wave_label.text = String(_terminal.name).capitalize() if private_core_ui() else "Wave %d / %d   %s" % [_waves.wave_index + 1, encounter.waves.size(), String(_terminal.name).capitalize()]\n',
      '\t\t_wave_label.text = String(_terminal.name).capitalize() if private_core_ui() else "Wave %d / %d   %s" % [_waves.wave_index + 1, encounter.waves.size(), String(_terminal.name).capitalize()]\n\t\tc9_mount.final_bind=Time.get_ticks_usec()-c9_t\n\t\tprint("C09 MOUNT "+JSON.stringify({"path":_terminal.scene_file_path,"time":run.elapsed_time,"phases_us":c9_mount}))\n')
    r("\t\t_terminal.resolve_step()\n\t\tif _terminal.outcome != Terminal.Outcome.FIGHTING:\n",
      "\t\tvar c9_finish_t:=Time.get_ticks_usec()\n\t\t_terminal.resolve_step()\n\t\tvar c9_finish:Dictionary={}\n\t\tif _terminal.outcome != Terminal.Outcome.FIGHTING:\n\t\t\tc9_finish.resolve=Time.get_ticks_usec()-c9_finish_t\n\t\t\tc9_finish_t=Time.get_ticks_usec()\n")
    r("\t\t\t%SalvageStatus.hide()\n\t\tif _terminal.core_destroyed():\n",
      "\t\t\t%SalvageStatus.hide()\n\t\t\tc9_finish.cleanup=Time.get_ticks_usec()-c9_finish_t\n\t\t\tc9_finish_t=Time.get_ticks_usec()\n\t\tif _terminal.core_destroyed():\n")
    r("\t\t\tif _terminal.outcome == Terminal.Outcome.VICTORY:\n\t\t\t\t_settle_tier_progression()\n\t\t\t\t_show_victory()\n\t\t\tqueue_redraw()\n\t\t\treturn\n\telse:\n",
      "\t\t\tif not c9_finish.is_empty():c9_finish.settlement=Time.get_ticks_usec()-c9_finish_t\n\t\t\tif _terminal.outcome == Terminal.Outcome.VICTORY:\n\t\t\t\tc9_finish_t=Time.get_ticks_usec()\n\t\t\t\t_settle_tier_progression()\n\t\t\t\t_show_victory()\n\t\t\t\tc9_finish.results=Time.get_ticks_usec()-c9_finish_t\n\t\t\tif not c9_finish.is_empty():print(\"C09 OUTCOME \"+JSON.stringify({\"path\":_terminal.scene_file_path,\"time\":run.elapsed_time,\"outcome\":int(_terminal.outcome),\"phases_us\":c9_finish}))\n\t\t\tqueue_redraw()\n\t\t\treturn\n\t\tif not c9_finish.is_empty():print(\"C09 OUTCOME \"+JSON.stringify({\"path\":_terminal.scene_file_path,\"time\":run.elapsed_time,\"outcome\":int(_terminal.outcome),\"phases_us\":c9_finish}))\n\telse:\n")
    r("func _private_result_actions() -> void:\n\tvar console",
      "func _private_result_actions() -> void:\n\tvar c9_action_t:=Time.get_ticks_usec()\n\tvar console")
    r("\t_refresh_result_progress(content,percent)\n\tif _cyclic_result_layout()",
      "\t_refresh_result_progress(content,percent)\n\tvar c9_progress_us:=Time.get_ticks_usec()-c9_action_t\n\tif _cyclic_result_layout()")
    r("\telif onward.visible and not onward.has_focus(): onward.grab_focus()\n\n\nfunc _style_result_offer",
      "\telif onward.visible and not onward.has_focus(): onward.grab_focus()\n\tprint(\"C09 ACTIONS \"+JSON.stringify({\"time\":run.elapsed_time,\"progress_us\":c9_progress_us,\"total_us\":Time.get_ticks_usec()-c9_action_t,\"practice\":is_private_lab()}))\n\n\nfunc _style_result_offer")
    file.write_text(src)
    for name in ("command_bastion", "expert_armada_admiral"):
        file = root / "game/combat" / (name + ".gd")
        src = file.read_text()
        path = f"res://rc/art/flagships/{name}.webp"
        before = f'@onready var _ceramic_hull := load("{path}") as Texture2D'
        after = f'''@onready var _ceramic_hull := _c09_observe_hull()

func _c09_observe_hull()->Texture2D:
	var cached:=ResourceLoader.has_cached("{path}")
	var t:=Time.get_ticks_usec()
	var result:=load("{path}") as Texture2D
	var elapsed:=Time.get_ticks_usec()-t
	print("C09 HULL "+JSON.stringify({{"path":"{path}","cached_before":cached,"load_us":elapsed}}))
	return result'''
        file.write_text(replace_once(src, before, after))

def add_trial(root):
    """LOCAL-only candidate: skip only Lab's second resource-panel rebuild.
    Keep all other actual result actions, styles, focus and authority.
    """
    file = root / "game/combat/sortie.gd"
    src = file.read_text()
    src = replace_once(src, "func _private_result_actions() -> void:", "func _private_result_actions(c9_refresh:=true) -> void:")
    src = replace_once(src, "\t_refresh_result_progress(content,percent)\n\tvar c9_progress_us", "\tif c9_refresh:_refresh_result_progress(content,percent)\n\tvar c9_progress_us")
    src = replace_once(src, '\t\t%SaveRetry.hide(); %NextSector.hide(); %SectorSelect.hide()\n\t\t_private_result_actions()\n\t\t%DefeatReturnButton.show(); _retry_button.show(); _retry_button.grab_focus()', '\t\t%SaveRetry.hide(); %NextSector.hide(); %SectorSelect.hide()\n\t\t_private_result_actions(not OS.has_environment("C09_TRIAL_SINGLE_PROGRESS"))\n\t\t%DefeatReturnButton.show(); _retry_button.show(); _retry_button.grab_focus()')
    file.write_text(src)

if __name__ == "__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--disposable-checkout", type=pathlib.Path, required=True)
    p.add_argument("--include-local-trial", action="store_true")
    args=p.parse_args()
    instrument(args.disposable_checkout.resolve())
    if args.include_local_trial:add_trial(args.disposable_checkout.resolve())
