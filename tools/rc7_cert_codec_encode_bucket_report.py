"""Validate complete optional encoder A/B receipts against an authenticated prior graph index."""
import argparse
import json
import subprocess
from pathlib import Path

from rc7_certified_sources_package import require, strict_json, sha_file, sha_bytes
from benchmark_rc7_cert_topology_buckets import validate_inventory


def compare(text, entries):
    lines = text.splitlines()
    require(not any(line.startswith(('SCRIPT ERROR:', 'ERROR:', 'ENCODE BUCKET FAIL')) for line in lines),
            'Actual encoder comparison failed')
    require(lines.count('ENCODE BUCKET CONTROL exact=true') == 1 and
            lines.count('ENCODE BUCKET DONE roots=48 failures=0') == 1, 'Missing encoder controls or completion')
    rows = [strict_json(line.removeprefix('ENCODE BUCKET ROW ')) for line in lines if line.startswith('ENCODE BUCKET ROW ')]
    require(len(rows) == len(entries) == 48, 'Incomplete actual encoder comparison')
    for row, entry in zip(rows, entries):
        require(set(row) == {'route', 'root', 'sha256', 'graph_bytes', 'arms_usec'} and
                all(row[k] == entry[k] for k in ('route', 'root', 'sha256')) and
                type(row['graph_bytes']) is int and row['graph_bytes'] == entry['bytes'] and
                isinstance(row['arms_usec'], list) and len(row['arms_usec']) == 4 and
                all(type(t) is int and t > 0 for t in row['arms_usec']), 'Wrong exact encoder receipt row')
    sums = [sum(row['arms_usec'][i] for row in rows) for i in range(4)]
    gains = [1-sums[1]/sums[0], 1-sums[2]/sums[3]]
    return {'roots': len(rows), 'calls': len(rows)*4, 'graph_bytes': sum(r['graph_bytes'] for r in rows),
            'exact_bytes_equal': True, 'arm_totals_usec': sums, 'paired_reductions': gains,
            'material_both_arms': all(g >= .10 for g in gains), 'rows': rows}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('graphs', 'proof', 'log', 'pack', 'original-codec', 'candidate-codec', 'output'):
        parser.add_argument('--'+name, type=Path, required=True)
    args = parser.parse_args()
    proof = strict_json(args.proof.read_bytes())
    prior = {key: proof['source_'+key] if key in ('commit', 'tree') else proof[key]
             for key in ('commit', 'tree', 'game_tree', 'engine')}
    prior['pack_sha256'] = proof['base_pack_sha256']
    entries = validate_inventory(args.graphs, proof, prior)
    build = strict_json(args.pack.with_name('Build.json').read_bytes())
    require(sha_file(args.pack) == build['pack_sha256'] and build['isolated_export_entry_verified'] is True and
            build['engine'] == prior['engine'], 'Wrong matching-engine verified reference pack')
    root = Path(__file__).resolve().parents[1]
    def git(*args):
        return subprocess.check_output(['git', *args], cwd=root)
    codec_path = 'game/rc/certified_source_graph.gd'
    require(git('rev-parse', build['commit']+'^{tree}').decode().strip() == build['tree'] and
            git('rev-parse', build['commit']+':game').decode().strip() == build['game_tree'] and
            sha_file(args.original_codec) == sha_bytes(git('show', build['commit']+':'+codec_path)) and
            sha_file(args.candidate_codec) == sha_bytes(git('show', 'HEAD:'+codec_path)),
            'Wrong actual source trees, reference or candidate codec')
    receipt = compare(args.log.read_text(encoding='utf-8'), entries)
    receipt.update(identity=build, prior_graph_identity=prior, prior_index_sha256=proof['index_sha256'],
                   original_codec_sha256=sha_file(args.original_codec), candidate_codec_sha256=sha_file(args.candidate_codec),
                   actual_log_sha256=sha_file(args.log))
    args.output.write_text(json.dumps(receipt, indent=2)+'\n', encoding='utf-8')
    print({k:v for k,v in receipt.items() if k != 'rows'}, flush=True)


if __name__ == '__main__':
    main()
