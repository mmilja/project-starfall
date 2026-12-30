#!/usr/bin/env python3
"""Opt-in S09 audio teardown attribution. Exact authored source test unchanged.

Run against an authorized disposable checkout of the exact candidate, with
the official 4.7.2 console Godot, after normal source import. All temporary
profiles are isolated and logs remain in the explicitly chosen output folder.
This diagnostic does not edit the checked-out test or any production file.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

FIXTURE = Path("tools/s09_strategy_grammar_smoke.gd")
EXPECTED_BLOB = "269415dff0866a1cbe40c8e754d0ea2475679a95"
ENGINE = "4.7.2.stable.official.ed1daf0bf"
MARKER = "S09 actual mode sources=4 scenes=4 failures=0"
IMMEDIATE = b'\t\tfor audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null'
DRAINED = b"""\t\t# Diagnostic-only mixer acknowledgement after all original assertions.
\t\tfor audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop()
\t\tfor i in 3:await process_frame
\t\tOS.delay_msec(75)
\t\tfor i in 2:await process_frame
\t\tfor audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null"""
ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
LEAK_COUNT = re.compile(r"(\d+) ObjectDB instances were leaked at exit")
RESOURCE_COUNT = re.compile(r"(\d+) resources still in use at exit")


def git_blob(data):
    return hashlib.sha1(f"blob {len(data)}\0".encode()+data).hexdigest()


def saved_files(root):
    return {str(p.relative_to(root)).replace(os.sep, "/"):hashlib.sha256(p.read_bytes()).hexdigest()
            for p in root.rglob("*") if p.is_file() and (p.name.endswith(".save") or
                ".save." in p.name)}


def isolated_environment(profile):
    profile.mkdir()
    env=os.environ.copy()
    for key,path in {"APPDATA":profile,"LOCALAPPDATA":profile/"local",
                     "XDG_DATA_HOME":profile,"XDG_CONFIG_HOME":profile/"config",
                     "XDG_CACHE_HOME":profile/"cache"}.items():
        path.mkdir(parents=True,exist_ok=True)
        env[key]=str(path)
    return env


def engine_command(args,fixture):
    # Match the existing full packaging S09 invocation, only add verbose.
    return [str(args.godot),"--headless","--verbose","--path",str(args.repo/"game"),
            "--fixed-fps","60","--script",str(fixture),"res://rc/private_core_entry.tscn"]


def bootstrap_expected_profile(args):
    # The fresh profile autoload normally creates a default settings file.
    # Measure that exact allowed initial write separately: neither S09
    # condition may subsequently alter it or add a campaign/Lab/backup.
    with tempfile.TemporaryDirectory(prefix="starfall-c06-boot-only-") as tmp:
        root=Path(tmp)
        profile=root/"profile"
        env=isolated_environment(profile)
        fixture=root/"boot_only.gd"
        fixture.write_text("""extends SceneTree
func _initialize()->void:
	call_deferred("verify")
func verify()->void:
	var live:=root.get_node("LocalProfile")
	var ok:bool=live.profile==live.fresh_profile() and FileAccess.file_exists(live.save_path)
	print("RC7 AUDIO C06 BOOT DEFAULT ",ok)
	quit(0 if ok else 1)
""",encoding="utf-8")
        result=subprocess.run(engine_command(args,fixture),cwd=args.repo,env=env,
                              stdout=subprocess.PIPE,stderr=subprocess.STDOUT,check=False)
        text=result.stdout.decode("utf-8",errors="replace")
        (args.out/"boot-default.log").write_text(text,encoding="utf-8")
        if result.returncode or "RC7 AUDIO C06 BOOT DEFAULT true" not in ANSI.sub("",text):
            raise SystemExit("Fresh default profile witness failed")
        expected=saved_files(profile)
        if not any(name.endswith("/settings.save") for name in expected) or any("never-save" in name for name in expected):
            raise SystemExit(f"Unexpected fresh profile writes: {expected}")
        return expected


def capture(args, fixture, label, index, expected_profile):
    with tempfile.TemporaryDirectory(prefix=f"starfall-c06-{label}-") as tmp:
        profile=Path(tmp)/"profile"
        env=isolated_environment(profile)
        command=engine_command(args,fixture)
        before=saved_files(profile)
        result = subprocess.run(command,cwd=args.repo,env=env,stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT,check=False)
        after=saved_files(profile)
        raw=result.stdout.decode("utf-8",errors="replace")
        path=args.out/f"{label}-{index}.log"
        path.write_text(raw,encoding="utf-8")
        lines=ANSI.sub("",raw).splitlines()
        failures=[line for line in lines if "SCRIPT ERROR:" in line or
                  (line.startswith("ERROR:") and not RESOURCE_COUNT.search(line))]
        source_rows=[line for line in lines if line.startswith("S09 mode ")]
        leaks=[line for line in lines if "Leaked instance:" in line or
               "Resource still in use:" in line or "Orphan StringName:" in line]
        audio_leaks=[line for line in leaks if
                     re.search(r"AudioStream|AudioStreamPlayback|OggPacket|Vorbis|/audio/",line,re.I)]
        counts=[int(x.group(1)) for line in lines if (x:=LEAK_COUNT.search(line))]
        resources=[int(x.group(1)) for line in lines if (x:=RESOURCE_COUNT.search(line))]
        ok = (result.returncode==0 and lines.count(MARKER)==1 and len(source_rows)==4
              and not failures and not before and after==expected_profile)
        row={"label":label,"repeat":index,"exit":result.returncode,"original_s09_passed":ok,
             "source_rows":source_rows,"leaked_objects":sum(counts),
             "resources_still_in_use":sum(resources),"verbose_leak_lines":leaks,
             "audio_related_leak_lines":audio_leaks,"other_errors":failures,
             "profile_before":before,"profile_after":after,"log":path.name}
        print(json.dumps({key:row[key] for key in ["label","repeat","original_s09_passed",
                   "leaked_objects","resources_still_in_use","audio_related_leak_lines"]}),flush=True)
        return row


def capture_matched(args,label,index,expected_profile):
    fixture=args.repo/"tools/rc7_audio_cleanup_matched_probe.gd"
    with tempfile.TemporaryDirectory(prefix=f"starfall-c06-matched-{label}-") as tmp:
        profile=Path(tmp)/"profile"
        env=isolated_environment(profile)
        command=engine_command(args,fixture)
        if label=="drained":command.extend(["--","--drained"])
        result=subprocess.run(command,cwd=args.repo,env=env,stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT,check=False)
        after=saved_files(profile)
        raw=result.stdout.decode("utf-8",errors="replace")
        path=args.out/f"matched-{label}-{index}.log"
        path.write_text(raw,encoding="utf-8")
        lines=ANSI.sub("",raw).splitlines()
        marker="RC7 AUDIO C06 MATCHED "
        markers=[line[len(marker):] for line in lines if line.startswith(marker)]
        data=json.loads(markers[0]) if len(markers)==1 else {}
        errors=[line for line in lines if "SCRIPT ERROR:" in line or
                (line.startswith("ERROR:") and not RESOURCE_COUNT.search(line))]
        leaks=[line for line in lines if "Leaked instance:" in line or
               "Resource still in use:" in line or "Orphan StringName:" in line]
        audio_leaks=[line for line in leaks if
                     re.search(r"AudioStream|AudioStreamPlayback|OggPacket|Vorbis|/audio/",line,re.I)]
        counts=[int(x.group(1)) for line in lines if (x:=LEAK_COUNT.search(line))]
        resources=[int(x.group(1)) for line in lines if (x:=RESOURCE_COUNT.search(line))]
        ok=(result.returncode==0 and len(data.get("routes",[]))==4 and
            data.get("profile_unchanged") and data.get("failures")==0 and
            data.get("drained")== (label=="drained") and after==expected_profile and not errors)
        row={"label":label,"repeat":index,"passed":bool(ok),"exit":result.returncode,
             "routes":data.get("routes",[]),"profile_after":after,"leaked_objects":sum(counts),
             "resources_still_in_use":sum(resources),"verbose_leak_lines":leaks,
             "audio_related_leak_lines":audio_leaks,"other_errors":errors,"log":path.name}
        print(json.dumps({key:row[key] for key in ["label","repeat","passed","leaked_objects",
                   "resources_still_in_use","audio_related_leak_lines"]}),flush=True)
        return row


def route_facts(row):
    # The source/receipt/profile must be identical across actual deterministic
    # mounts; pre-stop active mixer state is observed, not part of game facts.
    return [{k:v for k,v in route.items() if k!="audio_slots"} for route in row["routes"]]


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True)
    parser.add_argument("--repo",type=Path,required=True)
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--repeats",type=int,default=3)
    parser.add_argument("--matched-repeats",type=int,default=2)
    args=parser.parse_args()
    args.godot=args.godot.resolve()
    args.repo=args.repo.resolve()
    args.out=args.out.resolve()
    if not 2 <= args.repeats <= 10 or not 2 <= args.matched_repeats <= 10:
        parser.error("Both repeat counts must be between 2 and 10")
    baseline=args.repo/FIXTURE
    baseline_bytes=baseline.read_bytes().replace(b"\r\n",b"\n")
    if git_blob(baseline_bytes)!=EXPECTED_BLOB or baseline_bytes.count(IMMEDIATE)!=1:
        raise SystemExit("Exact expected S09 fixture or sole cleanup anchor changed; re-audit instead of patching blindly")
    engine=subprocess.check_output([str(args.godot),"--version"],text=True).strip()
    if not engine.startswith(ENGINE):
        raise SystemExit(f"Wrong Godot version: {engine}")
    commit=subprocess.check_output(["git","rev-parse","HEAD"],cwd=args.repo,text=True).strip()
    tree=subprocess.check_output(["git","rev-parse","HEAD^{tree}"],cwd=args.repo,text=True).strip()
    args.out.mkdir(parents=True,exist_ok=True)
    expected_profile=bootstrap_expected_profile(args)
    rows=[]
    with tempfile.TemporaryDirectory(prefix="starfall-c06-test-only-") as temp:
        variant=Path(temp)/"s09_audio_drain_variant.gd"
        variant_bytes=baseline_bytes.replace(IMMEDIATE,DRAINED)
        if variant_bytes.replace(DRAINED,IMMEDIATE)!=baseline_bytes:
            raise SystemExit("Other original fixture bytes changed")
        variant.write_bytes(variant_bytes)
        for i in range(1,args.repeats+1):
            # Fresh processes; alternate the order to reduce systematic warm-up bias.
            order=[("immediate",baseline),("drained",variant)]
            if i%2==0:order.reverse()
            for label,path in order:
                rows.append(capture(args,path,label,i,expected_profile))
    source_equal=all(row["source_rows"]==rows[0]["source_rows"] for row in rows)
    matched=[]
    for i in range(1,args.matched_repeats+1):
        order=["immediate","drained"] if i%2 else ["drained","immediate"]
        for label in order:matched.append(capture_matched(args,label,i,expected_profile))
    matched_equal=all(route_facts(row)==route_facts(matched[0]) for row in matched)
    matched_pass=all(row["passed"] for row in matched) and matched_equal
    checks=all(row["original_s09_passed"] for row in rows) and source_equal and matched_pass
    immediate=[r for r in rows if r["label"]=="immediate"]
    drained=[r for r in rows if r["label"]=="drained"]
    # Audio attribution only from explicit verbose instance/resource identity,
    # never from counts alone. A nonreproduced baseline is inconclusive.
    report={"schema":1,"commit":commit,"tree":tree,"engine":engine,
            "original_fixture_git_blob":git_blob(baseline_bytes),
            "test_only_variant_git_blob":git_blob(variant_bytes),
            "all_original_assertions_and_profile_bytes_pass":checks,
            "expected_fresh_boot_profile":expected_profile,
            "fixed_authored_source_rows_equal":source_equal,
            "matched_actual_packet_source_receipt_profile_equal":matched_equal,
            "matched_actual_routes_pass":matched_pass,
            "immediate_audio_leak_reproductions":sum(bool(r["audio_related_leak_lines"]) for r in immediate),
            "drained_audio_leak_reproductions":sum(bool(r["audio_related_leak_lines"]) for r in drained),
            "immediate_any_leak_reproductions":sum(bool(r["leaked_objects"] or r["resources_still_in_use"]) for r in immediate),
            "drained_any_leak_reproductions":sum(bool(r["leaked_objects"] or r["resources_still_in_use"]) for r in drained),
            "matched_immediate_audio_leak_reproductions":sum(bool(r["audio_related_leak_lines"]) for r in matched if r["label"]=="immediate"),
            "matched_drained_audio_leak_reproductions":sum(bool(r["audio_related_leak_lines"]) for r in matched if r["label"]=="drained"),
            "runs":rows,"matched_runs":matched}
    (args.out/"verification.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
    print("RC7 AUDIO C06 TEARDOWN "+json.dumps({k:v for k,v in report.items() if k not in ["runs","matched_runs"]}),flush=True)
    if not checks:
        raise SystemExit("At least one original assertion/profile/source comparison failed")


if __name__=="__main__":
    main()
