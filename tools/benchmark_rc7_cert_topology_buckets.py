#!/usr/bin/env python3
"""Optional exact topology A/B on the full verified certified graph inventory.

The two variants are mechanically derived from the committed independent
generator; only the search among potential container identities differs.
The experiment never writes the required package/proof source.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import subprocess
import os
import time

from rc7_certified_sources_package import (
    INDEX_NAME, canonical_json, load_seed_bank, require, sha_bytes, sha_file, strict_json,
)

ROOT = Path(__file__).resolve().parents[1]
ENGINE = "4.7.2.stable.official.ed1daf0bf"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def topology_replacements():
    return (
        ("var containers:Array=[]", "var container_buckets:Dictionary={}\nvar container_count:=0", 1),
        ('''  for row in containers:
   if is_same(row[0],v):paths[path]=row[1];return
  containers.append([v,path]);paths[path]=path''', '''  var bucket_key:=Vector2i(typeof(v),v.size())
  var bucket:Array=container_buckets.get(bucket_key,[])
  for row in bucket:
   if is_same(row[0],v):paths[path]=row[1];return
  bucket.append([v,path]);container_buckets[bucket_key]=bucket;container_count+=1;paths[path]=path''', 1),
        ("containers=[];paths={}", "container_buckets={};container_count=0;paths={}", 2),
        ("\"container_count\":containers.size()", "\"container_count\":container_count", 1),
    )


def candidate_source(source):
    """Change only the independently verified topology container lookup.

    Type and size cannot differ for the same object during a non-mutating
    traversal. Keep is_same for every compatible candidate; content-equal but
    independently allocated containers remain distinct. Preserve insertion order.
    """
    for old,new,count in topology_replacements():
        require(source.count(old)==count, "Committed generator topology anchor changed")
        source=source.replace(old,new)
    return source


def reference_source(source):
    """Mechanically reverse only the exact candidate lookup, never other code."""
    for old,new,count in reversed(topology_replacements()):
        require(source.count(new)==count,"Bucketed generator topology anchor changed")
        source=source.replace(new,old)
    return source


def source_variants(source):
    original=source if "var containers:Array=[]" in source else reference_source(source)
    candidate=candidate_source(original)
    require(reference_source(candidate)==original and source in (original,candidate),"Topology source transformation differs outside exact lookup")
    return original,candidate


def isolate_topology(source):
    variables=source[source.index('var res_ids:Dictionary={}'):source.index('func _initialize()')]
    functions=source[source.index('func crawl('):source.index('func checked(')]
    require(variables and functions and functions.count('func topology(')==1,"Wrong independent topology source")
    return "extends RefCounted\n"+variables+functions


def validate_inventory(directory, proof, identity):
    index_path=directory/INDEX_NAME
    index=strict_json(index_path.read_bytes())
    require(index_path.read_bytes()==canonical_json(index) and sha_file(index_path)==proof['index_sha256'],"Wrong verified graph index")
    require(all(index[k]==identity[k] for k in ('commit','tree','game_tree','engine')) and
            index['base_pack_sha256']==identity['pack_sha256']==proof['base_pack_sha256'] and
            index['generator_sha256']==proof['generator_sha256'] and proof['source_commit']==identity['commit'] and
            proof['source_tree']==identity['tree'] and proof['game_tree']==identity['game_tree'] and proof['engine']==identity['engine'],
            "Wrong independent generator source")
    entries=index['entries']
    expected,bank_sha,bank_source_sha=load_seed_bank(ROOT/'game/rc/rc7_cyclic_seed_bank_data.gd')
    require(len(entries)==proof['roots']==48 and len({r['file'] for r in entries})==48 and
            {(r['route'],r['director'],r['root']) for r in entries}==set(expected) and
            index['bank_sha256']==bank_sha==proof['bank_sha256'] and
            index['bank_source_sha256']==bank_source_sha==proof['bank_source_sha256'],"Incomplete or wrong certified source inventory")
    require({p.name for p in directory.iterdir()}=={INDEX_NAME}|{r['file'] for r in entries},"Unexpected graph files")
    for row in entries:
        path=directory/row['file']
        require(Path(row['file']).name==row['file'] and path.is_file() and not path.is_symlink() and
                path.stat().st_size==row['bytes'] and sha_file(path)==row['sha256'],"Mismatched graph payload")
    return entries


def validate_log(text, entries):
    require(not any(line.startswith(('SCRIPT ERROR:','ERROR:','TOPOLOGY BUCKET FAIL')) for line in text.splitlines()),"Actual topology process error")
    require(text.splitlines().count('TOPOLOGY BUCKET CONTROL containers=3 exact=true')==1 and
            text.splitlines().count('TOPOLOGY BUCKET DONE roots=48 failures=0')==1,"Missing exact actual topology controls")
    rows=[strict_json(l.removeprefix('TOPOLOGY BUCKET ROW ')) for l in text.splitlines() if l.startswith('TOPOLOGY BUCKET ROW ')]
    require(len(rows)==len(entries)==48,"Incomplete exact graph topology comparison")
    for r,e in zip(rows,entries):
        require(set(r)=={'route','root','mode','topology_signature','aliases','external','containers','arms_usec'} and
                all(r[k]==e[k] for k in ('route','root','mode','topology_signature')) and r['aliases']==e['alias_witnesses'] and
                r['external']==e['external_witnesses'] and type(r['containers']) is int and r['containers']>0 and
                len(r['arms_usec'])==4 and all(type(t) in (int,float) and t>0 for t in r['arms_usec']),"Exact topology comparison row differs")
    totals=[sum(r['arms_usec'][i] for r in rows) for i in range(4)]
    gains=[1-totals[1]/totals[0],1-totals[2]/totals[3]]
    return {"roots":48,"compared_topology_calls":192,"complete_exact_bytes":True,"arm_totals_usec":totals,
            "paired_reduction":gains,"material_both_arms":all(g>=.10 for g in gains),"rows":rows}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for name in ('godot','pack','graphs','proof','output'):
        parser.add_argument('--'+name,type=Path,required=True)
    parser.add_argument('--expected-head',required=True)
    args=parser.parse_args();godot,pack,graphs,proof_path,out=(getattr(args,n).resolve() for n in ('godot','pack','graphs','proof','output'))
    identity={k:git('rev-parse',ref) for k,ref in (('commit','HEAD'),('tree','HEAD^{tree}'),('game_tree','HEAD:game'))}
    identity['engine']=subprocess.check_output([str(godot),'--version'],text=True).strip()
    require(identity['commit']==args.expected_head and identity['engine']==ENGINE,"Wrong exact source/editor")
    build=strict_json(pack.with_name('Build.json').read_bytes());identity['pack_sha256']=sha_file(pack)
    require(all(build[k]==identity[k] for k in identity) and build['isolated_export_entry_verified'] is True,"Wrong matching verified pack")
    source=subprocess.check_output(['git','show','HEAD:tools/rc7_certified_sources_generate.gd'],cwd=ROOT,text=True)
    original_source,bucket_source=source_variants(source)
    proof=strict_json(proof_path.read_bytes());require(proof['generator_sha256']==sha_bytes(original_source.encode('utf-8')),"Reference generator differs from actual independent proof")
    entries=validate_inventory(graphs,proof,identity)
    out.mkdir(parents=True,exist_ok=False)
    reference=out/'topology-reference.gd';reference.write_text(isolate_topology(original_source),encoding='utf-8')
    candidate=out/'topology-bucket.gd';candidate.write_text(isolate_topology(bucket_source),encoding='utf-8')
    for name in ('home','data','config','cache','appdata','localappdata'):(out/name).mkdir()
    env=os.environ.copy();env.update(HOME=str(out/'home'),XDG_DATA_HOME=str(out/'data'),XDG_CONFIG_HOME=str(out/'config'),
                                    XDG_CACHE_HOME=str(out/'cache'),APPDATA=str(out/'appdata'),LOCALAPPDATA=str(out/'localappdata'))
    env.pop('RC7_CERTIFIED_GENERATOR',None)
    log=out/'topology-comparison.log'
    with log.open('wb') as f:
        result=subprocess.run([str(x) for x in (godot,'--headless','--audio-driver','Dummy','--main-pack',pack,'--script',
                               ROOT/'tools/rc7_cert_topology_bucket_probe.gd','--',reference,candidate,graphs)],
                              cwd=out,env=env,stdout=f,stderr=subprocess.STDOUT)
    require(result.returncode==0,"Actual topology comparison process failed: "+log.read_text()[-2500:])
    receipt=validate_log(log.read_text(encoding='utf-8'),entries)
    require(sha_file(pack)==identity['pack_sha256'] and validate_inventory(graphs,proof,identity)==entries,
            "Input package or certified graph bytes changed")
    receipt.update(identity=identity,index_sha256=proof['index_sha256'],reference_sha256=sha_file(reference),
                   candidate_sha256=sha_file(candidate),raw_log_sha256=sha_file(log))
    (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
    print({k:v for k,v in receipt.items() if k!='rows'},flush=True)


if __name__=='__main__':main()
