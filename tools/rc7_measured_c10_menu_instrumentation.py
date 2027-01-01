"""LOCAL-only profiler and optional same-call menu presentation trial.

Exact original C9 game tree required. The actual launch checks stay original.
Never publish the disposable patched game file or diagnostic pack.
"""
import argparse
import pathlib
import subprocess

GAME = "d9e7211fc23a9e1ba411221d01476455a02081af"

def replace_once(text, old, new):
    assert text.count(old) == 1, f"Unexpected exact anchor {old!r}"
    return text.replace(old, new, 1)

def instrument(root):
    assert subprocess.check_output(["git", "rev-parse", "HEAD:game"], cwd=root, text=True).strip() == GAME
    assert not subprocess.check_output(["git", "status", "--porcelain", "--", "game"], cwd=root, text=True)
    file = root / "game/ui/navigation.gd"
    src = file.read_text()
    def r(old,new):
        nonlocal src
        src=replace_once(src,old,new)
    r('\tif _private_page == "campaign":\n\t\t_private_text("Campaign"',
      '\tif _private_page == "campaign":\n\t\tvar c10_started:=Time.get_ticks_usec()\n\t\tvar c10_record_elapsed:=0\n\t\tvar c10_trial:=OS.has_environment("C10_TRIAL_PAIR")\n\t\t_private_text("Campaign"')
    r('\t\t_campaign_tag(section,"normal")\n\t\tvar mode_records',
      '\t\t_campaign_tag(section,"normal")\n\t\tvar c10_normal:=Time.get_ticks_usec()-c10_started\n\t\tvar mode_records')
    r('\t\tvar qualified: bool = mode_records.private_live_candidate_completed(store)\n',
      '\t\tvar c10_t:=Time.get_ticks_usec()\n\t\tvar qualified: bool = mode_records.private_live_candidate_completed(store)\n\t\tc10_record_elapsed+=Time.get_ticks_usec()-c10_t\n')
    r('\t\tvar expert_replay:=qualified and expert_records.unlocked(store,NormalCampaign.CHAIN[0])\n',
      '\t\tc10_t=Time.get_ticks_usec()\n\t\tvar expert_replay:=qualified and expert_records.unlocked(store,NormalCampaign.CHAIN[0])\n\t\tc10_record_elapsed+=Time.get_ticks_usec()-c10_t\n')
    r('\t\t\tvar eb_ready:bool=not full_records.parent_witness(store,"expert_bullet_campaign").is_empty()\n',
      '\t\t\tc10_t=Time.get_ticks_usec()\n\t\t\tvar eb_ready:bool=not full_records.parent_witness(store,"expert_bullet_campaign").is_empty()\n\t\t\tc10_record_elapsed+=Time.get_ticks_usec()-c10_t\n')
    r('\t\t\tfor mode_id in full_records.MODES:\n\t\t\t\tvar replay_mode:String=mode_id',
      '\t\t\t# Optional trial computes only the two display flags within this synchronous build.\n\t\t\t# Actual replay callback and Launch still use FullBulletRecords.unlocked unchanged.\n\t\t\tvar c10_valid:=false\n\t\t\tif c10_trial:\n\t\t\t\tc10_t=Time.get_ticks_usec()\n\t\t\t\tc10_valid=preload("res://rc/private_scope.gd").integrated_store(store) and full_records.valid(store.profile.get(full_records.KEY,{}),store.profile,store)\n\t\t\t\tc10_record_elapsed+=Time.get_ticks_usec()-c10_t\n\t\t\tfor mode_id in full_records.MODES:\n\t\t\t\tvar replay_mode:String=mode_id')
    r('\t\t\t\tvar replay_available:bool=full_records.unlocked(store,replay_mode,NormalCampaign.CHAIN[0])\n',
      '\t\t\t\tc10_t=Time.get_ticks_usec()\n\t\t\t\tvar replay_available:bool=(c10_valid and not store.profile[full_records.KEY][replay_mode].campaigns.is_empty()) if c10_trial else full_records.unlocked(store,replay_mode,NormalCampaign.CHAIN[0])\n\t\t\t\tc10_record_elapsed+=Time.get_ticks_usec()-c10_t\n')
    r('\t\tif _campaign_mode!="normal":\n\t\t\tfirst=options.get_node("CampaignModeTabs/CampaignTab"+_campaign_mode.to_pascal_case()) as Button\n\telif _private_page == "extras":',
      '\t\tif _campaign_mode!="normal":\n\t\t\tfirst=options.get_node("CampaignModeTabs/CampaignTab"+_campaign_mode.to_pascal_case()) as Button\n\t\tprint("C10 BUILD "+JSON.stringify({"body_us":Time.get_ticks_usec()-c10_started,"normal_us":c10_normal,"record_us":c10_record_elapsed,"trial":c10_trial}))\n\telif _private_page == "extras":')
    file.write_text(src)
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--disposable-checkout",type=pathlib.Path,required=True)
    instrument(p.parse_args().disposable_checkout.resolve())
