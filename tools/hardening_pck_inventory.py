#!/usr/bin/env python3
"""Verify a SHA-pinned Windows Godot 4.7.2 pack inventory; no license inference."""
import argparse, csv, hashlib, io, json, pathlib, re, struct, subprocess, zipfile

def sha(b): return hashlib.sha256(b).hexdigest()
def require(ok, message):
    if not ok: raise ValueError(message)
def git(repo, *args):
    return subprocess.check_output(["git", "-C", str(repo), *args])
def pack_directory(data):
    require(len(data) >= 44 and data[:4] == b"GDPC", "Not a complete Godot pack header")
    require(struct.unpack_from("<IIII",data,4)==(4,4,7,2),"Unexpected pack version")
    flags, = struct.unpack_from("<I",data,20)
    require(flags==2, "Unsupported encrypted or absolute pack")
    base, directory = struct.unpack_from("<QQ",data,24)
    require(40 <= base < directory and directory + 4 <= len(data),"Directory bounds")
    count,=struct.unpack_from("<I",data,directory); pos=directory+4
    require(0<count<100000,"Invalid directory count")
    entries={}; payload_ranges=[]
    for _ in range(count):
        require(pos + 4 <= len(data), "Missing packed path size")
        size,=struct.unpack_from("<I",data,pos);pos+=4
        require(0<size<=4096 and pos+size+36<=len(data),"Invalid path bounds")
        path=data[pos:pos+size].rstrip(b"\0").decode();pos+=size
        offset,length=struct.unpack_from("<QQ",data,pos);pos+=16
        digest=data[pos:pos+16];pos+=16
        entry_flags,=struct.unpack_from("<I",data,pos);pos+=4
        pure=pathlib.PurePosixPath(path)
        # Exact exported file identity is relative, canonical POSIX syntax.
        # Do not silently normalize a different directory spelling or permit
        # a platform-specific separator/drive or embedded NUL/control byte.
        require(bool(path) and path != "." and not pure.is_absolute() and ".." not in pure.parts
                and pure.as_posix() == path and not re.search(r"[\x00-\x1f\\:]", path)
                and path not in entries,
                "Noncanonical or duplicate packed name")
        require(entry_flags==0 and base+offset+length<=directory,"Unsupported flags or payload bounds")
        if length:
            payload_ranges.append((base+offset, base+offset+length, path))
        payload=data[base+offset:base+offset+length]
        require(hashlib.md5(payload).digest()==digest,"Packed payload MD5 mismatch: "+path)
        entries[path]=(payload,{"path":path,"offset":base+offset,"size":length,"pck_md5":digest.hex(),"payload_sha256":sha(payload)})
    require(pos==len(data),"Unexpected trailing directory bytes")
    # Actual exports have disjoint nonempty storage ranges. Distinct names
    # must not silently attest one shared (or partially aliased) payload.
    # Empty files consume no range and ordinary alignment gaps are allowed.
    payload_ranges.sort()
    for previous, current in zip(payload_ranges, payload_ranges[1:]):
        require(previous[1] <= current[0], "Overlapping packed payload ranges: "+previous[2]+" / "+current[2])
    return entries

def source_archives(repo,ref):
    packs="assets/packs/"
    split=json.loads(git(repo,"show",ref+":"+packs+"split-packs.json"))
    names=git(repo,"ls-tree","-r","--name-only",ref,"assets/packs").decode().splitlines()
    archives={}; matches={}
    for path in names:
        if path.endswith(".zip"):
            archives[path.rsplit("/",1)[1]]=git(repo,"show",ref+":"+path)
    for name,item in split.items():
        pieces=[]
        for part in item["parts"]:
            data=git(repo,"show",ref+":"+packs+part["path"])
            require(sha(data)==part["sha256"],"Split part digest mismatch")
            pieces.append(data)
        data=b"".join(pieces)
        require(len(data)==item["size"] and sha(data)==item["sha256"],"Split archive digest mismatch")
        archives[name]=data
    summaries={}
    for name,data in sorted(archives.items()):
        z=zipfile.ZipFile(io.BytesIO(data)); paths=[x for x in z.namelist() if not x.endswith("/")]
        summaries[name]={"sha256":sha(data),"entries":len(paths),
                         "terms_like_paths":[x for x in paths if re.search(r"licen[cs]e|copying|terms|copyright|notice",x,re.I)],
                         "readme_paths":[x for x in paths if "readme" in x.lower()]}
        for path in paths:
            digest=sha(z.read(path));matches.setdefault(digest,[]).append(name+":"+path)
    return summaries,matches

def write_csv(path,rows):
    if not rows:return
    with path.open("w",newline="",encoding="utf-8") as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)

def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument("artifact",type=pathlib.Path);a.add_argument("--archive-sha256",required=True)
    a.add_argument("--commit",required=True);a.add_argument("--tree",required=True)
    a.add_argument("--source-checkout",type=pathlib.Path,required=True);a.add_argument("--source-ref",required=True)
    a.add_argument("--out",type=pathlib.Path,required=True);args=a.parse_args()
    require(git(args.source_checkout,"rev-parse",args.source_ref+"^{tree}").decode().strip()==args.tree,"Source tree mismatch")
    wrapper=zipfile.ZipFile(args.artifact)
    zipname=[n for n in wrapper.namelist() if n.endswith(".zip")]
    require(len(zipname)==1,"Expected one inner candidate archive")
    inner=wrapper.read(zipname[0]);require(sha(inner)==args.archive_sha256,"Candidate checksum mismatch")
    candidate=zipfile.ZipFile(io.BytesIO(inner))
    require(candidate.read("Build.txt").decode().splitlines()[0]==args.commit,"Build.txt commit mismatch")
    require("Godot 4.7.2" in candidate.read("Build.txt").decode(),"Wrong build version")
    pack=candidate.read("ProjectStarfall.pck");entries=pack_directory(pack)
    archives,matches=source_archives(args.source_checkout,args.source_ref)
    rows=[];families={}
    for path,(payload,receipt) in sorted(entries.items()):
        if not path.endswith(".import"):continue
        source=path[:-7]
        mapped=re.findall(r'^path(?:\.[\w_-]+)?="res://([^"]+)"',payload.decode().rstrip("\0"),re.M)
        require(len(mapped)>0 and all(x in entries for x in mapped),"Unmapped actual import "+path)
        src=git(args.source_checkout,"show",args.source_ref+":game/"+source)
        digest=sha(src);found=matches.get(digest,[])
        fam=source.split("/")[1] if source.startswith("art/") else source.split("/")[0]
        row={"source":source,"source_sha256":digest,"source_bytes":len(src),"family":fam,
             "packed_import":path,"import_sha256":receipt["payload_sha256"],
             "packed_payloads":";".join(mapped),"payload_sha256":";".join(entries[x][1]["payload_sha256"] for x in mapped),
             "exact_source_archive_matches":";".join(found),"permission_status":"not verified"}
        rows.append(row)
        f=families.setdefault(fam,{"count":0,"exact_archive_match":0,"no_exact_archive_match":0})
        f["count"]+=1;f["exact_archive_match" if found else "no_exact_archive_match"]+=1
    args.out.mkdir(parents=True,exist_ok=True)
    allrows=[d for _,d in entries.values()]
    for i in range(0,len(allrows),300):write_csv(args.out/f"pack-directory-{i//300+1:02d}.csv",allrows[i:i+300])
    for fam in families:write_csv(args.out/(fam+".csv"),[r for r in rows if r["family"]==fam])
    notices={n:sha(candidate.read(n)) for n in ["Godot-LICENSE.txt","Godot-COPYRIGHT.txt","Credits.txt"] if n in candidate.namelist()}
    require(len(notices)==3,"Expected every engine and credits notice file")
    summary={"candidate_commit":args.commit,"source_tree":args.tree,"archive_sha256":sha(inner),"pck_sha256":sha(pack),
             "pck_entries":len(entries),"validated_imports":len(rows),"mapped_payloads":sum(len(r["packed_payloads"].split(";")) for r in rows),
             "families":families,"source_archives":archives,"notice_file_sha256":notices,"permission_clearance":False}
    (args.out/"summary.json").write_text(json.dumps(summary,indent=2)+"\n")
    print(json.dumps(summary,indent=2))
if __name__=="__main__":main()
