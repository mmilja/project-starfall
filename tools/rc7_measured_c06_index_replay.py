"""Optional exact-root certificate index-hash replay; never a source proof.

Generate all 48 original graphs using the committed generator and a matching
isolated fallback pack, retaining its raw logs under a separate local folder.
Bind the complete graph inventory to the exact fixed bank and verify its
row receipts before running matched component timing probes. No package,
release, proof cache, CI job or workflow is changed.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
import time

from rc7_certified_sources_package import (
    ROUTES, canonical_json, load_seed_bank, require, sha_file, strict_json,
    validate_shard,
)

ROOT = Path(__file__).resolve().parents[1]
FIELDS = ('dynamic_signature', 'density_signature', 'strategy_signature',
          'dynamic_receipts', 'density_receipts', 'strategy_receipts')
ENGINE = '4.7.2.stable.official.ed1daf0bf'


def identities(godot, pack):
    actual = {k: subprocess.check_output(['git', 'rev-parse', ref], cwd=ROOT, text=True).strip()
              for k, ref in [('commit', 'HEAD'), ('tree', 'HEAD^{tree}'), ('game_tree', 'HEAD:game')]}
    actual.update(engine=subprocess.check_output([str(godot), '--version'], text=True).strip(),
                  pack_sha256=sha_file(pack))
    proof = strict_json(pack.with_name('Build.json').read_bytes())
    require(all(proof[k] == v for k, v in actual.items()) and actual['engine'] == ENGINE
            and proof['isolated_export_entry_verified'] is True and proof['certified_sources'] is None,
            'Wrong exact fresh matching fallback pack')
    return actual


def validate_graphs(folder):
    expected, bank_sha, source_sha = load_seed_bank(ROOT / 'game/rc/rc7_cyclic_seed_bank_data.gd')
    rows, logs = {}, {}
    for route in ROUTES:
        path = folder / route / 'log'
        require(path.is_file() and not path.is_symlink(), 'Missing exact original generator log')
        data = path.read_text(encoding='utf-8')
        observed, _ = validate_shard(route, folder / route / 'out', data, expected)
        require(not (set(rows) & set(observed)), 'Duplicate actual graph across shards')
        rows.update(observed)
        logs[route] = sha_file(path)
    require(set(rows) == set(expected), 'Incomplete independently generated fixed-bank data')
    return [rows[k] for k in sorted(rows)], logs, bank_sha, source_sha


def replay_rows(text, rows, marker, finish):
    require(not any(l.startswith(('SCRIPT ERROR:', 'ERROR:', marker + ' FAIL ')) for l in text.splitlines()),
            'Unexpected probe error')
    require(text.splitlines().count(f'{marker} DONE roots=48 {finish}=48 failures=0') == 1,
            'Missing actual complete 48-root proof')
    actual = [strict_json(l.removeprefix(marker + ' ROW ')) for l in text.splitlines()
              if l.startswith(marker + ' ROW ')]
    require(len(actual) == len(rows) == 48, 'Incomplete actual probe coverage')
    for got, expected in zip(actual, rows):
        require(set(got) == {'route', 'root', 'mode', 'source_signature', 'total_q', 'hashes', 'manifest', 'arms_us'}
                and all(got[k] == expected[k] for k in ('route', 'root', 'mode', 'source_signature', 'total_q'))
                and got['hashes'] == [expected[k] for k in FIELDS]
                and got['manifest'] == expected['manifest_signature']
                and len(got['arms_us']) == 4 and all(type(t) is int and t > 0 for t in got['arms_us']),
                'Wrong exact digest row or replay timing')
    totals = [sum(r['arms_us'][i] for r in actual) for i in range(4)]
    return dict(roots=48, compared_calls=192, rows=actual, arm_totals_us=totals,
                paired_reduction=[1-totals[1]/totals[0], 1-totals[2]/totals[3]])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ('godot', 'pack', 'graphs', 'output'):
        parser.add_argument('--'+key, type=Path, required=True)
    args = parser.parse_args()
    godot, pack, folder, out = (getattr(args, k).resolve() for k in ('godot', 'pack', 'graphs', 'output'))
    identity = identities(godot, pack)
    rows, logs, bank_sha, source_sha = validate_graphs(folder)
    out.mkdir(parents=True, exist_ok=False)
    index = out/'actual-rows.json'
    index.write_bytes(canonical_json(rows))
    results = {}
    for variant, marker, control in [('snapshot','C06 SIX','manifest_negative_controls'),
                                     ('alias','C06 ALIAS','distinct_base_controls')]:
        script = ROOT/f'tools/rc7_measured_c06_index_{variant}_probe.gd'
        work = out/variant
        work.mkdir()
        for dir_name in ('data', 'config', 'cache', 'local'):
            (work/dir_name).mkdir()
        env = dict(os.environ, XDG_DATA_HOME=str(work/'data'), XDG_CONFIG_HOME=str(work/'config'),
                   XDG_CACHE_HOME=str(work/'cache'), APPDATA=str(work/'data'), LOCALAPPDATA=str(work/'local'))
        log = work/'replay.log'
        started = time.monotonic()
        with log.open('wb') as stream:
            result = subprocess.run([str(x) for x in (godot,'--headless','--audio-driver','Dummy',
                                    '--main-pack',pack,'--script',script,'--',index,folder)],
                                    stdout=stream, stderr=subprocess.STDOUT, cwd=work, env=env)
        require(result.returncode == 0, 'Actual component replay failed: '+log.read_text()[-2000:])
        results[variant] = replay_rows(log.read_text(encoding='utf-8'), rows, marker, control)
        results[variant].update(probe_sha256=sha_file(script), raw_log_sha256=sha_file(log),
                                whole_probe_seconds=time.monotonic()-started)
    require(identities(godot,pack)==identity and validate_graphs(folder)==(rows,logs,bank_sha,source_sha),
            'Input graph bytes or pack changed')
    report = dict(identity=identity, bank_sha256=bank_sha, bank_source_sha256=source_sha,
                  actual_graph_count=len(rows), actual_graph_bytes=sum(r['bytes'] for r in rows),
                  actual_rows_sha256=sha_file(index), original_generator_log_sha256=logs,
                  comparisons=results)
    (out/'report.json').write_bytes(canonical_json(report))
    print('C06 index replay complete: 48 roots in both comparisons')


if __name__ == '__main__':
    main()
