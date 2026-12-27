"""Audit the actual RC7-L42-Cyclic Windows ZIP; report imports and source provenance clues.

No permission is inferred from exact-byte matches alone. The candidate release
review must map generated originals and project derivations separately.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import zipfile
from collections import Counter
from hardening_pck_inventory import pack_directory, source_archives, git, sha, write_csv, require

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive",type=Path)
    p.add_argument("--archive-sha256",required=True)
    p.add_argument("--source",required=True)
    p.add_argument("--source-checkout",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    a=p.parse_args()
    require(sha(a.archive.read_bytes())==a.archive_sha256,"ZIP digest mismatch")
    with zipfile.ZipFile(a.archive) as z:
        require(z.testzip() is None,"Bad ZIP")
        build=json.loads(z.read("Build.json"))
        require(build["commit"]==a.source and build["candidate"]=="RC7-L42-Cyclic" and build["pressure_revision"]==20 and build["banking_profile"]=="Project Starfall RC7 L42 Cyclic","Wrong candidate")
        require(build["tree"]==git(a.source_checkout,"rev-parse",a.source+"^{tree}").decode().strip(),"Wrong root tree")
        require(build["game_tree"]==git(a.source_checkout,"rev-parse",a.source+":game").decode().strip(),"Wrong game tree")
        require(build["native_windows_entry_verified"] and build["isolated_export_entry_verified"] and build["engine"].startswith("4.7.2.stable"),"Missing native extracted entry")
        pack=z.read("ProjectStarfall.pck")
        require(sha(pack)==build["pack_sha256"] and sha(z.read("ProjectStarfall.exe"))==build["exe_sha256"],"Component hash mismatch")
        notices={name:sha(z.read(name)) for name in ("Godot-LICENSE.txt","Godot-COPYRIGHT.txt","Credits.txt")}
    entries=pack_directory(pack)
    archives,matches=source_archives(a.source_checkout,a.source)
    rows=[]
    for path,(payload,receipt) in sorted(entries.items()):
        if not path.endswith(".import"):continue
        source=path[:-7]
        mapped=re.findall(r'^path(?:\.[\w_-]+)?="res://([^"]+)"',payload.decode().rstrip("\0"),re.M)
        require(mapped and all(x in entries for x in mapped),"Unmapped import "+path)
        blob=git(a.source_checkout,"show",a.source+":game/"+source)
        digest=sha(blob)
        family="/".join(source.split("/")[:3] if source.startswith("rc/art/") else source.split("/")[:2])
        rows.append({"source":source,"family":family,"source_sha256":digest,
                     "exact_original_archive_matches":";".join(matches.get(digest,[])),
                     "packed_payloads":";".join(mapped),
                     "payload_sha256":";".join(entries[x][1]["payload_sha256"] for x in mapped)})
    a.out.mkdir(parents=True,exist_ok=True)
    write_csv(a.out/"imports.csv",rows)
    write_csv(a.out/"pack-directory.csv",[r for _,r in entries.values()])
    summary={"build":build,"archive_sha256":a.archive_sha256,"pck_entries":len(entries),
             "imports":len(rows),"source_families":dict(Counter(r["family"] for r in rows)),
             "exact_original_archive_matches":sum(bool(r["exact_original_archive_matches"]) for r in rows),
             "source_archives":archives,"notice_file_sha256":notices,
             "release_review":"Source mapping only; project origin review and final publication decision separate."}
    (a.out/"summary.json").write_text(json.dumps(summary,indent=2)+"\n",encoding="utf-8")
    print(json.dumps({k:summary[k] for k in ("pck_entries","imports","source_families","exact_original_archive_matches")},indent=2))

if __name__=="__main__":
    main()
